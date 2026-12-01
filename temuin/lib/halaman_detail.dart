import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'barang.dart';
import 'barang_service.dart';
import 'dialog_hapus.dart';
import 'state/barang_store.dart';
import 'halaman_lapor.dart';
import 'kartu_barang.dart';
import 'ringkasan.dart';
import 'salin.dart';
import 'tema.dart';
import 'waktu.dart';

enum _Aksi { ubah, tandaiSelesai, salinRingkasan, hapus }

/// Halaman detail: tampilkan data dari store dulu, lalu ambil versi terbaru dari server.
class HalamanDetail extends StatefulWidget {
  const HalamanDetail({super.key, required this.id});

  final int id;

  @override
  State<HalamanDetail> createState() => _HalamanDetailState();
}

class _HalamanDetailState extends State<HalamanDetail> {
  late Future<Barang> _future = context.read<BarangService>().ambilSatu(widget.id);

  Future<void> _segarkan() async {
    final future = context.read<BarangService>().ambilSatu(widget.id);
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // error ditampilkan oleh FutureBuilder
    }
  }

  void _tampilkan(Barang terbaru) {
    setState(() {
      _future = Future.value(terbaru);
    });
  }

  // ScaffoldMessenger diambil lebih dulu supaya tombol "Batalkan" pada SnackBar tetap bisa
  // menampilkan pesan walau pengguna sudah meninggalkan halaman ini.
  ScaffoldMessengerState? _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  void _pesan(String teks, {SnackBarAction? aksi}) {
    _messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          action: aksi,
          duration: Duration(seconds: aksi == null ? 4 : 6),
        ),
      );
  }

  /// Membatalkan perubahan status selesai: mengembalikan ke kebalikan dari [barang].
  Future<void> _batalkanStatus(BarangStore store, Barang barang) async {
    try {
      final hasil = await store.ubahStatusSelesai(barang, !barang.selesai);
      if (mounted) _tampilkan(hasil);
      _pesan(hasil.selesai ? 'Ditandai sudah kembali ke pemilik' : 'Ditandai belum kembali');
    } on ApiException catch (e) {
      _pesan(e.pesan);
    }
  }

  Future<void> _jalankan(_Aksi aksi, Barang barang) async {
    final store = context.read<BarangStore>();
    try {
      switch (aksi) {
        case _Aksi.ubah:
          final hasil = await Navigator.push<Barang>(
            context,
            MaterialPageRoute(builder: (_) => HalamanLapor(barangLama: barang)),
          );
          if (hasil != null) {
            _tampilkan(hasil);
            _pesan('Perubahan disimpan');
          }
        case _Aksi.tandaiSelesai:
          final hasil = await store.ubahStatusSelesai(barang, !barang.selesai);
          _tampilkan(hasil);
          _pesan(
            hasil.selesai ? 'Ditandai sudah kembali ke pemilik' : 'Ditandai belum kembali',
            aksi: SnackBarAction(label: 'Batalkan', onPressed: () => _batalkanStatus(store, hasil)),
          );
        case _Aksi.salinRingkasan:
          await salinKeClipboard(
            context,
            ringkasanLaporan(barang, tanggal: formatTanggal(barang.tanggal)),
            'Ringkasan laporan disalin',
          );
        case _Aksi.hapus:
          final yakin = await konfirmasiHapus(context, barang);
          if (!yakin || !mounted) return;
          await store.hapus(barang);
          if (!mounted) return;
          Navigator.pop(context);
          _pesan('Laporan "${barang.nama}" dihapus');
      }
    } on ApiException catch (e) {
      if (mounted) _pesan(e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    // data yang sudah ada di daftar, ditampilkan selama data terbaru dimuat
    final barangAwal = context.read<BarangStore>().cari(widget.id);

    return FutureBuilder<Barang>(
      future: _future,
      builder: (context, snapshot) {
        final memuat = snapshot.connectionState != ConnectionState.done;
        final error = snapshot.error;
        final barang = snapshot.data ?? barangAwal;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Laporan'),
            actions: [
              if (barang != null && !memuat)
                PopupMenuButton<_Aksi>(
                  tooltip: 'Aksi',
                  onSelected: (aksi) => _jalankan(aksi, barang),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: _Aksi.ubah,
                      child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Ubah')),
                    ),
                    PopupMenuItem(
                      value: _Aksi.tandaiSelesai,
                      child: ListTile(
                        leading: const Icon(Icons.verified_outlined),
                        title: Text(
                          barang.selesai ? 'Tandai belum kembali' : 'Tandai sudah kembali',
                        ),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _Aksi.salinRingkasan,
                      child: ListTile(
                        leading: Icon(Icons.copy_all_outlined),
                        title: Text('Salin ringkasan'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: _Aksi.hapus,
                      child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Hapus')),
                    ),
                  ],
                ),
            ],
          ),
          body: () {
            if (error is ApiException && error.statusCode == 404) {
              return _Kosong(pesan: error.pesan);
            }
            if (barang == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return RefreshIndicator(
              onRefresh: _segarkan,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (memuat) const LinearProgressIndicator(),
                  if (error != null)
                    MaterialBanner(
                      content: Text('Menampilkan data tersimpan. $error'),
                      actions: [TextButton(onPressed: _segarkan, child: const Text('Coba lagi'))],
                    ),
                  _IsiDetail(barang: barang),
                ],
              ),
            );
          }(),
        );
      },
    );
  }
}

