import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'barang.dart';
import 'barang_service.dart';
import 'state/barang_store.dart';
import 'dialog_hapus.dart';
import 'halaman_detail.dart';
import 'kartu_barang.dart';
import 'pengumuman.dart';

class HalamanBeranda extends StatefulWidget {
  const HalamanBeranda({super.key});

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  final _cariController = TextEditingController();
  Timer? _jeda;

  @override
  void dispose() {
    _jeda?.cancel();
    _cariController.dispose();
    super.dispose();
  }

  /// Debounce: tunggu 400 ms setelah pengguna berhenti mengetik, baru minta ke server.
  void _saatMengetik(String teks) {
    _jeda?.cancel();
    _jeda = Timer(
      const Duration(milliseconds: 400),
      () => context.read<BarangStore>().cariKataKunci(teks.trim()),
    );
    setState(() {}); // agar tombol hapus (x) muncul/hilang
  }

  void _hapusPencarian() {
    _cariController.clear();
    _jeda?.cancel();
    context.read<BarangStore>().cariKataKunci('');
    setState(() {});
  }

  /// Dipanggil setelah kartu digeser dan pengguna menekan Hapus pada dialog konfirmasi.
  /// Kartu langsung hilang (hapus optimistis); jika server gagal, kartu dikembalikan.
  Future<void> _hapusLewatGeser(Barang barang) async {
    final store = context.read<BarangStore>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.hapus(barang);
      messenger.showSnackBar(SnackBar(content: Text('Laporan "${barang.nama}" dihapus')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.pesan)));
    }
  }

  void _bukaDetail(Barang barang) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => HalamanDetail(id: barang.id)));
  }

  @override
  Widget build(BuildContext context) {
    // watch: widget ini dibangun ulang setiap kali BarangStore memanggil notifyListeners()
    final store = context.watch<BarangStore>();
    final pengumuman = context.read<SumberPengumuman?>();

    return Scaffold(
      appBar: AppBar(title: const Text('Temuin')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Image.asset('assets/images/logo_temuin.png', height: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _cariController,
                    onChanged: _saatMengetik,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari barang atau lokasi...',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      suffixIcon: _cariController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(Icons.close),
                              onPressed: _hapusPencarian,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 8,
              children: [
                for (final (label, nilai) in [
                  ('Semua', null),
                  ('Hilang', 'Hilang'),
                  ('Ditemukan', 'Ditemukan'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: store.jenis == nilai,
                    onSelected: (_) => store.pilihJenis(nilai),
                  ),
              ],
            ),
          ),
          if (pengumuman != null) _BannerPengumuman(sumber: pengumuman),
          Expanded(child: _isiDaftar(store)),
        ],
      ),
    );
  }

  Widget _isiDaftar(BarangStore store) {
    final daftar = store.daftar;
    if (store.memuat && daftar.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (store.error != null && daftar.isEmpty) {
      return _PesanError(pesan: store.error!, onCobaLagi: store.muat);
    }

    return RefreshIndicator(
      onRefresh: store.muat,
      child: CustomScrollView(
        // selalu bisa ditarik walau isi sedikit
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      store.kataKunci.isEmpty ? 'Laporan terbaru' : 'Hasil "${store.kataKunci}"',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (store.memuat)
                    const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Text('${daftar.length} laporan'),
                ],
              ),
            ),
          ),
          if (daftar.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('Tidak ada laporan yang cocok')),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
              sliver: SliverList.builder(
                itemCount: daftar.length,
                itemBuilder: (context, index) {
                  final barang = daftar[index];
                  // Tugas P12 no. 1: geser ke kiri untuk hapus, tetap meminta konfirmasi dulu
                  return Dismissible(
                    key: ValueKey('barang-${barang.id}'),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (_) => konfirmasiHapus(context, barang),
                    onDismissed: (_) => _hapusLewatGeser(barang),
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.delete_outline,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                    child: KartuBarang(barang: barang, onTap: () => _bukaDetail(barang)),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Pengumuman kampus dari Firestore. StreamBuilder ikut berubah saat data di Firestore berubah.
class _BannerPengumuman extends StatelessWidget {
  const _BannerPengumuman({required this.sumber});

  final SumberPengumuman sumber;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Pengumuman>>(
      stream: sumber.pantau(),
      builder: (context, snapshot) {
        final daftar = snapshot.data ?? [];
        if (daftar.isEmpty) return const SizedBox.shrink();

        final skema = Theme.of(context).colorScheme;
        return SizedBox(
          height: 96,
          child: PageView(
            controller: PageController(viewportFraction: 0.92),
            children: [
              for (final p in daftar)
                Card(
                  color: skema.secondaryContainer,
                  child: ListTile(
                    leading: Icon(Icons.campaign_outlined, color: skema.onSecondaryContainer),
                    title: Text(p.judul, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(p.isi, maxLines: 2, overflow: TextOverflow.ellipsis),
                    // ketuk banner -> halaman Detail Pengumuman
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => HalamanDetailPengumuman(pengumuman: p)),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PesanError extends StatelessWidget {
  const _PesanError({required this.pesan, required this.onCobaLagi});

  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
