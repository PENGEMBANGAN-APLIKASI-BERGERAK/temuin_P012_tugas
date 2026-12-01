import 'barang.dart';

/// Satu entri buku telepon: pelapor yang mencantumkan nomor HP, beserta laporan-laporannya.
/// Tanpa dependensi Flutter agar mudah diuji.
class KontakPelapor {
  const KontakPelapor({required this.nama, required this.nomor, required this.laporan});

  final String nama;
  final String nomor; // angka saja, ditampilkan lewat formatNomor()
  final List<Barang> laporan;

  /// Huruf awal untuk avatar: "Petugas Perpustakaan" -> "PP", "Rafi" -> "R".
  String get inisial {
    final kata = nama.trim().split(RegExp(r'\s+')).where((k) => k.isNotEmpty).toList();
    if (kata.isEmpty) return '?';
    if (kata.length == 1) return kata.first[0].toUpperCase();
    return (kata.first[0] + kata.last[0]).toUpperCase();
  }

  /// Cocok jika nama memuat kata kunci, atau nomor memuat angka yang diketik.
  bool cocokDengan(String kueri) {
    final kecil = kueri.trim().toLowerCase();
    if (kecil.isEmpty) return true;
    if (nama.toLowerCase().contains(kecil)) return true;
    final angka = hanyaAngka(kecil);
    return angka.isNotEmpty && nomor.contains(angka);
  }
}

/// "0812-0000-1111" -> "081200001111"
String hanyaAngka(String teks) => teks.replaceAll(RegExp(r'\D'), '');

/// "081200001111" -> "0812-0000-1111". Nomor pendek (8 digit atau kurang) tidak diubah.
String formatNomor(String mentah) {
  final angka = hanyaAngka(mentah);
  if (angka.length <= 8) return angka;
  return '${angka.substring(0, 4)}-${angka.substring(4, 8)}-${angka.substring(8)}';
}

/// Menyusun buku telepon dari daftar laporan.
///
/// - Hanya pelapor yang mencantumkan nomor HP yang masuk.
/// - Nomor yang sama (walau penulisannya berbeda, misalnya dengan atau tanpa tanda hubung)
///   dianggap satu kontak, dan semua laporannya dikumpulkan di dalamnya.
/// - Hasil terurut abjad menurut nama.
List<KontakPelapor> bukuTelepon(List<Barang> semua) {
  final peta = <String, List<Barang>>{};
  for (final b in semua) {
    final nomor = hanyaAngka(b.kontak);
    if (nomor.isEmpty) continue;
    (peta[nomor] ??= []).add(b);
  }
  final hasil = [
    for (final e in peta.entries)
      KontakPelapor(nama: e.value.first.pelapor, nomor: e.key, laporan: e.value),
  ];
  hasil.sort((a, b) {
    final urutan = a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
    return urutan != 0 ? urutan : a.nomor.compareTo(b.nomor);
  });
  return hasil;
}

/// Memeriksa nomor HP yang diketik pengguna. Aturannya sama dengan yang dipakai server:
/// diawali 08 dan panjang 10-13 digit. Tanda hubung dan spasi diabaikan.
String? validasiNomorHp(String nilai) {
  final angka = hanyaAngka(nilai);
  if (angka.isEmpty) return 'Nomor HP wajib diisi';
  if (!angka.startsWith('08')) return 'Nomor HP harus diawali 08';
  if (angka.length < 10 || angka.length > 13) return 'Nomor HP harus 10-13 digit';
  return null;
}
