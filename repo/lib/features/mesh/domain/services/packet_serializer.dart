import 'dart:typed_data';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/hex.dart';
import '../entities/mesh_packet.dart';

/// AfetNet wire protokolü — docs/OFFLINE-PROTOCOL.md §1
///
/// Paket formatı: 32 byte header + 12 byte nonce + 16 byte MAC + ciphertext
/// Toplam ≤ 512 byte (BLE MTU sınırı).
class PacketSerializer {
  PacketSerializer._();

  static const int headerSize = 58;
  static const int nonceSize = 12;
  static const int macSize = 16;
  static const int minPacketSize = headerSize + nonceSize + macSize;

  static const int _version = 0x01;
  static final Uint8List _magic =
      Uint8List.fromList([0x41, 0x46, 0x4E, 0x54]); // "AFNT"

  static Uint8List serialize(MeshPacket packet) {
    if (packet.nonce.length != nonceSize) {
      throw const SerializationFailure('nonce 12 byte olmalı');
    }
    if (packet.mac.length != macSize) {
      throw const SerializationFailure('mac 16 byte olmalı');
    }
    final idBytes = HexCodec.decode(_normalize(packet.id, 32));
    final srcBytes = HexCodec.decode(_normalize(packet.sourceId, 16));
    final dstBytes = HexCodec.decode(_normalize(packet.destinationId, 16));

    final total = headerSize + nonceSize + macSize + packet.encryptedPayload.length;
    final buf = ByteData(total);
    var off = 0;

    // Magic 4
    for (var i = 0; i < 4; i++) buf.setUint8(off++, _magic[i]);
    buf.setUint8(off++, _version);
    buf.setUint8(off++, _typeToInt(packet.packetType));
    buf.setUint8(off++, _buildFlags(packet));
    buf.setUint8(off++, 0); // reserved

    // Packet ID 16
    for (var i = 0; i < 16; i++) buf.setUint8(off++, idBytes[i]);
    // Src 8
    for (var i = 0; i < 8; i++) buf.setUint8(off++, srcBytes[i]);
    // Dst 8
    for (var i = 0; i < 8; i++) buf.setUint8(off++, dstBytes[i]);

    buf.setUint8(off++, packet.hopCount);
    buf.setUint8(off++, packet.maxHopCount);
    buf.setUint32(off, packet.ttlSeconds, Endian.big);
    off += 4;
    buf.setInt64(off, packet.createdAt.millisecondsSinceEpoch, Endian.big);
    off += 8;
    buf.setUint8(off++, _priorityToInt(packet.priority));
    off += 3; // reserved padding

    for (var i = 0; i < nonceSize; i++) buf.setUint8(off++, packet.nonce[i]);
    for (var i = 0; i < macSize; i++) buf.setUint8(off++, packet.mac[i]);
    for (var i = 0; i < packet.encryptedPayload.length; i++) {
      buf.setUint8(off++, packet.encryptedPayload[i]);
    }
    return buf.buffer.asUint8List();
  }

  static MeshPacket deserialize(Uint8List bytes) {
    if (bytes.length < minPacketSize) {
      throw SerializationFailure('Paket çok kısa: ${bytes.length}');
    }
    final view =
        ByteData.view(bytes.buffer, bytes.offsetInBytes, bytes.lengthInBytes);
    var off = 0;
    for (var i = 0; i < 4; i++) {
      if (view.getUint8(off++) != _magic[i]) {
        throw const SerializationFailure('Geçersiz magic byte');
      }
    }
    final ver = view.getUint8(off++);
    if (ver != _version) {
      throw SerializationFailure('Desteklenmeyen versiyon: $ver');
    }
    final type = _intToType(view.getUint8(off++));
    final _ = view.getUint8(off++); // flags (içerik kontrolde değil)
    off++; // reserved

    final id = HexCodec.encode(Uint8List.sublistView(bytes, off, off + 16));
    off += 16;
    final src = HexCodec.encode(Uint8List.sublistView(bytes, off, off + 8));
    off += 8;
    final dst = HexCodec.encode(Uint8List.sublistView(bytes, off, off + 8));
    off += 8;

    final hop = view.getUint8(off++);
    final maxHop = view.getUint8(off++);
    final ttl = view.getUint32(off, Endian.big);
    off += 4;
    final createdMs = view.getInt64(off, Endian.big);
    off += 8;
    final prio = _intToPriority(view.getUint8(off++));
    off += 3;

    final nonce = Uint8List.sublistView(bytes, off, off + nonceSize);
    off += nonceSize;
    final mac = Uint8List.sublistView(bytes, off, off + macSize);
    off += macSize;
    final cipher = Uint8List.sublistView(bytes, off);

    return MeshPacket(
      id: id,
      sourceId: src,
      destinationId: dst,
      hopCount: hop,
      maxHopCount: maxHop,
      ttlSeconds: ttl,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
      priority: prio,
      packetType: type,
      encryptedPayload: Uint8List.fromList(cipher),
      nonce: Uint8List.fromList(nonce),
      mac: Uint8List.fromList(mac),
    );
  }

  static int serializedSize(MeshPacket p) =>
      minPacketSize + p.encryptedPayload.length;

  // --- helpers ---

  static String _normalize(String hex, int requiredChars) {
    final clean = hex.replaceAll('-', '').toLowerCase();
    if (clean.length == requiredChars) return clean;
    if (clean.length > requiredChars) {
      return clean.substring(0, requiredChars);
    }
    return clean.padLeft(requiredChars, '0');
  }

  static int _typeToInt(PacketType t) {
    switch (t) {
      case PacketType.message:
        return 0x01;
      case PacketType.ack:
        return 0x02;
      case PacketType.heartbeat:
        return 0x03;
      case PacketType.routeRequest:
        return 0x04;
      case PacketType.routeReply:
        return 0x05;
      case PacketType.sosBroadcast:
        return 0x06;
      case PacketType.keyExchange:
        return 0x07;
      case PacketType.groupUpdate:
        return 0x08;
    }
  }

  static PacketType _intToType(int v) {
    switch (v) {
      case 0x01:
        return PacketType.message;
      case 0x02:
        return PacketType.ack;
      case 0x03:
        return PacketType.heartbeat;
      case 0x04:
        return PacketType.routeRequest;
      case 0x05:
        return PacketType.routeReply;
      case 0x06:
        return PacketType.sosBroadcast;
      case 0x07:
        return PacketType.keyExchange;
      case 0x08:
        return PacketType.groupUpdate;
      default:
        throw SerializationFailure('Bilinmeyen paket tipi: $v');
    }
  }

  static int _priorityToInt(Priority p) => p.index;
  static Priority _intToPriority(int v) {
    if (v < 0 || v >= Priority.values.length) {
      throw SerializationFailure('Bilinmeyen priority: $v');
    }
    return Priority.values[v];
  }

  static int _buildFlags(MeshPacket p) {
    var flags = 0x01; // encrypted
    if (p.priority == Priority.sos) flags |= 0x08;
    return flags;
  }
}
