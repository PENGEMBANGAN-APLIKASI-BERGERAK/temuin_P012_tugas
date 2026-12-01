# Uji endpoint POST, PATCH, PUT, dan DELETE /api/barang di Windows PowerShell (Tugas P12 no. 4).
# Jalankan server di terminal lain:  dart run bin/server.dart
# Lalu:  .\uji_curl.ps1
param([string]$Server = "http://127.0.0.1:8080")
$url = "$Server/api/barang"

function Minta([string]$judul, [string]$metode, [string]$alamat, $isi = $null) {
    Write-Host "`n=== $judul"
    $argumen = @("-s", "-w", "`n-> HTTP %{http_code}`n", "-X", $metode, $alamat)
    if ($null -ne $isi) {
        $berkas = New-TemporaryFile
        Set-Content -Path $berkas -Value ($isi | ConvertTo-Json -Compress) -Encoding utf8
        $argumen += @("-H", "content-type: application/json", "--data-binary", "@$berkas")
    }
    $hasil = & curl.exe @argumen
    if ($null -ne $isi) { Remove-Item $berkas }
    $hasil | Write-Host
    return ($hasil -join "`n")
}

$dasar = @{ nama = "Payung uji P12"; jenis = "Hilang"; kategori = "Lainnya"; lokasi = "Aula"; kontak = "0812-3456-7890" }
$respons = Minta "0. POST laporan uji -> 201" "POST" $url $dasar
$id = [regex]::Match($respons, '"id":(\d+)').Groups[1].Value
Write-Host "(id laporan uji: $id)"

$u = "$url/$id"
Minta "1. PATCH selesai=true -> 200" "PATCH" $u @{ selesai = $true } | Out-Null
Minta "2. PATCH selesai bukan boolean -> 400" "PATCH" $u @{ selesai = "ya" } | Out-Null
Minta "3. PATCH kontak tidak diawali 08 -> 400" "PATCH" $u @{ kontak = "0712345678" } | Out-Null
Minta "4. PATCH kontak valid -> 200" "PATCH" $u @{ kontak = "0857-1111-2222" } | Out-Null
Minta "5. PUT ganti seluruh isi -> 200" "PUT" $u @{ nama = "Payung lipat navy"; jenis = "Ditemukan"; kategori = "Lainnya"; lokasi = "Perpustakaan lt 2"; deskripsi = "Ditemukan di rak buku" } | Out-Null
Minta "6. PUT data tidak valid -> 400" "PUT" $u @{ nama = "a"; jenis = "Hilang"; kategori = "Lainnya"; lokasi = "Aula" } | Out-Null
Minta "7. DELETE -> 204" "DELETE" $u | Out-Null
Minta "8. DELETE lagi -> 404" "DELETE" $u | Out-Null
