import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'barang.dart';
import 'barang_service.dart';
import 'state/barang_store.dart';
import 'draf.dart';
import 'kartu_barang.dart';
import 'state/pengaturan.dart';

/// Form laporan. Jika [barangLama] diisi, form berada dalam mode UBAH (PUT), bukan LAPOR (POST).
class HalamanLapor extends StatefulWidget {
  const HalamanLapor({super.key, this.barangLama, this.jenisAwal = 'Hilang'});

  final Barang? barangLama;
  final String jenisAwal;

  @override
  State<HalamanLapor> createState() => _HalamanLaporState();
}

class _HalamanLaporState extends State<HalamanLapor> {
  static const _kategori = [
    'Elektronik',
    'Dompet & Kartu',
    'Kunci',
    'Tas',
    'Buku & Alat Tulis',
    'Lainnya',
  ];

  final _formKey = GlobalKey<FormState>();
  late final _lama = widget.barangLama;
  late final _namaController = TextEditingController(text: _lama?.nama);
  late final _lokasiController = TextEditingController(text: _lama?.lokasi);
  late final _deskripsiController = TextEditingController(text: _lama?.deskripsi);
  late String _jenis = _lama?.jenis ?? widget.jenisAwal;
  late String _kategoriDipilih = _lama?.kategori ?? 'Elektronik';
  late bool _tampilkanKontak = _lama == null || _lama.kontak.isNotEmpty;
  bool _mengirim = false;
  int? _idDraf; // terisi jika form berasal dari draf
  Map<String, dynamic> _salahServer = {};
  int _jumlahDraf = 0; // angka pada badge ikon draf

