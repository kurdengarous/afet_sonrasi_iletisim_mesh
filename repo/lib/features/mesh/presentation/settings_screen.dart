import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        children: const [
          ListTile(
            leading: Icon(Icons.bluetooth),
            title: Text('BLE Tarama Modu'),
            subtitle: Text('lowLatency · transmit power: high'),
          ),
          ListTile(
            leading: Icon(Icons.battery_saver),
            title: Text('Düşük güç modu'),
            subtitle: Text('Pil < %20 olunca otomatik aktif'),
          ),
          ListTile(
            leading: Icon(Icons.bolt),
            title: Text('Otomatik Mesh Tetikleme'),
            subtitle:
                Text('İnternet kesilince mesh otomatik başlatılır'),
          ),
          ListTile(
            leading: Icon(Icons.translate),
            title: Text('Dil'),
            subtitle: Text('Sistem dili'),
          ),
          ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Hakkında'),
            subtitle: Text(
                'AfetNet v1.0.0 · Bitlis Eren Üni · BMU1422 · MIT'),
          ),
        ],
      ),
    );
  }
}
