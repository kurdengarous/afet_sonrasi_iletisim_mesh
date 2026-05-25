import 'dart:async';

import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';

/// Hive tabanlı mesaj + sohbet deposu.
/// JSON encoded Map<String, dynamic> olarak saklanır (build_runner gerekmez).
class MessagesRepository {
  MessagesRepository({Box<dynamic>? messagesBox, Box<dynamic>? conversationsBox})
      : _messages = messagesBox ?? Hive.box(AppConstants.boxMessages),
        _conversations =
            conversationsBox ?? Hive.box(AppConstants.boxConversations);

  final Box<dynamic> _messages;
  final Box<dynamic> _conversations;

  final _messageStream = StreamController<Message>.broadcast();
  Stream<Message> get incomingMessages => _messageStream.stream;

  Future<void> save(Message message) async {
    await _messages.put(message.id, message.toJson());
    await _upsertConversation(message);
    _messageStream.add(message);
  }

  Future<void> updateStatus(String id, MessageStatus status,
      {DateTime? deliveredAt, int? hopCountUsed}) async {
    final raw = _messages.get(id);
    if (raw == null) return;
    final m = Message.fromJson(Map<String, dynamic>.from(raw as Map));
    final updated = m.copyWith(
      status: status,
      deliveredAt: deliveredAt ?? m.deliveredAt,
      hopCountUsed: hopCountUsed ?? m.hopCountUsed,
    );
    await _messages.put(id, updated.toJson());
    _messageStream.add(updated);
  }

  Future<List<Message>> byConversation(String conversationId) async {
    final all = _messages.values
        .map((e) => Message.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((m) => m.conversationId == conversationId)
        .toList()
      ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
    return all;
  }

  Future<List<Conversation>> allConversations() async {
    final all = _conversations.values
        .map((e) => Conversation.fromJson(Map<String, dynamic>.from(e as Map)))
        .map(_normalizeConversation)
        .toList()
      ..sort((a, b) {
        final ta = a.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = b.lastMessageAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tb.compareTo(ta);
      });
    return all;
  }

  /// Eski Hive verisinde yanlış tip kaydedilmiş konuşmaları düzeltir.
  static Conversation _normalizeConversation(Conversation c) {
    if (c.id == 'sos-broadcast' && c.type != ConversationType.broadcast) {
      return Conversation(
        id: c.id,
        type: ConversationType.broadcast,
        displayName: 'SOS Çağrısı',
        unreadCount: c.unreadCount,
        lastMessageAt: c.lastMessageAt,
        lastMessagePreview: c.lastMessagePreview,
      );
    }
    return c;
  }

  Future<Conversation?> getConversation(String id) async {
    final raw = _conversations.get(id);
    if (raw == null) return null;
    return Conversation.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> upsertConversation(Conversation conv) async {
    await _conversations.put(conv.id, conv.toJson());
  }

  Future<void> _upsertConversation(Message message) async {
    final id = message.conversationId;
    final existing = await getConversation(id);
    final isFromMe = message.recipientId != null &&
        message.recipientId != message.senderId &&
        message.status != MessageStatus.delivered &&
        message.senderId.isNotEmpty;

    // Sos konuşması: her zaman broadcast tipinde ve doğru displayName ile
    final correctType = message.groupId != null
        ? ConversationType.group
        : id == 'sos-broadcast'
            ? ConversationType.broadcast
            : ConversationType.direct;
    final correctName = id == 'sos-broadcast'
        ? 'SOS Çağrısı'
        : (existing?.displayName ?? message.recipientId ?? message.senderId);

    // Mevcut konuşma yanlış tipte kaydedilmişse (eski veri) yeniden oluştur
    final base = (existing == null ||
            existing.type != correctType ||
            existing.displayName != correctName)
        ? Conversation(
            id: id,
            type: correctType,
            displayName: correctName,
            unreadCount: existing?.unreadCount ?? 0,
            lastMessageAt: existing?.lastMessageAt,
            lastMessagePreview: existing?.lastMessagePreview,
          )
        : existing;

    final updated = base.copyWith(
      lastMessagePreview: message.content.length > 64
          ? '${message.content.substring(0, 64)}...'
          : message.content,
      lastMessageAt: message.sentAt,
      unreadCount: isFromMe
          ? base.unreadCount
          : base.unreadCount + 1,
    );
    await upsertConversation(updated);
  }

  Future<void> markRead(String conversationId) async {
    var conv = await getConversation(conversationId);
    if (conv == null) return;
    // Eski veri uyumu: SOS konuşması yanlış tipte olabilir
    if (conversationId == 'sos-broadcast' &&
        conv.type != ConversationType.broadcast) {
      conv = Conversation(
        id: conv.id,
        type: ConversationType.broadcast,
        displayName: 'SOS Çağrısı',
        unreadCount: conv.unreadCount,
        lastMessageAt: conv.lastMessageAt,
        lastMessagePreview: conv.lastMessagePreview,
      );
    }
    await upsertConversation(conv.copyWith(unreadCount: 0));
  }

  /// Konuşmayı ve bu cihazda saklı mesajlarını siler.
  /// Karşı taraftaki mesajlara dokunmaz.
  Future<void> deleteConversation(String conversationId) async {
    await _conversations.delete(conversationId);
    final msgKeys = _messages.keys.where((k) {
      final raw = _messages.get(k);
      if (raw == null) return false;
      try {
        final m =
            Message.fromJson(Map<String, dynamic>.from(raw as Map));
        return m.conversationId == conversationId;
      } catch (_) {
        return false;
      }
    }).toList();
    await _messages.deleteAll(msgKeys);
  }

  void dispose() => _messageStream.close();
}
