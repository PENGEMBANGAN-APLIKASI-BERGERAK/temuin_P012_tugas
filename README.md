# 🔍 Temuin - Aplikasi Barang Hilang & Ditemukan (P12)

Tugas **Pengembangan Aplikasi Bergerak (PAB) - Pertemuan 12: Update, Delete & State Management dengan Provider**. Aplikasi dilengkapi fitur **ubah (PUT/PATCH)** dan **hapus (DELETE)** data, dengan state dikelola oleh `BarangStore` (ChangeNotifier) dan `provider`. Rincian perubahan dan daftar screenshot ada di [`CATATAN_P12.md`](CATATAN_P12.md).

## 📌 Fitur Update dan Hapus

| Fitur | Cara | Server |
|---|---|---|
| Ubah laporan | Detail → menu ⋮ → **Ubah** (satu form untuk dua mode: lapor baru dan ubah) | `PUT /api/barang/{id}` |
| Tandai sudah/belum kembali | Detail → menu ⋮ → **Tandai sudah kembali**, dengan tombol **Batalkan** di SnackBar | `PATCH /api/barang/{id}` |
| Hapus laporan | Menu ⋮ → **Hapus** dengan dialog konfirmasi, atau **geser kartu ke kiri** di beranda (tetap meminta konfirmasi) | `DELETE /api/barang/{id}` → 204 |
| State management | `BarangStore` + `MultiProvider`; beranda berubah otomatis setelah ubah atau hapus | - |

## 📞 Buku Telepon (tab Kontak) dengan Update dan Hapus

Daftar nama dan nomor telepon pelapor, dan setiap baris membuka detail kontak. Pada detail kontak:

- **Ubah nomor**: nomor diperbarui pada semua laporan milik kontak itu (satu `PATCH` per laporan), dengan validasi nomor HP dan tombol **Batalkan**.
- **Hapus dari buku telepon**: nomor dihapus dari semua laporan kontak itu, laporannya tidak ikut dihapus, dengan konfirmasi dan tombol **Batalkan**.

## 💡 Inovasi

1. **Ubah dan hapus kontak secara massal dengan pemulihan otomatis.** Jika satu `PATCH` gagal di tengah jalan, laporan yang sudah terubah dikembalikan ke nomor lamanya, sehingga satu kontak tidak berakhir dengan nomor yang berbeda-beda.
2. **Penjaga perubahan pada form ubah.** Menekan Kembali setelah mengedit memunculkan dialog "Buang perubahan?".
3. **Catatan "Diubah" dari server.** Server mencatat waktu perubahan terakhir, dan detail menampilkannya sebagai "baru saja", "3 jam lalu", dan seterusnya.
4. **Validasi dan normalisasi di server untuk PUT dan PATCH.** Aturan nomor HP dan deskripsi dari P9 juga berlaku pada perubahan, dan nomor disimpan sebagai angka saja.

## ✅ Fitur dari Tugas Sebelumnya (tetap ada)

Validasi server (deskripsi maksimal 200 karakter, kontak diawali 08), draf SQLite dengan badge jumlah, tombol Salin ID, Salin ringkasan laporan, detail dari server berdasarkan id, pengumuman Firestore dengan Detail Pengumuman, dan tab Buku Telepon.

## 🗂️ Struktur Folder

```text
temuin_P12_tugas/
├── screenshots/                  # Tangkapan layar untuk laporan
├── temuin/                       # Aplikasi Flutter
│   ├── lib/
│   │   ├── state/                # Tugas P12 no. 3
│   │   │   ├── barang_store.dart       # Satu sumber data laporan (ChangeNotifier)
│   │   │   └── pengaturan.dart         # Pengaturan pengguna (shared_preferences)
│   │   ├── barang.dart                 # Model + copyWith + diubah
│   │   ├── barang_service.dart         # HTTP client: _minta, ubah, ubahStatusSelesai, ubahKontak, hapus
│   │   ├── buku_telepon.dart           # Menyusun kontak dari laporan + validasi nomor
│   │   ├── dialog_hapus.dart           # Dialog konfirmasi hapus (dipakai detail dan beranda)
│   │   ├── halaman_beranda.dart        # Daftar + geser untuk hapus
│   │   ├── halaman_detail.dart         # Detail + menu aksi + Batalkan
│   │   ├── halaman_kontak.dart         # Tab Buku Telepon + Detail Kontak (ubah, hapus)
│   │   ├── halaman_lapor.dart          # Satu form dua mode + penjaga perubahan
│   │   └── main.dart                   # MultiProvider
│   └── test/                     # 37 test
├── temuin_api/                   # Server REST API (Dart Shelf)
│   ├── lib/validasi.dart         # Aturan validasi POST, PUT, PATCH
│   ├── lib/penyimpanan.dart      # tambah, ubah, hapus
│   ├── test/                     # 19 test
│   └── uji_curl.sh / .ps1        # Uji PATCH, PUT, DELETE dengan curl
├── CATATAN_P12.md
└── README.md
```

