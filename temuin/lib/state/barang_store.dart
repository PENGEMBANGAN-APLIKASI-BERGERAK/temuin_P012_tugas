import 'package:flutter/foundation.dart';

import '../barang.dart';
import '../barang_service.dart';
import 'pengaturan.dart';

/// Satu sumber data laporan untuk seluruh aplikasi.
/// Halaman cukup membaca store ini; setiap perubahan memanggil notifyListeners()
/// sehingga semua halaman yang "menonton" ikut diperbarui.
class BarangStore extends ChangeNotifier {
  BarangStore({required this.service, required this.pengaturan}) {
    _sembunyikanSelesai = pengaturan.sembunyikanSelesai;
    pengaturan.addListener(_pengaturanBerubah);
  }

  final BarangService service;
  final Pengaturan pengaturan;

  List<Barang> _daftar = [];
  bool _memuat = false;
  String? _error;
  String _kataKunci = '';
  String? _jenis;
  late bool _sembunyikanSelesai;
  int _versi = 0;

  // ---- dibaca oleh tampilan ----
  List<Barang> get daftar => List.unmodifiable(_daftar);
  bool get memuat => _memuat;
  String? get error => _error;
  String get kataKunci => _kataKunci;
  String? get jenis => _jenis;

  /// Bertambah setiap kali data laporan diubah (tambah, ubah, hapus). Halaman yang memuat data
  /// sendiri, seperti tab Kontak, memakainya untuk tahu kapan harus memuat ulang.
  int get versi => _versi;

  Barang? cari(int id) => _daftar.where((b) => b.id == id).firstOrNull;

  // ---- membaca dari server ----
  Future<void> muat() async {
    _memuat = true;
    _error = null;
    notifyListeners();
    try {
      _daftar = await service.ambilSemua(
        q: _kataKunci,
        jenis: _jenis,
        hanyaAktif: _sembunyikanSelesai,
      );
    } on ApiException catch (e) {
      _error = e.pesan;
    } finally {
      _memuat = false;
      notifyListeners();
    }
  }

  void cariKataKunci(String teks) {
    if (teks == _kataKunci) return;
    _kataKunci = teks;
    muat();
  }

  void pilihJenis(String? jenis) {
    _jenis = jenis;
    muat();
  }

  void _pengaturanBerubah() {
    if (pengaturan.sembunyikanSelesai != _sembunyikanSelesai) {
      _sembunyikanSelesai = pengaturan.sembunyikanSelesai;
      muat();
    }
  }

  // ---- mengubah data ----
  Future<Barang> tambah(Barang barang) async {
    final hasil = await service.kirim(barang);
    _daftar = [hasil, ..._daftar];
    _dataBerubah();
    return hasil;
  }

  Future<Barang> ubah(Barang barang) async {
    final hasil = await service.ubah(barang);
    _ganti(hasil);
    return hasil;
  }

  Future<Barang> ubahStatusSelesai(Barang barang, bool selesai) async {
    final hasil = await service.ubahStatusSelesai(barang.id, selesai);
    _ganti(hasil);
    return hasil;
  }

  /// Hapus "optimistis": langsung hilang dari layar, dikembalikan jika server gagal.
  Future<void> hapus(Barang barang) async {
    final posisi = _daftar.indexWhere((b) => b.id == barang.id);
    _daftar = [..._daftar]..removeWhere((b) => b.id == barang.id);
    _dataBerubah();
    try {
      await service.hapus(barang.id);
    } on ApiException {
      _daftar = [..._daftar]..insert(posisi < 0 ? 0 : posisi, barang);
      _dataBerubah();
      rethrow;
    }
  }

  /// Mengubah nomor HP pada semua [laporan] milik satu kontak (satu PATCH per laporan).
  /// Jika salah satu gagal, laporan yang sudah terubah dikembalikan ke nomor lamanya,
  /// lalu error dilempar ulang, sehingga satu kontak tidak berakhir dengan nomor yang berbeda-beda.
  Future<List<Barang>> ubahKontak(List<Barang> laporan, String kontakBaru) async {
    final sudahDiubah = <Barang>[]; // data LAMA dari laporan yang sudah berhasil diubah
    final hasil = <Barang>[];
    try {
      for (final lama in laporan) {
        final baru = await service.ubahKontak(lama.id, kontakBaru);
        sudahDiubah.add(lama);
        hasil.add(baru);
      }
    } on ApiException {
      for (final lama in sudahDiubah) {
        try {
          await service.ubahKontak(lama.id, lama.kontak);
        } on ApiException {
          // pemulihan dilakukan sebisanya; error asli tetap dilempar di bawah
        }
      }
      rethrow;
    }
    _daftar = [for (final b in _daftar) hasil.where((h) => h.id == b.id).firstOrNull ?? b];
    _dataBerubah();
    return hasil;
  }

  void _dataBerubah() {
    _versi++;
    notifyListeners();
  }

  void _ganti(Barang baru) {
    _daftar = [for (final b in _daftar) b.id == baru.id ? baru : b];
    _dataBerubah();
  }

  @override
  void dispose() {
    pengaturan.removeListener(_pengaturanBerubah);
    super.dispose();
  }
}
