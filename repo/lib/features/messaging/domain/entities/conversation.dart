import 'package:equatable/equatable.dart';

enum ConversationType { direct, group, broadcast }

class Conversation extends Equatable {
  const Conversation({
    required this.id,
    required this.type,
    required this.displayName,
    this.lastMessagePreview,
    this.lastMessageAt,
    this.unreadCount = 0,
    this.isMuted = false,
    this.isPinned = false,
  });

  final String id;
  final ConversationType type;
  final String displayName;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final bool isMuted;
  final bool isPinned;

  Conversation copyWith({
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) =>
      Conversation(
        id: id,
        type: type,
        displayName: displayName,
        lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
        lastMessageAt: lastMessageAt ?? this.lastMessageAt,
        unreadCount: unreadCount ?? this.unreadCount,
        isMuted: isMuted,
        isPinned: isPinned,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'displayName': displayName,
        'lastMessagePreview': lastMessagePreview,
        'lastMessageAt': lastMessageAt?.toIso8601String(),
        'unreadCount': unreadCount,
        'isMuted': isMuted,
        'isPinned': isPinned,
      };

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as String,
        type: ConversationType.values.firstWhere(
            (t) => t.name == j['type'],
            orElse: () => ConversationType.direct),
        displayName: j['displayName'] as String,
        lastMessagePreview: j['lastMessagePreview'] as String?,
        lastMessageAt: j['lastMessageAt'] == null
            ? null
            : DateTime.parse(j['lastMessageAt'] as String),
        unreadCount: j['unreadCount'] as int? ?? 0,
        isMuted: j['isMuted'] as bool? ?? false,
        isPinned: j['isPinned'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [id, lastMessageAt, unreadCount];
}
