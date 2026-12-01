/// Format dan hitung waktu. Tanpa dependensi Flutter agar mudah diuji.
const _bulanPanjang = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// 2026-10-01 08:00 -> "1 Oktober 2026, 08.00"
String formatTanggalWaktu(DateTime t) {
  final jam = t.hour.toString().padLeft(2, '0');
  final menit = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${_bulanPanjang[t.month - 1]} ${t.year}, $jam.$menit';
}

/// Selisih waktu dalam kalimat singkat: "baru saja", "5 menit lalu", "3 hari lalu", dst.
/// [sekarang] diberikan dari luar supaya hasilnya bisa diuji.
String waktuRelatif(DateTime dibuat, DateTime sekarang) {
  final selisih = sekarang.difference(dibuat);
  // selisih negatif terjadi jika jam HP lebih lambat dari jam server
  if (selisih.inMinutes < 1) return 'baru saja';
  if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
  if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
  if (selisih.inDays == 1) return 'kemarin';
  if (selisih.inDays < 30) return '${selisih.inDays} hari lalu';
  if (selisih.inDays < 365) return '${selisih.inDays ~/ 30} bulan lalu';
  return '${selisih.inDays ~/ 365} tahun lalu';
}
