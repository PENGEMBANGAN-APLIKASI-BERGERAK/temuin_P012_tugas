class Barang {
  const Barang({
    required this.id,
    required this.nama,
    required this.jenis,
    required this.kategori,
    required this.lokasi,
    required this.tanggal,
    this.deskripsi = '',
    this.pelapor = 'Anonim',
    this.kontak = '',
    this.selesai = false,
    this.diubah,
  });

  final int id;
  final String nama;
  final String jenis; // 'Hilang' atau 'Ditemukan'
  final String kategori;
  final String lokasi;
  final DateTime tanggal;
  final String deskripsi;
  final String pelapor;
  final String kontak;
  final bool selesai; // true jika barang sudah kembali ke pemiliknya

  /// Waktu laporan terakhir diubah (diisi server). null = belum pernah diubah.
  final DateTime? diubah;

  /// Salinan dengan beberapa field diganti. Objek Barang tidak pernah diubah langsung.
  Barang copyWith({
    String? nama,
    String? jenis,
    String? kategori,
    String? lokasi,
    String? deskripsi,
    String? kontak,
    bool? selesai,
  }) {
    return Barang(
      id: id,
      nama: nama ?? this.nama,
      jenis: jenis ?? this.jenis,
      kategori: kategori ?? this.kategori,
      lokasi: lokasi ?? this.lokasi,
      tanggal: tanggal,
      deskripsi: deskripsi ?? this.deskripsi,
      pelapor: pelapor,
      kontak: kontak ?? this.kontak,
      selesai: selesai ?? this.selesai,
      diubah: diubah,
    );
  }

  /// Membuat objek Barang dari JSON yang dikirim server.
  factory Barang.fromJson(Map<String, dynamic> json) {
    return Barang(
      id: json['id'] as int,
      nama: json['nama'] as String,
      jenis: json['jenis'] as String,
      kategori: json['kategori'] as String,
      lokasi: json['lokasi'] as String,
      tanggal: DateTime.parse(json['tanggal'] as String),
      deskripsi: json['deskripsi'] as String? ?? '',
      pelapor: json['pelapor'] as String? ?? 'Anonim',
      kontak: json['kontak'] as String? ?? '',
      selesai: json['selesai'] as bool? ?? false,
      diubah: json['diubah'] == null ? null : DateTime.parse(json['diubah'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'jenis': jenis,
    'kategori': kategori,
    'lokasi': lokasi,
    'tanggal': tanggal.toIso8601String(),
    'deskripsi': deskripsi,
    'pelapor': pelapor,
    'kontak': kontak,
    'selesai': selesai,
  };
}
