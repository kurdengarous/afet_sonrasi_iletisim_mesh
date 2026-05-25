import 'dart:async';

import '../../domain/entities/mesh_packet.dart';
import '../../domain/entities/peer.dart';

/// Soyutlanmış taşıma katmanı: BLE, Nearby Connections ya da Simulator
/// implementasyonları için ortak arayüz.
///
/// Bu sayede UI / Orchestrator gerçek BLE'ye bağlı değildir; testte
/// `MeshSimulatorTransport`, üretimde `BleTransport` + `NearbyTransport`
/// zincirlenir.
abstract class MeshTransport {
  /// Yayın başlat: bizi diğer cihazlar keşfedebilsin.
  Future<void> startAdvertising({required String ourId});

  /// Yakındaki cihazları keşfet.
  Future<void> startScanning();

  Future<void> stop();

  /// Discovery + advertising'i yeniden başlatır (UI'dan tetiklenebilir).
  Future<void> forceRescan();

  /// Tek bir komşuya paket gönder.
  Future<void> sendPacket({required Peer peer, required MeshPacket packet});

  /// Tüm komşulara paket yayınla (SOS).
  Future<void> broadcast({required MeshPacket packet});

  /// Yeni keşfedilen / kaybolan komşular.
  Stream<TransportPeerEvent> get peerEvents;

  /// Gelen paketler.
  Stream<TransportPacketEvent> get packetEvents;
}

class TransportPeerEvent {
  TransportPeerEvent.discovered(this.peer) : type = TransportPeerEventType.discovered;
  TransportPeerEvent.lost(this.peer) : type = TransportPeerEventType.lost;

  final TransportPeerEventType type;
  final Peer peer;
}

enum TransportPeerEventType { discovered, lost }

class TransportPacketEvent {
  TransportPacketEvent({required this.packet, required this.fromPeer});
  final MeshPacket packet;
  final Peer fromPeer;
}
