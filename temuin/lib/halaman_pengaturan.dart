import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/pengaturan.dart';

class HalamanPengaturan extends StatefulWidget {
  const HalamanPengaturan({super.key});

  @override
  State<HalamanPengaturan> createState() => _HalamanPengaturanState();
}

class _HalamanPengaturanState extends State<HalamanPengaturan> {
  late final _namaController = TextEditingController(text: context.read<Pengaturan>().nama);
  late final _noHpController = TextEditingController(text: context.read<Pengaturan>().noHp);

  @override
  void dispose() {
    _namaController.dispose();
    _noHpController.dispose();
    super.dispose();
  }

  Future<void> _simpanProfil() async {
    await context.read<Pengaturan>().ubahProfil(
      nama: _namaController.text.trim(),
      noHp: _noHpController.text.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil disimpan')));
  }

  @override
  Widget build(BuildContext context) {
    // watch: halaman dibangun ulang setiap kali pengaturan berubah
    final pengaturan = context.watch<Pengaturan>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Profil pelapor', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _namaController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noHpController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor HP',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(onPressed: _simpanProfil, child: const Text('Simpan profil')),
          ),
          const Divider(height: 32),
          Text('Tampilan', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
              ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
            ],
            selected: {pengaturan.tema},
            onSelectionChanged: (pilihan) => pengaturan.ubahTema(pilihan.first),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sembunyikan laporan yang sudah selesai'),
            subtitle: const Text('Barang yang sudah kembali ke pemiliknya'),
            value: pengaturan.sembunyikanSelesai,
            onChanged: pengaturan.ubahSembunyikanSelesai,
          ),
        ],
      ),
    );
  }
}
