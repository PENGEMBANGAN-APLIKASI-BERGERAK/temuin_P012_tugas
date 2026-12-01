#!/usr/bin/env bash
# Uji endpoint POST, PATCH, PUT, dan DELETE /api/barang (Tugas P12 no. 4).
# Jalankan server di terminal lain:  dart run bin/server.dart
# Lalu:  bash uji_curl.sh
# Log server akan menampilkan: POST [201], PATCH [200], PATCH [400], PUT [200], PUT [400],
# DELETE [204], dan DELETE [404].

BASE="${1:-http://127.0.0.1:8080}"
URL="$BASE/api/barang"
JSON='content-type: application/json'

langkah() { echo; echo "=== $1"; }

langkah "0. POST laporan uji (dibuat dulu supaya data awal tidak rusak) -> 201"
HASIL=$(curl -s -w '\n-> HTTP %{http_code}' -X POST "$URL" -H "$JSON" \
  -d '{"nama":"Payung uji P12","jenis":"Hilang","kategori":"Lainnya","lokasi":"Aula","kontak":"0812-3456-7890"}')
echo "$HASIL"
ID=$(echo "$HASIL" | sed -n 's/.*"id":\([0-9]*\).*/\1/p' | head -1)
echo "(id laporan uji: $ID)"

langkah "1. PATCH selesai=true -> 200"
curl -s -w '\n-> HTTP %{http_code}\n' -X PATCH "$URL/$ID" -H "$JSON" -d '{"selesai": true}'

langkah "2. PATCH selesai bukan boolean -> 400"
curl -s -w '\n-> HTTP %{http_code}\n' -X PATCH "$URL/$ID" -H "$JSON" -d '{"selesai": "ya"}'

langkah "3. PATCH kontak tidak diawali 08 -> 400"
curl -s -w '\n-> HTTP %{http_code}\n' -X PATCH "$URL/$ID" -H "$JSON" -d '{"kontak": "0712345678"}'

langkah "4. PATCH kontak valid (nomor diubah, diubah terisi) -> 200"
curl -s -w '\n-> HTTP %{http_code}\n' -X PATCH "$URL/$ID" -H "$JSON" -d '{"kontak": "0857-1111-2222"}'

langkah "5. PUT ganti seluruh isi -> 200"
curl -s -w '\n-> HTTP %{http_code}\n' -X PUT "$URL/$ID" -H "$JSON" \
  -d '{"nama":"Payung lipat navy","jenis":"Ditemukan","kategori":"Lainnya","lokasi":"Perpustakaan lt 2","deskripsi":"Ditemukan di rak buku"}'

langkah "6. PUT data tidak valid (nama 1 huruf) -> 400"
curl -s -w '\n-> HTTP %{http_code}\n' -X PUT "$URL/$ID" -H "$JSON" \
  -d '{"nama":"a","jenis":"Hilang","kategori":"Lainnya","lokasi":"Aula"}'

langkah "7. DELETE -> 204 No Content"
curl -s -i -X DELETE "$URL/$ID" | head -1

langkah "8. DELETE lagi (sudah tidak ada) -> 404"
curl -s -w '\n-> HTTP %{http_code}\n' -X DELETE "$URL/$ID"
echo
