import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../app/providers.dart';
import '../../../../core/utils/hex.dart';

class IdentityScreen extends ConsumerWidget {
  const IdentityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(identityProvider);
    final pubHex = HexCodec.encode(identity.publicKey);
    return Scaffold(
      appBar: AppBar(title: const Text('Kimliğim')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            QrImageView(
              data: pubHex,
              size: 240,
              backgroundColor: Colors.white,
            ),
            const SizedBox(height: 24),
            const Text('Public Key Fingerprint',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SelectableText(identity.fingerprint,
                style: const TextStyle(
                    fontFamily: 'monospace', fontSize: 18)),
            const SizedBox(height: 24),
            const Text('Public Key (32 byte)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SelectableText(pubHex,
                style: const TextStyle(fontFamily: 'monospace')),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Public key kopyala'),
              onPressed: () => Clipboard.setData(ClipboardData(text: pubHex)),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Bu QR kodu yüz yüze tarayarak başka biriyle güvenli '
                'anahtar değişimi yapabilirsiniz. Private key cihazınızda '
                'şifreli olarak saklanır ve hiçbir yere gönderilmez.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
