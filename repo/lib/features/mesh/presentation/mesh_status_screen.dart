import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../domain/entities/peer.dart';

class MeshStatusScreen extends ConsumerWidget {
  const MeshStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final neighborsAsync = ref.watch(neighborsProvider);
    final identity = ref.watch(identityProvider);
    final routing = ref.watch(routingEngineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mesh Durumu'),
        actions: [
          IconButton(
            icon: const Icon(Icons.radar),
            onPressed: () => context.push('/scan'),
            tooltip: 'Cihaz Tara',
          ),
          IconButton(
            icon: const Icon(Icons.map_outlined),
            onPressed: () => context.push('/map'),
            tooltip: 'Harita',
          ),
          IconButton(
            icon: const Icon(Icons.qr_code),
            onPressed: () => context.push('/identity'),
            tooltip: 'Kimliğim',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          _StatusBanner(
            fingerprint: identity.fingerprint,
            neighborCount:
                neighborsAsync.maybeWhen(data: (n) => n.length, orElse: () => 0),
            routeCount: routing.routingTable.length,
          ),
          // Bağlantı yok uyarısı
          if (neighborsAsync.maybeWhen(
                data: (n) => n.isEmpty, orElse: () => true))
            _NoConnectionBanner(
              onRetry: () => ref.read(meshOrchestratorProvider).start(),
            ),
          const Divider(height: 1),
          Expanded(
            child: neighborsAsync.when(
              data: (peers) => peers.isEmpty
                  ? const _EmptyState()
                  : ListView.separated(
                      itemCount: peers.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) => _PeerTile(peer: peers[i]),
                    ),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Hata: $e')),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.fingerprint,
    required this.neighborCount,
    required this.routeCount,
  });
  final String fingerprint;
  final int neighborCount;
  final int routeCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      color: scheme.primaryContainer.withOpacity(0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fingerprint),
              const SizedBox(width: 8),
              Text('Kimliğim: $fingerprint',
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _Chip(
                label: '$neighborCount komşu',
                icon: Icons.people_alt,
                color: scheme.primary,
              ),
              const SizedBox(width: 8),
              _Chip(
                label: '$routeCount yol',
                icon: Icons.route,
                color: scheme.secondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon, required this.color});
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(label),
      ]),
    );
  }
}

class _PeerTile extends StatelessWidget {
  const _PeerTile({required this.peer});
  final Peer peer;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor:
            Theme.of(context).colorScheme.primary.withOpacity(0.2),
        child: const Icon(Icons.person),
      ),
      title: Text(peer.nickname ?? peer.id),
      subtitle: Text(
          'Son görüldü: ${_relativeTime(peer.lastSeenAt)} · ${peer.transports.map((e) => e.name).join(', ')}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          GoRouter.of(context).push('/chat/${peer.id}'),
    );
  }

  String _relativeTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return '${diff.inSeconds}sn';
    if (diff.inMinutes < 60) return '${diff.inMinutes}dk';
    if (diff.inHours < 24) return '${diff.inHours}sa';
    return '${diff.inDays}g';
  }
}

class _NoConnectionBanner extends StatelessWidget {
  const _NoConnectionBanner({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer.withOpacity(0.6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.bluetooth_searching, color: scheme.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Yakında AfetNet cihazı aranıyor… '
              'BT + Konum açık ve her iki cihazda izinler verilmiş olmalı.',
              style: TextStyle(fontSize: 12, color: scheme.onErrorContainer),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Yenile'),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.radar, size: 72, color: scheme.primary.withOpacity(0.4)),
            const SizedBox(height: 16),
            Text('Henüz komşu yok',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Yakında AfetNet kullanan başka bir cihaz olduğunda otomatik olarak burada görünür.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.radar, size: 18),
              label: const Text('Cihaz Tara'),
              onPressed: () => GoRouter.of(context).push('/scan'),
            ),
          ],
        ),
      ),
    );
  }
}