  @override
  void initState() {
    super.initState();
    if (widget.barangLama == null) _muatJumlahDraf();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _lokasiController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  // ---------- Validasi di HP ----------
  String? _validasiNama(String? nilai) {
    final teks = nilai?.trim() ?? '';
    if (teks.isEmpty) return 'Nama barang wajib diisi';
    if (teks.length < 3) return 'Minimal 3 karakter';
    return _salahServer['nama'] as String?;
  }

  String? _validasiLokasi(String? nilai) {
    if ((nilai?.trim() ?? '').isEmpty) return 'Lokasi wajib diisi';
    return _salahServer['lokasi'] as String?;
  }

  // ---------- Kirim ke server ----------
  Future<void> _kirim() async {
    _salahServer = {};
    if (!_formKey.currentState!.validate()) return;

    final store = context.read<BarangStore>();
    final pengaturan = context.read<Pengaturan>();
    final penyimpananDraf = context.read<PenyimpananDraf>();
    final nama = _namaController.text.trim();
    final lokasi = _lokasiController.text.trim();
    final deskripsi = _deskripsiController.text.trim();
    final kontak = _tampilkanKontak ? pengaturan.noHp : '';

    setState(() => _mengirim = true);
    try {
      final Barang hasil;
      if (_lama != null) {
        // mode UBAH: salin data lama, ganti field yang diedit, kirim dengan PUT
        hasil = await store.ubah(
          _lama.copyWith(
            nama: nama,
            jenis: _jenis,
            kategori: _kategoriDipilih,
            lokasi: lokasi,
            deskripsi: deskripsi,
            kontak: kontak,
          ),
        );
      } else {
        // mode LAPOR: buat laporan baru dengan POST
        hasil = await store.tambah(
          Barang(
            id: 0, // diabaikan server
            nama: nama,
            jenis: _jenis,
            kategori: _kategoriDipilih,
            lokasi: lokasi,
            tanggal: DateTime.now(),
            deskripsi: deskripsi,
            pelapor: pengaturan.nama.isEmpty ? 'Anonim' : pengaturan.nama,
            kontak: kontak,
          ),
        );
        if (_idDraf != null) await penyimpananDraf.hapus(_idDraf!);
      }
      if (!mounted) return;
      Navigator.pop(context, hasil);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _salahServer = e.detail);
      _formKey.currentState!.validate(); // tampilkan pesan dari server di bawah field
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.pesan)));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  // ---------- Penjaga perubahan (mode ubah) ----------
  /// True jika isian berbeda dari data lama. Dipakai untuk menahan tombol Kembali.
  bool get _berubah {
    final lama = _lama;
    if (lama == null) return false;
    return _namaController.text.trim() != lama.nama ||
        _lokasiController.text.trim() != lama.lokasi ||
        _deskripsiController.text.trim() != lama.deskripsi ||
        _jenis != lama.jenis ||
        _kategoriDipilih != lama.kategori ||
        _tampilkanKontak != lama.kontak.isNotEmpty;
  }

  Future<void> _saatKembali(bool sudahKeluar, Object? hasil) async {
    if (sudahKeluar) return;
    final buang = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Perubahan pada laporan ini belum disimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Lanjut mengedit'),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buang')),
        ],
      ),
    );
    if (buang == true && mounted) Navigator.pop(context);
  }

  // ---------- Draf di SQLite ----------
  Future<void> _muatJumlahDraf() async {
    try {
      final daftar = await context.read<PenyimpananDraf>().semua();
      if (!mounted) return;
      setState(() => _jumlahDraf = daftar.length);
    } catch (_) {
      // badge hanya pelengkap; jika database gagal dibuka, form tetap bisa dipakai
    }
  }

  Future<void> _simpanDraf() async {
    final id = await context.read<PenyimpananDraf>().simpan(
      Draf(
        id: _idDraf,
        nama: _namaController.text.trim(),
        jenis: _jenis,
        kategori: _kategoriDipilih,
        lokasi: _lokasiController.text.trim(),
        deskripsi: _deskripsiController.text.trim(),
        dibuat: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() => _idDraf = id);
    _muatJumlahDraf();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Draf disimpan di HP')));
  }

  void _isiDariDraf(Draf d) {
    setState(() {
      _idDraf = d.id;
      _namaController.text = d.nama;
      _lokasiController.text = d.lokasi;
      _deskripsiController.text = d.deskripsi;
      _jenis = d.jenis;
      _kategoriDipilih = d.kategori;
    });
  }

  Future<void> _bukaDaftarDraf() async {
    final penyimpananDraf = context.read<PenyimpananDraf>();
    final daftar = await penyimpananDraf.semua();
    if (!mounted) return;
    final dipilih = await showModalBottomSheet<Draf>(
      context: context,
      showDragHandle: true,
      builder: (context) => daftar.isEmpty
          ? const SizedBox(height: 120, child: Center(child: Text('Belum ada draf')))
          : ListView(
              shrinkWrap: true,
              children: [
                for (final d in daftar)
                  ListTile(
                    leading: Icon(ikonKategori(d.kategori)),
                    title: Text(d.nama.isEmpty ? '(tanpa nama)' : d.nama),
                    subtitle: Text('${d.jenis} · ${formatTanggal(d.dibuat)}'),
                    trailing: IconButton(
                      tooltip: 'Hapus draf',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await penyimpananDraf.hapus(d.id!);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                    onTap: () => Navigator.pop(context, d),
                  ),
              ],
            ),
    );
    if (!mounted) return;
    _muatJumlahDraf();
    if (dipilih != null) _isiDariDraf(dipilih);
  }

  @override
  Widget build(BuildContext context) {
    final pengaturan = context.watch<Pengaturan>();
    final modeUbah = _lama != null;

    return PopScope<Object?>(
      canPop: !_berubah,
      onPopInvokedWithResult: _saatKembali,
      child: Scaffold(
        appBar: AppBar(
          title: Text(modeUbah ? 'Ubah Laporan' : 'Lapor Barang'),
          actions: [
            if (!modeUbah)
              IconButton(
                tooltip: 'Draf tersimpan',
                onPressed: _bukaDaftarDraf,
                icon: Badge(
                  isLabelVisible: _jumlahDraf > 0,
                  label: Text('$_jumlahDraf'),
                  child: const Icon(Icons.drafts_outlined),
                ),
              ),
          ],
        ),
        body: Form(
          key: _formKey,
          // setelah ada error, pesan diperbarui setiap kali pengguna mengetik
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          // mode ubah: bangun ulang saat isian berubah agar penjaga Kembali selalu terbaru
          onChanged: () {
            if (modeUbah) setState(() {});
          },
          // form pendek: semua isian dibangun sekaligus (bukan ListView yang malas/lazy)
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'Hilang',
                      label: Text('Hilang'),
                      icon: Icon(Icons.search_off),
                    ),
                    ButtonSegment(
                      value: 'Ditemukan',
                      label: Text('Ditemukan'),
                      icon: Icon(Icons.check_circle_outline),
                    ),
                  ],
                  selected: {_jenis},
                  onSelectionChanged: (pilihan) => setState(() => _jenis = pilihan.first),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _namaController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: _validasiNama,
                  decoration: const InputDecoration(
                    labelText: 'Nama barang *',
                    hintText: 'Contoh: Dompet cokelat',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lokasiController,
                  textInputAction: TextInputAction.next,
                  validator: _validasiLokasi,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi *',
                    hintText: 'Contoh: Perpustakaan lantai 2',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _deskripsiController,
                  maxLines: 3,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    hintText: 'Ciri-ciri barang, warna, isi, dll.',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Kategori'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final k in _kategori)
                      ChoiceChip(
                        label: Text(k),
                        selected: _kategoriDipilih == k,
                        onSelected: (_) => setState(() => _kategoriDipilih = k),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan nomor HP saya'),
                  subtitle: Text(
                    pengaturan.noHp.isEmpty
                        ? 'Isi nomor HP di Profil → Pengaturan'
                        : pengaturan.noHp,
                  ),
                  value: _tampilkanKontak && pengaturan.noHp.isNotEmpty,
                  onChanged: pengaturan.noHp.isEmpty
                      ? null
                      : (v) => setState(() => _tampilkanKontak = v),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _mengirim ? null : _kirim,
                  icon: _mengirim
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  label: Text(
                    _mengirim
                        ? 'Mengirim...'
                        : modeUbah
                        ? 'Simpan Perubahan'
                        : 'Kirim Laporan',
                  ),
                ),
                if (!modeUbah) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _mengirim ? null : _simpanDraf,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Simpan sebagai draf'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
