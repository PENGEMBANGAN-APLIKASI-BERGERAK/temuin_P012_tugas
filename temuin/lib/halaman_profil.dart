import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'halaman_pengaturan.dart';
import 'state/pengaturan.dart';

class HalamanProfil extends StatelessWidget {
  const HalamanProfil({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: halaman dibangun ulang saat nama/nomor HP di pengaturan berubah
    final pengaturan = context.watch<Pengaturan>();
    final nama = pengaturan.nama.isEmpty ? 'Mahasiswa Telkom University' : pengaturan.nama;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CircleAvatar(
            radius: 40,
            child: Text(nama.characters.first.toUpperCase(), style: const TextStyle(fontSize: 32)),
          ),
          const SizedBox(height: 12),
          Text(nama, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          Text(
            pengaturan.noHp.isEmpty ? 'Nomor HP belum diisi' : pengaturan.noHp,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Pengaturan'),
            subtitle: const Text('Profil pelapor, tema, filter'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HalamanPengaturan()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Tentang Temuin'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Temuin',
              applicationVersion: '1.0.0',
              children: const [Text('Hands-on Pengembangan Aplikasi Bergerak')],
            ),
          ),
        ],
      ),
    );
  }
}
