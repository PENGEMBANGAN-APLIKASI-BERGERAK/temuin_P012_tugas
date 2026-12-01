# Temuin P12: Update, Delete, dan State Management

## Dasar proyek

Repositori P10 dan P11 milikmu tidak dapat diakses saat menyusun tugas ini, jadi proyek berangkat dari
`temuin_P12_selesai.zip` dan `temuin_api_P12.zip` (LMS), yang sudah memuat fitur P11 dan hands-on P12.
Fitur dari tugas sebelumnya dibawa ke arsitektur provider P12: Salin ID, Salin ringkasan, Detail
Pengumuman, tab Buku Telepon, validasi server P9, dan badge jumlah draf.

Nomor HP pada form tetap diambil dari Pengaturan (desain P11 di LMS). Jika P11 milikmu masih memakai kolom
Nomor HP di form (P9), kabari agar disesuaikan.

## Tugas P12

| No. | Permintaan | Letak |
|---|---|---|
| 1 | Geser untuk hapus (`Dismissible`) dengan konfirmasi (`confirmDismiss`) | `halaman_beranda.dart`, `dialog_hapus.dart` |
| 2 | "Batalkan" pada SnackBar setelah tandai sudah kembali (`ubahStatusSelesai(..., false)`) | `halaman_detail.dart` (`_batalkanStatus`) |
| 3 | Pindahkan Pengaturan dan BarangStore ke `lib/state/`, perbaiki import | `lib/state/`, semua `import` dan `test/` diperbarui |
| 4 | Screenshot ketiga aksi dan log server PUT, PATCH, DELETE | Lihat daftar screenshot di bawah |

## Perubahan dari P12 LMS

| Berkas | Perubahan |
|---|---|
| `lib/state/barang_store.dart` | Dipindah; tambah `versi` dan `ubahKontak` (dengan pemulihan jika gagal) |
| `lib/barang.dart` | Field `diubah` (dari server), dipertahankan oleh `copyWith` |
| `lib/barang_service.dart` | `ubahKontak` (PATCH kontak) |
| `lib/halaman_beranda.dart` | `Dismissible`, ketuk banner membuka Detail Pengumuman |
| `lib/halaman_detail.dart` | Batalkan pada SnackBar, Salin ID, Salin ringkasan, baris Diubah |
| `lib/halaman_lapor.dart` | Penjaga perubahan mode ubah, badge draf |
| `lib/halaman_kontak.dart` (baru) | Tab Buku Telepon, Detail Kontak, ubah dan hapus nomor |
| `lib/buku_telepon.dart`, `dialog_hapus.dart`, `salin.dart`, `ringkasan.dart`, `waktu.dart` (baru) | Logika dan pembantu |
| `lib/pengumuman.dart` | Ditambah `HalamanDetailPengumuman` |
| `temuin_api/lib/validasi.dart` (baru) | Aturan validasi POST, PUT, PATCH |
| `temuin_api/lib/penyimpanan.dart` | `ubah` menormalkan nomor dan mencatat `diubah` |
| `temuin_api/bin/server.dart` | PATCH divalidasi dengan `validasiSebagian` |
| `temuin_api/uji_curl.sh` dan `.ps1` | 9 permintaan: POST, PATCH x3, PUT x2, DELETE x2 |

## Daftar screenshot

| Kode | Isi | Cara mengambil |
|---|---|---|
| SS-1 | Menu aksi di detail | Buka laporan, ketuk ⋮: Ubah, Tandai sudah kembali, Salin ringkasan, Hapus |
| SS-2 | Setelah Tandai sudah kembali | Chip "Sudah kembali", baris Diubah, dan SnackBar dengan tombol Batalkan |
| SS-3 | Form Ubah Laporan | Judul "Ubah Laporan", field terisi data lama; lalu detail setelah Simpan Perubahan |
| SS-4 | Dialog "Hapus laporan?" | Menu ⋮ → Hapus |
| SS-5 | Beranda setelah hapus | Jumlah laporan berkurang dan SnackBar "dihapus" |
| SS-6 | Geser untuk hapus | Kartu digeser ke kiri (latar merah, ikon hapus), lalu dialog konfirmasi |
| SS-7 | Batalkan | Status kembali ke belum kembali dan SnackBar "Ditandai belum kembali" |
| SS-8 | Struktur `lib/state/` | Panel Explorer di editor: `barang_store.dart` dan `pengaturan.dart` |
| SS-9 | Log server | Terminal server berisi `PATCH [200]`, `PUT [200]`, `DELETE [204]` (dan `[400]`, `[404]`) |
| SS-10 | Hasil `uji_curl.sh` | Terminal dengan 9 permintaan dan kode HTTP-nya |
| SS-11 | Tab Kontak | Daftar nama dan nomor telepon |
| SS-12 | Detail Kontak dan menu Aksi | Ubah nomor dan Hapus dari buku telepon |
| SS-13 | Dialog Ubah nomor dengan validasi | Ketik `0712345678`: pesan "harus diawali 08" |
| SS-14 | Setelah ubah nomor | Nomor baru dan SnackBar "Nomor ... diubah" dengan Batalkan |
| SS-15 | Dialog "Hapus dari buku telepon?" | Menu Aksi di Detail Kontak |
| SS-16 | Dialog "Buang perubahan?" | Form Ubah: edit nama, lalu tekan Kembali |
| SS-17 | `flutter test` | Seluruh test lulus |

Untuk SS-9 dan SS-10, hentikan server, hapus `data/barang.json`, jalankan lagi, lalu jalankan `bash uji_curl.sh` sekali
agar log tidak berisi permintaan ganda.

## Status pengujian

Test server (`dart test`, 19 test) dan logika murni aplikasi (buku telepon, ringkasan, waktu, `Barang.diubah`)
sudah dijalankan dengan Dart. Kode Flutter dan `flutter test` (37 test) belum dijalankan di lingkungan penyusunan
karena Flutter SDK tidak tersedia. Jalankan `flutter test` sendiri sebelum dikumpulkan.