class _IsiDetail extends StatelessWidget {
  const _IsiDetail({required this.barang});

  final Barang barang;

  @override
  Widget build(BuildContext context) {
    final hilang = barang.jenis == 'Hilang';
    final skema = Theme.of(context).colorScheme;
    final status = Theme.of(context).extension<WarnaStatus>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Hero(
          tag: 'ikon-${barang.id}',
          child: Container(
            height: 160,
            decoration: BoxDecoration(
              color: skema.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(ikonKategori(barang.kategori), size: 72, color: skema.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            Chip(
              avatar: Icon(
                hilang ? Icons.search_off : Icons.check_circle_outline,
                size: 18,
                color: hilang ? status.hilang : status.ditemukan,
              ),
              label: Text(barang.jenis),
            ),
            Chip(label: Text(barang.kategori)),
            if (barang.selesai)
              Chip(
                avatar: Icon(Icons.verified, size: 18, color: status.selesai),
                label: const Text('Sudah kembali'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          barang.nama,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _BarisInfo(ikon: Icons.place_outlined, label: 'Lokasi', isi: barang.lokasi),
        _BarisInfo(ikon: Icons.event, label: 'Tanggal', isi: formatTanggal(barang.tanggal)),
        _BarisInfo(ikon: Icons.person_outline, label: 'Pelapor', isi: barang.pelapor),
        _BarisInfo(ikon: Icons.tag, label: 'ID', isi: '#${barang.id}'),
        // Inovasi: server mencatat kapan laporan terakhir diubah
        if (barang.diubah != null)
          _BarisInfo(
            ikon: Icons.update,
            label: 'Diubah',
            isi: waktuRelatif(barang.diubah!, DateTime.now()),
          ),
        const Divider(height: 32),
        const Text('Deskripsi', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(barang.deskripsi.isEmpty ? '-' : barang.deskripsi),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => salinKeClipboard(context, '#${barang.id}', 'ID #${barang.id} disalin'),
          icon: const Icon(Icons.copy),
          label: const Text('Salin ID'),
        ),
        const SizedBox(height: 8),
        if (barang.kontak.isNotEmpty && !barang.selesai)
          FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Hubungi ${barang.pelapor}: ${barang.kontak}')),
              );
            },
            icon: const Icon(Icons.phone),
            label: const Text('Hubungi pelapor'),
          ),
      ],
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.pesan});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 64),
            const SizedBox(height: 16),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali ke daftar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarisInfo extends StatelessWidget {
  const _BarisInfo({required this.ikon, required this.label, required this.isi});

  final IconData ikon;
  final String label;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(ikon, size: 20),
          const SizedBox(width: 8),
          SizedBox(width: 72, child: Text(label)),
          Expanded(
            child: Text(isi, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
