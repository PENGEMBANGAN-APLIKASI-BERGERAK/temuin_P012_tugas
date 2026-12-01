import 'dart:convert';

import 'package:http/http.dart' as http;

import 'barang.dart';

/// Alamat server. Bisa diganti saat run:
/// flutter run --dart-define=API_URL=http://192.168.1.10:8080
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://127.0.0.1:8080');

class ApiException implements Exception {
  ApiException(this.pesan, {this.detail = const {}, this.statusCode});
  final String pesan;

  /// Kesalahan per field dari server, misalnya {'nama': 'minimal 3 karakter'}.
  final Map<String, dynamic> detail;

  /// Kode status HTTP (null jika gagal terhubung).
  final int? statusCode;

  @override
  String toString() => pesan;
}

class BarangService {
  BarangService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _json = {'content-type': 'application/json'};

  /// Menjalankan satu permintaan HTTP dan menyeragamkan penanganan error.
  /// Mengembalikan body JSON (atau null untuk 204 No Content).
  Future<Map<String, dynamic>?> _minta(
    Future<http.Response> Function() permintaan, {
    required int kodeSukses,
  }) async {
    final http.Response res;
    try {
      res = await permintaan().timeout(const Duration(seconds: 10));
    } catch (e) {
      throw ApiException('Tidak bisa terhubung ke server ($apiUrl). Pastikan server menyala.');
    }

    final body = res.body.isEmpty ? null : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != kodeSukses) {
      throw ApiException(
        body?['error'] as String? ?? 'Server membalas kode ${res.statusCode}',
        detail: body?['detail'] as Map<String, dynamic>? ?? {},
        statusCode: res.statusCode,
      );
    }
    return body;
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$apiUrl$path').replace(queryParameters: query);

  /// GET /api/barang?q=...&jenis=...&status=aktif
  Future<List<Barang>> ambilSemua({String q = '', String? jenis, bool hanyaAktif = false}) async {
    final query = {
      if (q.isNotEmpty) 'q': q,
      'jenis': ?jenis, // tanda ? = hanya ditambahkan jika jenis tidak null
      if (hanyaAktif) 'status': 'aktif',
    };
    final body = await _minta(() => _client.get(_uri('/api/barang', query)), kodeSukses: 200);
    return (body!['data'] as List).map((e) => Barang.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /api/barang/{id}
  Future<Barang> ambilSatu(int id) async {
    final body = await _minta(() => _client.get(_uri('/api/barang/$id')), kodeSukses: 200);
    return Barang.fromJson(body!['data'] as Map<String, dynamic>);
  }

  /// POST /api/barang
  Future<Barang> kirim(Barang barang) async {
    final body = await _minta(
      () => _client.post(_uri('/api/barang'), headers: _json, body: jsonEncode(barang.toJson())),
      kodeSukses: 201,
    );
    return Barang.fromJson(body!['data'] as Map<String, dynamic>);
  }

  /// PUT /api/barang/{id} - mengganti seluruh isi laporan
  Future<Barang> ubah(Barang barang) async {
    final body = await _minta(
      () => _client.put(
        _uri('/api/barang/${barang.id}'),
        headers: _json,
        body: jsonEncode(barang.toJson()),
      ),
      kodeSukses: 200,
    );
    return Barang.fromJson(body!['data'] as Map<String, dynamic>);
  }

  /// PATCH /api/barang/{id} - hanya mengubah status selesai
  Future<Barang> ubahStatusSelesai(int id, bool selesai) async {
    final body = await _minta(
      () => _client.patch(
        _uri('/api/barang/$id'),
        headers: _json,
        body: jsonEncode({'selesai': selesai}),
      ),
      kodeSukses: 200,
    );
    return Barang.fromJson(body!['data'] as Map<String, dynamic>);
  }

  /// PATCH /api/barang/{id} - hanya mengubah nomor HP (kontak). Kosong = menghapus nomor.
  Future<Barang> ubahKontak(int id, String kontak) async {
    final body = await _minta(
      () => _client.patch(
        _uri('/api/barang/$id'),
        headers: _json,
        body: jsonEncode({'kontak': kontak}),
      ),
      kodeSukses: 200,
    );
    return Barang.fromJson(body!['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/barang/{id}
  Future<void> hapus(int id) async {
    await _minta(() => _client.delete(_uri('/api/barang/$id')), kodeSukses: 204);
  }
}