## 🚀 Menjalankan

```bash
# Server (terminal 1)
cd temuin_api
dart pub get
dart test
dart run bin/server.dart          # tambahkan --lambat untuk melihat indikator memuat
bash uji_curl.sh                  # Windows: .\uji_curl.ps1  (di terminal lain)

# Aplikasi (terminal 2)
cd temuin
flutter pub get
flutter test                      # 37 test
adb reverse tcp:8080 tcp:8080
flutter run
```

Untuk mengembalikan data awal server, hentikan server, hapus `temuin_api/data/barang.json`, lalu jalankan lagi.

Firebase (pengumuman) tetap opsional: tanpa `flutterfire configure`, aplikasi berjalan tanpa banner pengumuman.

## ✅ Status Pengujian

- **Server (`temuin_api`)**: `dart analyze` bebas masalah (`No issues found!`) dan `dart test` lulus **19/19** test.
- **Aplikasi (`temuin`)**: `flutter analyze` bebas masalah (`No issues found!`) dan `flutter test` lulus **37/37** test.

## 📸 Tangkapan Layar (`SS-1` – `SS-16`)

| Kode | Keterangan | Tangkapan Layar |
|---|---|---|
| **SS-1** | Menu aksi di detail | ![SS-1](screenshots/SS-01_menu_aksi_detail.png) |
| **SS-2** | Setelah Tandai sudah kembali, SnackBar dengan Batalkan | ![SS-2](screenshots/SS-02_tandai_kembali_snackbar.png) |
| **SS-3** | Form Ubah Laporan dan hasilnya | ![SS-3](screenshots/SS-03_form_ubah_dan_hasilnya.png) |
| **SS-4** | Dialog Hapus laporan? | ![SS-4](screenshots/SS-04_dialog_hapus_laporan.png) |
| **SS-5** | Beranda setelah hapus | ![SS-5](screenshots/SS-05_beranda_setelah_hapus.png) |
| **SS-6** | Geser untuk hapus dan konfirmasi | ![SS-6](screenshots/SS-06_geser_dan_konfirmasi.png) |
| **SS-7** | Setelah Batalkan | ![SS-7](screenshots/SS-07_setelah_batalkan.png) |
| **SS-8** | Struktur `lib/state/` | ![SS-8](screenshots/SS-08_struktur_lib_state.png) |
| **SS-9** | Log server `PATCH`, `PUT`, `DELETE` | ![SS-9](screenshots/SS-09_log_server.png) |
| **SS-10** | Hasil `uji_curl.sh` | ![SS-10](screenshots/SS-10_hasil_uji_curl.png) |
| **SS-11** | Tab Kontak | ![SS-11](screenshots/SS-11_tab_kontak.png) |
| **SS-12** | Detail Kontak dan menu Aksi | ![SS-12](screenshots/SS-12_detail_kontak_menu_aksi.png) |
| **SS-13** | Dialog ubah nomor dengan validasi | ![SS-13](screenshots/SS-13_dialog_ubah_nomor_validasi.png) |
| **SS-14** | Setelah ubah nomor | ![SS-14](screenshots/SS-14_setelah_ubah_nomor.png) |
| **SS-15** | Dialog hapus dari buku telepon | ![SS-15](screenshots/SS-15_dialog_hapus_buku_telepon.png) |
| **SS-16** | Dialog Buang perubahan? | ![SS-16](screenshots/SS-16_dialog_buang_perubahan.png) |
