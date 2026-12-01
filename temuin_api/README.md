# Temuin API

REST API sederhana untuk hands-on Pengembangan Aplikasi Bergerak (studi kasus Temuin).

```bash
dart pub get
dart run bin/server.dart            # port 8080
dart run bin/server.dart --lambat   # setiap respons ditunda 1,5 detik (uji loading)
```

HP Android lewat kabel USB: jalankan `adb reverse tcp:8080 tcp:8080`, lalu aplikasi memakai `http://127.0.0.1:8080`.

Data disimpan di `data/barang.json` (dibuat otomatis dari `data/seed.json`). Hapus file itu untuk mengembalikan data awal.

| Metode | Endpoint | Keterangan |
|---|---|---|
| GET | `/api/barang` | Daftar laporan. Filter opsional: `q`, `jenis`, `kategori`, `status=aktif|selesai` |
| GET | `/api/barang/{id}` | Satu laporan |
| PUT | `/api/barang/{id}` | Ubah seluruh laporan (validasi sama dengan POST) |
| PATCH | `/api/barang/{id}` | Ubah sebagian, misalnya `{"selesai": true}` |
| DELETE | `/api/barang/{id}` | Hapus laporan (204) |
| POST | `/api/barang` | Tambah laporan (body JSON: nama, jenis, kategori, lokasi, deskripsi, pelapor, kontak) |
