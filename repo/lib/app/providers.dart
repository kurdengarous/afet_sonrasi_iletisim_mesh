import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/constants/app_constants.dart';
import '../features/crypto/data/services/encryption_service_impl.dart';
import '../features/crypto/domain/entities/identity.dart';
import '../features/crypto/domain/services/encryption_service.dart';
import '../features/mesh/data/datasources/nearby_transport.dart';
import '../features/mesh/data/datasources/simulator_transport.dart';
import '../features/mesh/data/datasources/transport.dart';
import '../features/mesh/data/repositories/peers_repository.dart';
import '../features/mesh/data/services/mesh_orchestrator.dart';
import '../features/mesh/domain/entities/peer.dart';
import '../features/mesh/domain/services/deduplication_filter.dart';
import '../features/mesh/domain/services/routing_engine.dart';
import '../features/messaging/data/repositories/messages_repository.dart';
import '../features/messaging/domain/entities/conversation.dart';
import '../features/messaging/domain/entities/message.dart';

// --- Hive boxes ---
final messagesBoxProvider = Provider<Box<dynamic>>(
    (_) => Hive.box(AppConstants.boxMessages));
final conversationsBoxProvider = Provider<Box<dynamic>>(
    (_) => Hive.box(AppConstants.boxConversations));
final peersBoxProvider =
    Provider<Box<dynamic>>((_) => Hive.box(AppConstants.boxPeers));

// --- Crypto ---
final encryptionServiceProvider =
    Provider<EncryptionService>((_) => EncryptionServiceImpl());

/// `main.dart` boot sırasında override edilir.
final identityProvider = Provider<Identity>((_) =>
    throw UnimplementedError('identityProvider must be overridden at boot'));

// --- Repositories ---
final messagesRepositoryProvider = Provider<MessagesRepository>((ref) {
  return MessagesRepository(
    messagesBox: ref.watch(messagesBoxProvider),
    conversationsBox: ref.watch(conversationsBoxProvider),
  );
});

final peersRepositoryProvider = Provider<PeersRepository>((ref) {
  return PeersRepository(box: ref.watch(peersBoxProvider));
});

// --- Mesh transport ---
// Default: NearbyTransport (gerçek BLE+WiFi Direct hibrit).
// Test/demo için SimulatorTransport'a override edilebilir.
final simulatorBusProvider = Provider<SimulatorBus>((_) => SimulatorBus());

/// `useSimulator = true` yapılırsa bellek-içi simülatör, aksi halde gerçek
/// `nearby_connections` transport kullanılır. `main.dart` override edebilir.
final useSimulatorTransportProvider = Provider<bool>((_) => false);

final meshTransportProvider = Provider<MeshTransport>((ref) {
  final identity = ref.watch(identityProvider);
  final useSim = ref.watch(useSimulatorTransportProvider);

  if (useSim) {
    final selfPeer = Peer(
      id: identity.fingerprint,
      publicKey: identity.publicKey,
      firstSeenAt: identity.createdAt,
      lastSeenAt: DateTime.now(),
    );
    return SimulatorTransport(
      bus: ref.watch(simulatorBusProvider),
      selfPeer: selfPeer,
    );
  }

  return NearbyTransport(
    ourFingerprint: identity.fingerprint,
    ourPublicKey: identity.publicKey,
  );
});

// --- Routing engine + Orchestrator ---
final routingEngineProvider = Provider<RoutingEngine>((ref) {
  final identity = ref.watch(identityProvider);
  return RoutingEngine(
    ourId: identity.fingerprint,
    dedupFilter: DeduplicationFilter(maxSize: AppConstants.meshDedupCacheSize),
  );
});

final meshOrchestratorProvider = Provider<MeshOrchestrator>((ref) {
  final identity = ref.watch(identityProvider);
  return MeshOrchestrator(
    ourId: identity.fingerprint,
    routingEngine: ref.watch(routingEngineProvider),
    transport: ref.watch(meshTransportProvider),
    encryption: ref.watch(encryptionServiceProvider),
    messages: ref.watch(messagesRepositoryProvider),
    peers: ref.watch(peersRepositoryProvider),
  );
});

// --- UI State ---
final neighborsProvider = StreamProvider<List<Peer>>((ref) async* {
  final engine = ref.watch(routingEngineProvider);
  yield engine.neighbors.values.toList();
  // basitlik için 2 sn ile poll (gerçek sürümde StateNotifier ile event)
  while (true) {
    await Future<void>.delayed(const Duration(seconds: 2));
    yield engine.neighbors.values.toList();
  }
});

final conversationsProvider = FutureProvider<List<Conversation>>((ref) async {
  return ref.watch(messagesRepositoryProvider).allConversations();
});

final conversationMessagesProvider =
    FutureProvider.family<List<Message>, String>((ref, conversationId) async {
  final repo = ref.watch(messagesRepositoryProvider);
  // mesaj geldikçe yenilenmesi için stream'i izle
  ref.listen<MessagesRepository>(messagesRepositoryProvider, (_, __) {});
  return repo.byConversation(conversationId);
});

final incomingMessagesProvider = StreamProvider<Message>((ref) {
  return ref.watch(messagesRepositoryProvider).incomingMessages;
});
