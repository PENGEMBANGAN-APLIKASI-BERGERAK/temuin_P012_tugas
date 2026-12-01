import 'package:flutter/material.dart';

import 'barang.dart';
import 'halaman_beranda.dart';
import 'halaman_kontak.dart';
import 'halaman_lapor.dart';
import 'halaman_profil.dart';

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indeks = 0;

  Future<void> _bukaLapor() async {
    final baru = await Navigator.push<Barang>(
      context,
      MaterialPageRoute(builder: (_) => const HalamanLapor()),
    );
    if (baru == null || !mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Laporan "${baru.nama}" terkirim (id ${baru.id})')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _indeks,
        children: const [HalamanBeranda(), HalamanKontak(), HalamanProfil()],
      ),
      floatingActionButton: _indeks == 0
          ? FloatingActionButton.extended(
              onPressed: _bukaLapor,
              icon: const Icon(Icons.add),
              label: const Text('Lapor'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indeks,
        onDestinationSelected: (i) => setState(() => _indeks = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.contacts_outlined),
            selectedIcon: Icon(Icons.contacts),
            label: 'Kontak',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
