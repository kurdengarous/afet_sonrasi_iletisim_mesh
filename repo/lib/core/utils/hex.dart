import 'dart:typed_data';

/// Hex string <-> bytes yardımcıları.
class HexCodec {
  HexCodec._();

  static String encode(Uint8List bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      buf.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }

  static Uint8List decode(String hex) {
    if (hex.length.isOdd) {
      throw FormatException('Hex string uzunluğu çift olmalı: ${hex.length}');
    }
    final out = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }
}
