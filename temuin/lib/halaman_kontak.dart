import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'barang.dart';
import 'barang_service.dart';
import 'buku_telepon.dart';
import 'halaman_detail.dart';
import 'kartu_barang.dart';
import 'salin.dart';
import 'state/barang_store.dart';

/// Tab Buku Telepon: daftar nama dan nomor telepon pelapor, terurut abjad dan bisa dicari.
/// Ketuk satu baris untuk melihat detail, mengubah nomor, atau menghapusnya dari buku telepon.
class HalamanKontak extends StatefulWidget {
  const HalamanKontak({super.key});

  @override
  State<HalamanKontak> createState() => _HalamanKontakState();
}

class _HalamanKontakState extends State<HalamanKontak> {
  final _cariController = TextEditingController();
  String _kueri = '';
  Future<List<Barang>>? _future;
  int? _versiDimuat;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  void _muatUlang() {
    // kurung kurawal wajib: setState tidak boleh menerima callback yang mengembalikan Future
    setState(() {
      _future = context.read<BarangService>().ambilSemua();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Daftar kontak dimuat tanpa filter beranda. `versi` di store bertambah setiap ada laporan
    // yang ditambah, diubah, atau dihapus, sehingga tab ini memuat ulang dengan sendirinya.
    final versi = context.select<BarangStore, int>((s) => s.versi);
    if (_future == null || versi != _versiDimuat) {
      _versiDimuat = versi;
      _future = context.read<BarangService>().ambilSemua();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Buku Telepon')),
      body: FutureBuilder<List<Barang>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData && snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData) {
            return _PesanTengah(
              ikon: Icons.cloud_off,
              pesan: 'Kontak gagal dimuat.',
              aksi: FilledButton(onPressed: _muatUlang, child: const Text('Coba lagi')),
            );
          }

          final semua = bukuTelepon(snapshot.data!);
          final tampil = semua.where((k) => k.cocokDengan(_kueri)).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  controller: _cariController,
                  onChanged: (nilai) => setState(() => _kueri = nilai),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau nomor',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: _kueri.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _cariController.clear();
                              setState(() => _kueri = '');
                            },
                          ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${tampil.length} kontak',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ),
              Expanded(
                child: tampil.isEmpty
                    ? _PesanTengah(
                        ikon: Icons.search_off,
                        pesan: semua.isEmpty
                            ? 'Belum ada pelapor yang mencantumkan nomor HP.'
                            : 'Tidak ada kontak yang cocok dengan "$_kueri".',
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          _muatUlang();
                          try {
                            await _future;
                          } catch (_) {
                            // error ditampilkan oleh FutureBuilder
                          }
                        },
                        child: ListView.builder(
                          itemCount: tampil.length,
                          itemBuilder: (context, i) {
                            final k = tampil[i];
                            return ListTile(
                              leading: Hero(
                                tag: 'kontak-${k.nomor}',
                                child: CircleAvatar(child: Text(k.inisial)),
                              ),
                              title: Text(k.nama),
                              subtitle: Text(formatNomor(k.nomor)),
                              trailing: Text(
                                '${k.laporan.length} laporan',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => HalamanDetailKontak(kontak: k)),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum _AksiKontak { ubahNomor, hapus }

/// Detail satu kontak: nama, nomor, dan laporan miliknya. Menu Aksi untuk mengubah nomor
/// (UPDATE) atau menghapus kontak dari buku telepon (DELETE).
class HalamanDetailKontak extends StatefulWidget {
  const HalamanDetailKontak({super.key, required this.kontak});

  final KontakPelapor kontak;

  @override
  State<HalamanDetailKontak> createState() => _HalamanDetailKontakState();
}

class _HalamanDetailKontakState extends State<HalamanDetailKontak> {
  late KontakPelapor _kontak = widget.kontak;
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

  /// Mengembalikan nomor lama pada [laporan]. Dipanggil dari tombol "Batalkan".
  Future<void> _kembalikan(BarangStore store, List<Barang> laporan, String nomorLama) async {
    try {
      await store.ubahKontak(laporan, nomorLama);
      _pesan('Dibatalkan, nomor dikembalikan');
    } on ApiException catch (e) {
      _pesan(e.pesan);
    }
  }

  Future<void> _ubahNomor() async {
    final nomorBaru = await showDialog<String>(
      context: context,
      builder: (_) => _DialogNomor(awal: _kontak.nomor),
    );
    if (nomorBaru == null || nomorBaru == _kontak.nomor || !mounted) return;

    final store = context.read<BarangStore>();
    final lama = _kontak;
    try {
      final hasil = await store.ubahKontak(lama.laporan, nomorBaru);
      if (!mounted) return;
      setState(() {
        _kontak = KontakPelapor(nama: lama.nama, nomor: nomorBaru, laporan: hasil);
      });
      _pesan(
        'Nomor ${lama.nama} diubah',
        aksi: SnackBarAction(
          label: 'Batalkan',
          onPressed: () => _kembalikan(store, hasil, lama.nomor),
        ),
      );
    } on ApiException catch (e) {
      _pesan(e.pesan);
    }
  }

  Future<void> _hapusDariBukuTelepon() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.person_remove_outlined),
        title: const Text('Hapus dari buku telepon?'),
        content: Text(
          'Nomor ${formatNomor(_kontak.nomor)} akan dihapus dari ${_kontak.laporan.length} '
          'laporan milik ${_kontak.nama}. Laporannya tidak ikut dihapus.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus nomor')),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    final store = context.read<BarangStore>();
    final lama = _kontak;
    try {
      final hasil = await store.ubahKontak(lama.laporan, '');
      if (!mounted) return;
      Navigator.pop(context);
      _pesan(
        '${lama.nama} dihapus dari buku telepon',
        aksi: SnackBarAction(
          label: 'Batalkan',
          onPressed: () => _kembalikan(store, hasil, lama.nomor),
        ),
      );
    } on ApiException catch (e) {
      _pesan(e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kontak'),
        actions: [
          PopupMenuButton<_AksiKontak>(
            tooltip: 'Aksi',
            onSelected: (aksi) => switch (aksi) {
              _AksiKontak.ubahNomor => _ubahNomor(),
              _AksiKontak.hapus => _hapusDariBukuTelepon(),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _AksiKontak.ubahNomor,
                child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Ubah nomor')),
              ),
              PopupMenuItem(
                value: _AksiKontak.hapus,
                child: ListTile(
                  leading: Icon(Icons.person_remove_outlined),
                  title: Text('Hapus dari buku telepon'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Hero(
              tag: 'kontak-${widget.kontak.nomor}',
              child: CircleAvatar(
                radius: 48,
                child: Text(_kontak.inisial, style: const TextStyle(fontSize: 32)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(_kontak.nama, textAlign: TextAlign.center, style: tema.headlineSmall),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.phone_outlined),
            title: Text('Nomor telepon', style: tema.bodySmall),
            subtitle: Text(formatNomor(_kontak.nomor), style: tema.bodyLarge),
            trailing: IconButton(
              tooltip: 'Salin nomor',
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => salinKeClipboard(context, _kontak.nomor, 'Nomor disalin'),
            ),
          ),
          const Divider(height: 32),
          Text('Laporan oleh ${_kontak.nama}', style: tema.titleMedium),
          const SizedBox(height: 8),
          for (final b in _kontak.laporan)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(ikonKategori(b.kategori)),
              title: Text(b.nama),
              subtitle: Text('${b.jenis} · ${formatTanggal(b.tanggal)}'),
              trailing: const Icon(Icons.chevron_right),
              // laporan dibuka lewat detail yang sama, jadi datanya tetap diambil terbaru dari server
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => HalamanDetail(id: b.id)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dialog untuk mengetik nomor baru. Tombol Simpan memeriksa aturan nomor HP lebih dulu.
class _DialogNomor extends StatefulWidget {
  const _DialogNomor({required this.awal});

  final String awal;

  @override
  State<_DialogNomor> createState() => _DialogNomorState();
}

class _DialogNomorState extends State<_DialogNomor> {
  late final _controller = TextEditingController(text: widget.awal);
  String? _salah;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final salah = validasiNomorHp(_controller.text);
    if (salah != null) {
      setState(() => _salah = salah);
      return;
    }
    Navigator.pop(context, hanyaAngka(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah nomor telepon'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.phone,
        // huruf, spasi, dan tanda hubung otomatis dibuang, juga saat paste
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(13),
        ],
        decoration: InputDecoration(
          labelText: 'Nomor HP',
          helperText: '10-13 digit, diawali 08',
          errorText: _salah,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _simpan, child: const Text('Simpan')),
      ],
    );
  }
}

class _PesanTengah extends StatelessWidget {
  const _PesanTengah({required this.ikon, required this.pesan, this.aksi});

  final IconData ikon;
  final String pesan;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 48),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            if (aksi != null) ...[const SizedBox(height: 16), aksi!],
          ],
        ),
      ),
    );
  }
}
