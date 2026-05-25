import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/providers.dart';
import '../../mesh/domain/entities/peer.dart';
import '../domain/entities/conversation.dart';

class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(incomingMessagesProvider, (_, __) {
      ref.invalidate(conversationsProvider);
    });

    final convs = ref.watch(conversationsProvider);
    final neighbors = ref.watch(neighborsProvider).maybeWhen(
          data: (n) => n,
          orElse: () => const <Peer>[],
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Sohbetler')),
      body: convs.when(
        data: (list) {
          final sosList = list
              .where((c) => c.type == ConversationType.broadcast)
              .toList();
          final chatList = list
              .where((c) => c.type != ConversationType.broadcast)
              .toList();

          if (list.isEmpty) {
            return _NeighborStartList(neighbors: neighbors);
          }

          return ListView(
            children: [
              // --- SOS bölümü ---
              _SectionHeader(
                icon: Icons.warning_amber_rounded,
                label: 'SOS Çağrıları',
                color: Colors.red,
              ),
              if (sosList.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    'Henüz SOS çağrısı alınmadı.',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              else
                ...sosList.map((c) => _SosTile(
                      conv: c,
                      onDelete: () => _deleteConversation(context, ref, c.id),
                    )),

              // --- Ayraç ---
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Divider(thickness: 2),
              ),

              // --- Normal sohbetler bölümü ---
              _SectionHeader(
                icon: Icons.chat_bubble_outline,
                label: 'Sohbetler',
                color: Theme.of(context).colorScheme.primary,
              ),
              if (chatList.isEmpty)
                _NeighborStartList(neighbors: neighbors)
              else
                ...chatList.map((c) => _ChatTile(
                      conv: c,
                      onDelete: () => _deleteConversation(context, ref, c.id),
                    )),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
      ),
      floatingActionButton: neighbors.isEmpty
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add_comment),
              label: const Text('Yeni sohbet'),
              onPressed: () => _pickNeighbor(context, neighbors),
            ),
    );
  }

  Future<void> _deleteConversation(
      BuildContext context, WidgetRef ref, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sohbeti sil'),
        content:
            const Text('Bu sohbet ve mesajlar bu cihazdan silinecek.\nKarşı taraf etkilenmez.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(messagesRepositoryProvider).deleteConversation(id);
      ref.invalidate(conversationsProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Silinemedi: $e')));
      }
    }
  }

  void _pickNeighbor(BuildContext context, List<Peer> peers) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: peers
              .map((p) => ListTile(
                    leading: const Icon(Icons.person),
                    title: Text(p.nickname ?? p.id),
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/chat/${p.id}');
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }
}

// --- Bölüm başlığı ---
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// --- SOS kutucuğu (kırmızı → okunmamış, turuncu → okunmuş, badge yok) ---
class _SosTile extends StatelessWidget {
  const _SosTile({required this.conv, required this.onDelete});
  final Conversation conv;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isUnread = conv.unreadCount > 0;
    final tileColor = isUnread
        ? Colors.red.withOpacity(0.12)
        : Colors.orange.withOpacity(0.08);
    final iconColor = isUnread ? Colors.red : Colors.orange;
    final titleColor = isUnread ? Colors.red : Colors.orange;

    return Material(
      color: tileColor,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: iconColor.withOpacity(0.2),
          child: Icon(Icons.warning_amber_rounded, color: iconColor),
        ),
        title: Text(
          conv.displayName,
          style: TextStyle(
            color: titleColor,
            fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          conv.lastMessagePreview ?? '—',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: titleColor.withOpacity(0.8),
            fontWeight: isUnread ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (conv.lastMessageAt != null)
              Text(
                DateFormat.Hm().format(conv.lastMessageAt!),
                style: TextStyle(
                  color: iconColor,
                  fontSize: 12,
                  fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.delete_outline, color: iconColor, size: 20),
              tooltip: 'Sil',
              onPressed: onDelete,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            ),
          ],
        ),
        onTap: () => context.push('/chat/${conv.id}'),
      ),
    );
  }
}

// --- Normal sohbet kutucuğu (unread badge: yuvarlak + sayı) ---
class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.conv, required this.onDelete});
  final Conversation conv;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUnread = conv.unreadCount > 0;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.primary.withOpacity(0.15),
        child: Icon(
          conv.type == ConversationType.group ? Icons.group : Icons.person,
          color: scheme.primary,
        ),
      ),
      title: Text(
        conv.displayName,
        style: TextStyle(
          fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        conv.lastMessagePreview ?? '—',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: isUnread ? FontWeight.w500 : FontWeight.normal,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (conv.lastMessageAt != null)
                Text(
                  DateFormat.Hm().format(conv.lastMessageAt!),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isUnread ? scheme.primary : null,
                        fontWeight:
                            isUnread ? FontWeight.bold : FontWeight.normal,
                      ),
                ),
              if (isUnread) ...[                const SizedBox(height: 4),
                Container(
                  constraints:
                      const BoxConstraints(minWidth: 22, minHeight: 22),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    '${conv.unreadCount}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.delete_outline,
                size: 20, color: scheme.onSurface.withOpacity(0.4)),
            tooltip: 'Sil',
            onPressed: onDelete,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
      onTap: () => context.push('/chat/${conv.id}'),
    );
  }
}

class _NeighborStartList extends StatelessWidget {
  const _NeighborStartList({required this.neighbors});
  final List<Peer> neighbors;

  @override
  Widget build(BuildContext context) {
    if (neighbors.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Henüz sohbet yok ve yakında komşu yok.\n'
            'Mesh sekmesinde durumu kontrol edin.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Yakındaki cihazlarla sohbet başlat:',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        ...neighbors.map((p) => Card(
              child: ListTile(
                leading: const Icon(Icons.bluetooth_connected),
                title: Text(p.nickname ?? p.id),
                subtitle: const Text('Yakında, bağlı'),
                trailing: const Icon(Icons.chat_bubble_outline),
                onTap: () => context.push('/chat/${p.id}'),
              ),
            )),
      ],
    );
  }
}
