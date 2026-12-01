/// Aturan validasi laporan barang. Dipisah dari server.dart agar mudah diuji
/// tanpa menjalankan server.
library;

const jenisValid = ['Hilang', 'Ditemukan'];

/// Batas panjang deskripsi (karakter).
const maksDeskripsi = 200;

final _hanyaAngka = RegExp(r'^\d+$');

/// Membersihkan nomor HP dari spasi, tanda hubung, dan titik.
/// "0812-3456-7890" -> "081234567890". Nilai null menjadi string kosong.
String bersihkanKontak(Object? mentah) =>
    (mentah ?? '').toString().replaceAll(RegExp(r'[\s\-.]'), '');

/// Mengembalikan daftar kesalahan per field. Kosong berarti valid.
Map<String, String> validasiBarang(Map<String, dynamic> isi) {
  final salah = <String, String>{};
  String teks(String field) => (isi[field] ?? '').toString().trim();

  if (teks('nama').length < 3) salah['nama'] = 'Nama barang minimal 3 karakter';
  if (!jenisValid.contains(isi['jenis'])) salah['jenis'] = 'Jenis harus Hilang atau Ditemukan';
  if (teks('kategori').isEmpty) salah['kategori'] = 'Kategori wajib diisi';
  if (teks('lokasi').isEmpty) salah['lokasi'] = 'Lokasi wajib diisi';

  // Tugas P9 no. 1: deskripsi maksimal 200 karakter.
  if (teks('deskripsi').runes.length > maksDeskripsi) {
    salah['deskripsi'] = 'Deskripsi maksimal $maksDeskripsi karakter';
  }

  // Tugas P9 no. 1: kontak (jika diisi) harus diawali 08.
  final salahKontak = validasiKontak(isi['kontak']);
  if (salahKontak != null) salah['kontak'] = salahKontak;
  return salah;
}

/// Memeriksa nomor HP. Mengembalikan pesan kesalahan, atau null jika valid atau kosong.
/// Kosong dianggap valid: itu berarti nomor dihapus.
String? validasiKontak(Object? mentah) {
  final kontak = bersihkanKontak(mentah);
  if (kontak.isEmpty) return null;
  if (!_hanyaAngka.hasMatch(kontak)) return 'Nomor HP hanya boleh berisi angka';
  if (!kontak.startsWith('08')) return 'Nomor HP harus diawali 08';
  if (kontak.length < 10 || kontak.length > 13) return 'Nomor HP harus 10-13 digit';
  return null;
}

// Isian dasar yang valid, dipakai agar validasiSebagian hanya menilai field yang dikirim.
const _dasarValid = {'nama': 'xxx', 'jenis': 'Hilang', 'kategori': 'x', 'lokasi': 'x'};

/// Validasi untuk PATCH: hanya field yang ada di [isi] yang diperiksa, dengan aturan yang sama
/// seperti POST dan PUT. Status [selesai] harus true atau false.
Map<String, String> validasiSebagian(Map<String, dynamic> isi) {
  final salah = validasiBarang({..._dasarValid, ...isi});
  if (isi.containsKey('selesai') && isi['selesai'] is! bool) {
    salah['selesai'] = 'Harus true atau false';
  }
  return salah;
}
