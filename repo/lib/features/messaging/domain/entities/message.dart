import 'package:equatable/equatable.dart';
import '../../../mesh/domain/entities/mesh_packet.dart' show Priority;

enum MessageType { text, location, sos, file, system }

enum MessageStatus { queued, sending, sent, delivered, read, failed }

class Message extends Equatable {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.sentAt,
    required this.status,
    required this.priority,
    this.recipientId,
    this.groupId,
    this.deliveredAt,
    this.readAt,
    this.hopCountUsed = 0,
    this.routePath = const [],
    this.attachedLatitude,
    this.attachedLongitude,
    this.attachedFilePath,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String? recipientId;
  final String? groupId;
  final String content;
  final MessageType type;
  final DateTime sentAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final int hopCountUsed;
  final List<String> routePath;
  final Priority priority;
  final MessageStatus status;
  final double? attachedLatitude;
  final double? attachedLongitude;
  final String? attachedFilePath;

  bool get isOutgoing => status != MessageStatus.delivered ||
      sentAt.isAfter(DateTime.now().subtract(const Duration(seconds: 5)));

  Message copyWith({
    MessageStatus? status,
    DateTime? deliveredAt,
    DateTime? readAt,
    int? hopCountUsed,
    List<String>? routePath,
  }) =>
      Message(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        recipientId: recipientId,
        groupId: groupId,
        content: content,
        type: type,
        sentAt: sentAt,
        deliveredAt: deliveredAt ?? this.deliveredAt,
        readAt: readAt ?? this.readAt,
        hopCountUsed: hopCountUsed ?? this.hopCountUsed,
        routePath: routePath ?? this.routePath,
        priority: priority,
        status: status ?? this.status,
        attachedLatitude: attachedLatitude,
        attachedLongitude: attachedLongitude,
        attachedFilePath: attachedFilePath,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversationId': conversationId,
        'senderId': senderId,
        'recipientId': recipientId,
        'groupId': groupId,
        'content': content,
        'type': type.name,
        'sentAt': sentAt.toIso8601String(),
        'deliveredAt': deliveredAt?.toIso8601String(),
        'readAt': readAt?.toIso8601String(),
        'hopCountUsed': hopCountUsed,
        'routePath': routePath,
        'priority': priority.name,
        'status': status.name,
        'attachedLatitude': attachedLatitude,
        'attachedLongitude': attachedLongitude,
        'attachedFilePath': attachedFilePath,
      };

  factory Message.fromJson(Map<String, dynamic> j) => Message(
        id: j['id'] as String,
        conversationId: j['conversationId'] as String,
        senderId: j['senderId'] as String,
        recipientId: j['recipientId'] as String?,
        groupId: j['groupId'] as String?,
        content: j['content'] as String,
        type: MessageType.values
            .firstWhere((t) => t.name == j['type'], orElse: () => MessageType.text),
        sentAt: DateTime.parse(j['sentAt'] as String),
        deliveredAt: j['deliveredAt'] == null
            ? null
            : DateTime.parse(j['deliveredAt'] as String),
        readAt:
            j['readAt'] == null ? null : DateTime.parse(j['readAt'] as String),
        hopCountUsed: j['hopCountUsed'] as int? ?? 0,
        routePath: ((j['routePath'] as List?) ?? const []).cast<String>(),
        priority: Priority.values.firstWhere(
            (p) => p.name == j['priority'],
            orElse: () => Priority.normal),
        status: MessageStatus.values.firstWhere(
            (s) => s.name == j['status'],
            orElse: () => MessageStatus.queued),
        attachedLatitude: (j['attachedLatitude'] as num?)?.toDouble(),
        attachedLongitude: (j['attachedLongitude'] as num?)?.toDouble(),
        attachedFilePath: j['attachedFilePath'] as String?,
      );

  @override
  List<Object?> get props => [id, status, deliveredAt];
}
