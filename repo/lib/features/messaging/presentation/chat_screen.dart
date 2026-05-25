import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/providers.dart';
import '../../mesh/domain/entities/mesh_packet.dart';
import '../domain/entities/message.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});
  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(messagesRepositoryProvider)
          .markRead(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send({Priority priority = Priority.normal}) async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    final orchestrator = ref.read(meshOrchestratorProvider);

    // Önce in-memory routing engine neighbors (en güncel)
    var peer = ref
        .read(routingEngineProvider)
        .neighbors[widget.conversationId];

    // Yoksa Hive'a bak (önceki oturumdan kaydedilmiş olabilir)
    peer ??=
        await ref.read(peersRepositoryProvider).findById(widget.conversationId);

    if (peer == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Bu cihaz şu an menzilde değil. Mesh kapsamında değilse mesaj gönderilemez.')),
        );
      }
      return;
    }
    try {
      await orchestrator.sendMessage(
        recipientFingerprint: peer.id,
        recipientPublicKey: peer.publicKey,
        text: text,
        priority: priority,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gönderi hatası: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
    ref.invalidate(conversationMessagesProvider(widget.conversationId));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(incomingMessagesProvider, (_, __) {
      ref.invalidate(conversationMessagesProvider(widget.conversationId));
    });
    final messagesAsync =
        ref.watch(conversationMessagesProvider(widget.conversationId));
    final me = ref.watch(identityProvider).fingerprint;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.conversationId,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 14)),
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              data: (msgs) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scroll.hasClients) {
                    _scroll.jumpTo(_scroll.position.maxScrollExtent);
                  }
                });
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) =>
                      _Bubble(msg: msgs[i], isMe: msgs[i].senderId == me),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Hata: $e')),
            ),
          ),
          _Composer(
            controller: _controller,
            onSend: () => _send(),
            onSos: () => _send(priority: Priority.sos),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.msg, required this.isMe});
  final Message msg;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = msg.priority == Priority.sos
        ? scheme.error
        : (isMe ? scheme.primaryContainer : scheme.surfaceContainerHighest);
    final fg = msg.priority == Priority.sos
        ? scheme.onError
        : (isMe ? scheme.onPrimaryContainer : scheme.onSurface);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.priority == Priority.sos)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 16, color: fg),
                  const SizedBox(width: 4),
                  Text('SOS',
                      style: TextStyle(
                          color: fg, fontWeight: FontWeight.bold)),
                ],
              ),
            Text(msg.content, style: TextStyle(color: fg)),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(DateFormat.Hm().format(msg.sentAt),
                    style: TextStyle(color: fg, fontSize: 10)),
                if (isMe) ...[
                  const SizedBox(width: 6),
                  Icon(_statusIcon(msg.status), size: 12, color: fg),
                ],
                if (msg.hopCountUsed > 0) ...[
                  const SizedBox(width: 6),
                  Text('${msg.hopCountUsed} hop',
                      style: TextStyle(color: fg, fontSize: 10)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _statusIcon(MessageStatus s) {
    switch (s) {
      case MessageStatus.queued:
      case MessageStatus.sending:
        return Icons.access_time;
      case MessageStatus.sent:
        return Icons.check;
      case MessageStatus.delivered:
        return Icons.done_all;
      case MessageStatus.read:
        return Icons.done_all;
      case MessageStatus.failed:
        return Icons.error_outline;
    }
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.onSend,
    required this.onSos,
  });
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onSos;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.warning_amber_rounded),
              color: Theme.of(context).colorScheme.error,
              tooltip: 'SOS olarak gönder',
              onPressed: onSos,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Şifreli mesaj yaz…',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.send),
              onPressed: onSend,
            ),
          ],
        ),
      ),
    );
  }
}
