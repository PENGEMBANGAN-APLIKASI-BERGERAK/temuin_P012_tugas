import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';
import 'package:temuin_api/penyimpanan.dart';
import 'package:temuin_api/validasi.dart';

final db = Penyimpanan();

/// Membuat respons JSON dengan kode status tertentu.
Response json(Object? isi, {int status = 200}) => Response(
  status,
  body: jsonEncode(isi),
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Router buatRouter() {
  final app = Router();

  app.get('/', (Request req) => json({'pesan': 'Temuin API berjalan', 'versi': 'P12'}));

  // GET /api/barang?q=dompet&jenis=Hilang&kategori=Elektronik&status=aktif
  app.get('/api/barang', (Request req) {
    final p = req.url.queryParameters;
    final q = (p['q'] ?? '').trim().toLowerCase();
    final daftar = db.semua().where((b) {
      if (q.isNotEmpty) {
        final teks = '${b['nama']} ${b['lokasi']} ${b['deskripsi']}'.toLowerCase();
        if (!teks.contains(q)) return false;
      }
      if (p['jenis'] != null && b['jenis'] != p['jenis']) return false;
      if (p['kategori'] != null && b['kategori'] != p['kategori']) return false;
      if (p['status'] == 'aktif' && b['selesai'] == true) return false;
      if (p['status'] == 'selesai' && b['selesai'] != true) return false;
      return true;
    }).toList();
    return json({'data': daftar, 'total': daftar.length});
  });

  // GET /api/barang/<id> -> satu laporan
  app.get('/api/barang/<id|[0-9]+>', (Request req, String id) {
    final item = db.cari(int.parse(id));
    if (item == null) {
      return json({'error': 'Barang dengan id $id tidak ditemukan'}, status: 404);
    }
    return json({'data': item});
  });

  // POST /api/barang -> tambah laporan baru
  app.post('/api/barang', (Request req) async {
    final Map<String, dynamic> isi;
    try {
      isi = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return json({'error': 'Body harus berupa JSON object'}, status: 400);
    }

    final salah = validasiBarang(isi);
    if (salah.isNotEmpty) {
      return json({'error': 'Data tidak valid', 'detail': salah}, status: 400);
    }
    final item = await db.tambah(isi);
    return json({'data': item}, status: 201);
  });

  // PUT /api/barang/<id> -> ganti seluruh isi laporan (dengan validasi yang sama seperti POST)
  app.put('/api/barang/<id|[0-9]+>', (Request req, String id) async {
    final isi = await bacaJson(req);
    if (isi == null) return json({'error': 'Body harus berupa JSON object'}, status: 400);
    final salah = validasiBarang(isi);
    if (salah.isNotEmpty) return json({'error': 'Data tidak valid', 'detail': salah}, status: 400);

    final item = await db.ubah(int.parse(id), isi);
    if (item == null) return json({'error': 'Barang dengan id $id tidak ditemukan'}, status: 404);
    return json({'data': item});
  });

  // PATCH /api/barang/<id> -> ubah sebagian field, misalnya {"selesai": true}
  app.patch('/api/barang/<id|[0-9]+>', (Request req, String id) async {
    final isi = await bacaJson(req);
    if (isi == null) return json({'error': 'Body harus berupa JSON object'}, status: 400);
    // hanya field yang dikirim yang diperiksa, dengan aturan yang sama seperti POST dan PUT
    final salah = validasiSebagian(isi);
    if (salah.isNotEmpty) return json({'error': 'Data tidak valid', 'detail': salah}, status: 400);

    final item = await db.ubah(int.parse(id), isi);
    if (item == null) return json({'error': 'Barang dengan id $id tidak ditemukan'}, status: 404);
    return json({'data': item});
  });

  // DELETE /api/barang/<id> -> hapus laporan
  app.delete('/api/barang/<id|[0-9]+>', (Request req, String id) async {
    final berhasil = await db.hapus(int.parse(id));
    if (!berhasil) return json({'error': 'Barang dengan id $id tidak ditemukan'}, status: 404);
    return Response(204); // 204 No Content: berhasil, tanpa isi
  });

  return app;
}

/// Membaca body JSON object. Mengembalikan null jika body bukan JSON object.
Future<Map<String, dynamic>?> bacaJson(Request req) async {
  try {
    return jsonDecode(await req.readAsString()) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

/// Middleware: izinkan akses dari browser (Flutter web) dan tunda respons jika --lambat.
Middleware tambahanHeader({required bool lambat}) {
  return (Handler inner) {
    return (Request req) async {
      if (req.method == 'OPTIONS') return Response.ok('', headers: _cors);
      if (lambat) await Future.delayed(const Duration(milliseconds: 1500));
      final res = await inner(req);
      return res.change(headers: _cors);
    };
  };
}

const _cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'access-control-allow-headers': 'content-type, authorization',
};

Future<void> main(List<String> args) async {
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final lambat = args.contains('--lambat');
  await db.muat();

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(tambahanHeader(lambat: lambat))
      .addHandler(buatRouter().call);

  final server = await io.serve(handler, InternetAddress.anyIPv4, port);
  print('Temuin API siap di port ${server.port}${lambat ? ' (mode lambat)' : ''}');
  print('  Laptop/emulator/HP via adb reverse : http://127.0.0.1:${server.port}');
  for (final ni in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
    for (final addr in ni.addresses) {
      print(
        '  HP lewat Wi-Fi yang sama (${ni.name.padRight(5)})  : http://${addr.address}:${server.port}',
      );
    }
  }
}
