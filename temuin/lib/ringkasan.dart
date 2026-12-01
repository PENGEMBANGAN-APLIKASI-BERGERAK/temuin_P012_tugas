import 'barang.dart';

/// Teks ringkas satu laporan, siap ditempel ke grup WhatsApp atau pesan lain.
/// [tanggal] sudah berformat (misalnya "2 Okt 2026") agar fungsi ini tidak bergantung pada Flutter.
String ringkasanLaporan(Barang b, {required String tanggal}) {
  final baris = <String>[
    '[${b.jenis.toUpperCase()}] ${b.nama}',
    'Kategori: ${b.kategori}',
    'Lokasi: ${b.lokasi}',
    'Tanggal: $tanggal',
    if (b.deskripsi.isNotEmpty) 'Ciri-ciri: ${b.deskripsi}',
    // kontak tidak dibagikan jika barang sudah kembali ke pemiliknya
    if (b.kontak.isNotEmpty && !b.selesai) 'Kontak: ${b.pelapor}, ${b.kontak}',
    if (b.selesai) 'Status: sudah kembali',
    'ID laporan: #${b.id} (Temuin)',
  ];
  return baris.join('\n');
}
