import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:temuin/barang.dart';
import 'package:temuin/buku_telepon.dart';
import 'package:temuin/barang_service.dart';
import 'package:temuin/data_dummy.dart';
import 'package:temuin/draf.dart';
import 'package:temuin/main.dart';
import 'package:temuin/state/pengaturan.dart';
import 'package:temuin/pengumuman.dart';
import 'package:temuin/waktu.dart';
import 'package:temuin/ringkasan.dart';

/// Membuat layar uji seukuran HP (1080 x 2340 piksel, kepadatan 3x).
void ukuranHp(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// Penyimpanan draf di memori (pengganti SQLite saat test).
class DrafMemori implements PenyimpananDraf {
  final Map<int, Draf> isi = {};
  int _idTerakhir = 0;

  @override
  Future<List<Draf>> semua() async => isi.values.toList();

  @override
  Future<int> simpan(Draf draf) async {
    final id = draf.id ?? ++_idTerakhir;
    isi[id] = Draf.fromMap({...draf.toMap(), 'id': id});
    return id;
  }

  @override
  Future<void> hapus(int id) async => isi.remove(id);
}

/// Server palsu yang menyimpan data di memori: mendukung GET dan POST /api/barang.
MockClient buatServerPalsu({
  List<Map<String, dynamic>>? diterima,
  bool tolak = false,
  List<Uri>? permintaan,
}) {
  final data = daftarBarangDummy.map((b) => b.toJson()).toList();
  return MockClient((req) async {
    permintaan?.add(req.url);
    if (req.method == 'POST') {
      final isi = jsonDecode(req.body) as Map<String, dynamic>;
      diterima?.add(isi);
      if (tolak) {
        return http.Response(
          jsonEncode({
            'error': 'Data tidak valid',
            'detail': {'nama': 'Nama sudah dipakai laporan lain'},
          }),
          400,
        );
      }
      final baru = {...isi, 'id': 99, 'tanggal': DateTime(2026, 10, 1).toIso8601String()};
      data.insert(0, baru);
      return http.Response(jsonEncode({'data': baru}), 201);
    }
    final cocok = RegExp(r'/api/barang/(\d+)$').firstMatch(req.url.path);
    if (cocok != null) {
      final id = int.parse(cocok.group(1)!);
      final item = data.where((e) => e['id'] == id).firstOrNull;
      if (item == null) return http.Response(jsonEncode({'error': 'tidak ditemukan'}), 404);
      if (req.method == 'DELETE') {
        data.remove(item);
        return http.Response('', 204);
      }
      if (req.method == 'PUT' || req.method == 'PATCH') {
        item.addAll(jsonDecode(req.body) as Map<String, dynamic>);
        item['diubah'] = DateTime.now().toIso8601String(); // seperti server sungguhan
        return http.Response(jsonEncode({'data': item}), 200);
      }
      // versi server lebih baru: deskripsi sudah diperbarui
      return http.Response(
        jsonEncode({
          'data': {...item, 'deskripsi': 'Versi terbaru dari server'},
        }),
        200,
      );
    }
    // filter sederhana seperti server sungguhan
    final q = (req.url.queryParameters['q'] ?? '').toLowerCase();
    final jenis = req.url.queryParameters['jenis'];
    final hasil = data
        .where((e) => (e['nama'] as String).toLowerCase().contains(q))
        .where((e) => jenis == null || e['jenis'] == jenis)
        .toList();
    return http.Response(jsonEncode({'data': hasil, 'total': hasil.length}), 200);
  });
}

class PengumumanTetap implements SumberPengumuman {
  @override
  Stream<List<Pengumuman>> pantau() => Stream.value([
    Pengumuman(
      judul: 'Pos barang temuan pindah',
      isi: 'Kini di lobi Gedung Kuliah Umum',
      dibuat: DateTime(2026, 10, 1),
    ),
  ]);
}

final serverMati = MockClient((request) async => throw Exception('connection refused'));

/// Menangkap teks yang disalin ke clipboard selama test berjalan.
List<String> pantauClipboard(WidgetTester tester) {
  final salinan = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
    call,
  ) async {
    if (call.method == 'Clipboard.setData') {
      salinan.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return salinan;
}

Draf drafContoh(String nama) => Draf(
  nama: nama,
  jenis: 'Hilang',
  kategori: 'Lainnya',
  lokasi: 'Gedung Kuliah Umum',
  deskripsi: '',
  dibuat: DateTime(2026, 10, 2),
);

Widget buatApp(
  http.Client client, {
  PenyimpananDraf? draf,
  SumberPengumuman? pengumuman,
  Pengaturan? pengaturan,
}) => TemuinApp(
  service: BarangService(client: client),
  penyimpananDraf: draf ?? DrafMemori(),
  pengaturan: pengaturan ?? Pengaturan(),
  pengumuman: pengumuman,
);

Future<void> bukaFormLapor(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text('Lapor'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Daftar diambil dari server lalu ditampilkan', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('8 laporan'), findsOneWidget);
  });

  testWidgets('Pesan error muncul jika server mati', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(serverMati));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('Form kosong ditolak validasi tanpa mengirim ke server', (tester) async {
    ukuranHp(tester);
    final diterima = <Map<String, dynamic>>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima)));
    await bukaFormLapor(tester);

    await tester.ensureVisible(find.text('Kirim Laporan'));
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pump();

    expect(find.text('Nama barang wajib diisi'), findsOneWidget);
    expect(find.text('Lokasi wajib diisi'), findsOneWidget);
    expect(diterima, isEmpty);
  });

  testWidgets('Laporan valid dikirim (POST) lalu muncul di daftar', (tester) async {
    ukuranHp(tester);
    final diterima = <Map<String, dynamic>>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima)));
    await bukaFormLapor(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Payung biru');
    await tester.enterText(find.widgetWithText(TextFormField, 'Lokasi *'), 'Gedung Kuliah Umum');
    await tester.ensureVisible(find.text('Kirim Laporan'));
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(diterima.single['nama'], 'Payung biru');
    expect(diterima.single['jenis'], 'Hilang');
    expect(find.text('9 laporan'), findsOneWidget);
    expect(find.text('Payung biru'), findsOneWidget);
  });

  testWidgets('Pesan validasi dari server tampil di bawah field', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu(tolak: true)));
    await bukaFormLapor(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Payung biru');
    await tester.enterText(find.widgetWithText(TextFormField, 'Lokasi *'), 'GKU');
    await tester.ensureVisible(find.text('Kirim Laporan'));
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(find.text('Nama sudah dipakai laporan lain'), findsOneWidget);
    expect(find.text('Lapor Barang'), findsOneWidget); // form tetap terbuka
  });

  testWidgets('Simpan draf menyimpan isian ke penyimpanan lokal', (tester) async {
    ukuranHp(tester);
    final draf = DrafMemori();
    await tester.pumpWidget(buatApp(buatServerPalsu(), draf: draf));
    await bukaFormLapor(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Jaket hitam');
    FocusManager.instance.primaryFocus?.unfocus(); // tutup keyboard
    await tester.pump();
    await tester.ensureVisible(find.text('Simpan sebagai draf'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan sebagai draf'));
    await tester.pumpAndSettle();

    expect(draf.isi.values.single.nama, 'Jaket hitam');
    expect(find.text('Draf disimpan di HP'), findsOneWidget);
  });

  testWidgets('Detail mengambil data terbaru dari server berdasarkan id', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dompet kulit cokelat'));
    await tester.pumpAndSettle();

    expect(find.text('Versi terbaru dari server'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
  });

  testWidgets('Banner pengumuman tampil jika sumber pengumuman tersedia', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu(), pengumuman: PengumumanTetap()));
    await tester.pumpAndSettle();

    expect(find.text('Pos barang temuan pindah'), findsOneWidget);
  });

  testWidgets('Pencarian mengirim parameter q ke server (dengan jeda)', (tester) async {
    ukuranHp(tester);
    final permintaan = <Uri>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(permintaan: permintaan)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'dompet');
    await tester.pump(const Duration(milliseconds: 100));
    expect(permintaan.last.queryParameters['q'], isNull); // belum dikirim, masih jeda

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(permintaan.last.queryParameters['q'], 'dompet');
    expect(find.text('1 laporan'), findsOneWidget);
  });

  testWidgets('Chip "Ditemukan" memfilter berdasarkan jenis', (tester) async {
    ukuranHp(tester);
    final permintaan = <Uri>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(permintaan: permintaan)));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Ditemukan'));
    await tester.pumpAndSettle();

    expect(permintaan.last.queryParameters['jenis'], 'Ditemukan');
    expect(find.text('Dompet kulit cokelat'), findsNothing);
  });

  testWidgets('Nama & nomor HP dari pengaturan ikut terkirim', (tester) async {
    ukuranHp(tester);
    final diterima = <Map<String, dynamic>>[];
    final pengaturan = Pengaturan()
      ..nama = 'Nadia'
      ..noHp = '081234567890';
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima), pengaturan: pengaturan));
    await bukaFormLapor(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Kalkulator');
    await tester.enterText(find.widgetWithText(TextFormField, 'Lokasi *'), 'Ruang ujian');
    await tester.ensureVisible(find.text('Kirim Laporan'));
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(diterima.single['pelapor'], 'Nadia');
    expect(diterima.single['kontak'], '081234567890');
  });

  Future<void> bukaDetailDompet(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dompet kulit cokelat'));
    await tester.pumpAndSettle();
  }

  Future<void> pilihAksi(WidgetTester tester, String aksi) async {
    await tester.tap(find.byTooltip('Aksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(aksi));
    await tester.pumpAndSettle();
  }

  testWidgets('Tandai sudah kembali mengirim PATCH dan memperbarui tampilan', (tester) async {
    ukuranHp(tester);
    final permintaan = <Uri>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(permintaan: permintaan)));
    await bukaDetailDompet(tester);

    await pilihAksi(tester, 'Tandai sudah kembali');

    expect(find.text('Sudah kembali'), findsOneWidget); // chip di detail
    expect(find.text('Ditandai sudah kembali ke pemilik'), findsOneWidget);
  });

  testWidgets('Hapus meminta konfirmasi lalu menghapus dari daftar', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await bukaDetailDompet(tester);

    await pilihAksi(tester, 'Hapus');
    expect(find.text('Hapus laporan?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Laporan'), findsNothing); // kembali ke beranda
    expect(find.text('7 laporan'), findsOneWidget);
    expect(find.text('Dompet kulit cokelat'), findsNothing);
  });

  testWidgets('Ubah membuka form terisi, lalu PUT memperbarui daftar', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await bukaDetailDompet(tester);

    await pilihAksi(tester, 'Ubah');
    expect(find.text('Ubah Laporan'), findsOneWidget);
    expect(find.text('Dompet kulit cokelat'), findsOneWidget); // field nama sudah terisi

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama barang *'),
      'Dompet cokelat tua',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Dompet cokelat tua'), findsOneWidget); // judul detail
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Dompet cokelat tua'), findsOneWidget); // kartu di beranda
  });

  // ================= Tugas P12 =================
  group('Tugas P12: geser untuk hapus dan Batalkan', () {
    testWidgets('Geser kartu ke kiri meminta konfirmasi lalu menghapus laporan', (tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Dompet kulit cokelat'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Hapus laporan?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Dompet kulit cokelat'), findsNothing);
      expect(find.text('7 laporan'), findsOneWidget);
      expect(find.text('Laporan "Dompet kulit cokelat" dihapus'), findsOneWidget);
    });

    testWidgets('Geser lalu menekan Batal: laporan tetap ada', (tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await tester.pumpAndSettle();

      await tester.drag(find.text('Dompet kulit cokelat'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Dompet kulit cokelat'), findsOneWidget);
      expect(find.text('8 laporan'), findsOneWidget);
    });

    testWidgets('Batalkan pada SnackBar mengembalikan status belum kembali', (tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await bukaDetailDompet(tester);

      await pilihAksi(tester, 'Tandai sudah kembali');
      expect(find.text('Sudah kembali'), findsOneWidget);
      expect(find.text('Batalkan'), findsOneWidget);

      await tester.tap(find.text('Batalkan'));
      await tester.pumpAndSettle();

      expect(find.text('Sudah kembali'), findsNothing);
      expect(find.text('Ditandai belum kembali'), findsOneWidget);
    });
  });

  // ================= Inovasi P12 =================
  group('Inovasi: diubah, penjaga perubahan, badge draf', () {
    testWidgets('Detail menampilkan kapan laporan terakhir diubah', (tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await bukaDetailDompet(tester);
      expect(find.text('Diubah'), findsNothing); // belum pernah diubah

      await pilihAksi(tester, 'Tandai sudah kembali');

      expect(find.text('Diubah'), findsOneWidget);
      expect(find.text('baru saja'), findsOneWidget);
    });

    testWidgets('Kembali dari form ubah yang sudah diedit menanyakan buang perubahan', (
      tester,
    ) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await bukaDetailDompet(tester);
      await pilihAksi(tester, 'Ubah');

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama barang *'),
        'Dompet cokelat tua',
      );
      await tester.pump(); // penjaga dibangun ulang setelah isian berubah
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsOneWidget);

      await tester.tap(find.text('Lanjut mengedit'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Laporan'), findsOneWidget); // masih di form

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Buang'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Laporan'), findsNothing);
      expect(find.text('Detail Laporan'), findsOneWidget);
      expect(find.text('Dompet kulit cokelat'), findsOneWidget); // nama lama, tidak tersimpan
    });

    testWidgets('Kembali dari form ubah tanpa perubahan langsung keluar', (tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await bukaDetailDompet(tester);
      await pilihAksi(tester, 'Ubah');

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Buang perubahan?'), findsNothing);
      expect(find.text('Detail Laporan'), findsOneWidget);
    });

    testWidgets('Badge pada ikon draf menunjukkan jumlah draf', (tester) async {
      ukuranHp(tester);
      final draf = DrafMemori();
      await draf.simpan(drafContoh('Kacamata minus'));
      await draf.simpan(drafContoh('Jaket hitam'));
      await tester.pumpWidget(buatApp(buatServerPalsu(), draf: draf));
      await bukaFormLapor(tester);

      expect(find.descendant(of: find.byType(Badge), matching: find.text('2')), findsOneWidget);
    });
  });

  // ================= Fitur dari tugas sebelumnya =================
  group('Salin ID, Salin ringkasan, Detail Pengumuman', () {
    testWidgets('Salin ID menyalin #id ke clipboard dan menampilkan SnackBar', (tester) async {
      ukuranHp(tester);
      final salinan = pantauClipboard(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await bukaDetailDompet(tester);

      await tester.tap(find.text('Salin ID'));
      await tester.pump();

      expect(salinan.single, '#1');
      expect(find.text('ID #1 disalin'), findsOneWidget);
    });

    testWidgets('Salin ringkasan menyalin teks laporan versi terbaru', (tester) async {
      ukuranHp(tester);
      final salinan = pantauClipboard(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await bukaDetailDompet(tester);

      await pilihAksi(tester, 'Salin ringkasan');

      final teks = salinan.single;
      expect(teks, contains('[HILANG] Dompet kulit cokelat'));
      expect(teks, contains('Ciri-ciri: Versi terbaru dari server'));
      expect(teks, contains('ID laporan: #1 (Temuin)'));
      expect(find.text('Ringkasan laporan disalin'), findsOneWidget);
    });

    testWidgets('Mengetuk banner membuka Detail Pengumuman', (tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu(), pengumuman: PengumumanTetap()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pos barang temuan pindah'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Pengumuman'), findsOneWidget);
      expect(find.text('Kini di lobi Gedung Kuliah Umum'), findsOneWidget);
      expect(find.text('1 Oktober 2026, 00.00'), findsOneWidget);
    });

    testWidgets('Detail Pengumuman menampilkan waktu relatif', (tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: HalamanDetailPengumuman(
            pengumuman: Pengumuman(
              judul: 'Jadwal layanan akademik',
              isi: 'Senin sampai Jumat, 08.00 sampai 15.00.',
              dibuat: DateTime(2026, 10, 1, 8),
            ),
            sekarang: DateTime(2026, 10, 4, 8),
          ),
        ),
      );

      expect(find.text('1 Oktober 2026, 08.00'), findsOneWidget);
      expect(find.text('3 hari lalu'), findsOneWidget);
    });
  });

  // ================= Buku Telepon =================
  group('Buku Telepon', () {
    Future<void> bukaTabKontak(WidgetTester tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kontak'));
      await tester.pumpAndSettle();
    }

    testWidgets('menampilkan nama dan nomor telepon dalam bentuk daftar', (tester) async {
      await bukaTabKontak(tester);

      expect(find.text('Buku Telepon'), findsOneWidget);
      expect(find.text('4 kontak'), findsOneWidget);
      expect(find.text('Rafi'), findsOneWidget);
      expect(find.text('0812-0000-1111'), findsOneWidget);
      expect(find.text('Dimas'), findsOneWidget);
      expect(find.text('0813-0000-2222'), findsOneWidget);
      expect(find.text('Salsa'), findsNothing); // pelapor tanpa nomor HP tidak masuk
    });

    testWidgets('mengetuk kontak membuka detail, lalu laporannya membuka Detail Laporan', (
      tester,
    ) async {
      await bukaTabKontak(tester);

      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Kontak'), findsOneWidget);
      expect(find.text('Laporan oleh Rafi'), findsOneWidget);
      expect(find.text('0812-0000-1111'), findsOneWidget);

      await tester.tap(find.text('Dompet kulit cokelat'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Laporan'), findsOneWidget);
      expect(find.text('Versi terbaru dari server'), findsOneWidget);
    });

    testWidgets('Salin nomor menyalin angka ke clipboard', (tester) async {
      final salinan = pantauClipboard(tester);
      await bukaTabKontak(tester);

      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Salin nomor'));
      await tester.pump();

      expect(salinan.single, '081200001111');
      expect(find.text('Nomor disalin'), findsOneWidget);
    });

    testWidgets('pencarian menyaring berdasarkan nama dan nomor, dan menampilkan pesan kosong', (
      tester,
    ) async {
      await bukaTabKontak(tester);

      await tester.enterText(find.byType(TextField), 'dim');
      await tester.pumpAndSettle();
      expect(find.text('Dimas'), findsOneWidget);
      expect(find.text('Rafi'), findsNothing);

      await tester.enterText(find.byType(TextField), '0857');
      await tester.pumpAndSettle();
      expect(find.text('Nadia'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.textContaining('Tidak ada kontak'), findsOneWidget);
    });

    testWidgets('UPDATE: Ubah nomor mengirim PATCH dan daftar ikut berubah', (tester) async {
      await bukaTabKontak(tester);
      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();

      await pilihAksi(tester, 'Ubah nomor');
      expect(find.text('Ubah nomor telepon'), findsOneWidget);
      await tester.enterText(
        find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)),
        '081299998888',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('0812-9999-8888'), findsOneWidget);
      expect(find.text('Nomor Rafi diubah'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('0812-9999-8888'), findsOneWidget); // daftar sudah dimuat ulang
      expect(find.text('0812-0000-1111'), findsNothing);
    });

    testWidgets('UPDATE: nomor yang salah ditolak di dialog dan tidak dikirim', (tester) async {
      await bukaTabKontak(tester);
      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();

      await pilihAksi(tester, 'Ubah nomor');
      await tester.enterText(
        find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)),
        '0712345678',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pump();

      expect(find.text('Nomor HP harus diawali 08'), findsOneWidget);
      expect(find.text('Ubah nomor telepon'), findsOneWidget); // dialog tetap terbuka
    });

    testWidgets('DELETE: Hapus dari buku telepon menghapus nomor, Batalkan mengembalikannya', (
      tester,
    ) async {
      await bukaTabKontak(tester);
      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();

      await pilihAksi(tester, 'Hapus dari buku telepon');
      expect(find.text('Hapus dari buku telepon?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus nomor'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Kontak'), findsNothing); // kembali ke daftar
      expect(find.text('3 kontak'), findsOneWidget);
      expect(find.text('Rafi'), findsNothing);
      expect(find.text('Rafi dihapus dari buku telepon'), findsOneWidget);

      await tester.tap(find.text('Batalkan'));
      await tester.pumpAndSettle();

      expect(find.text('Rafi'), findsOneWidget);
      expect(find.text('4 kontak'), findsOneWidget);
    });
  });

  // ================= Fungsi pembantu =================
  group('fungsi pembantu', () {
    Barang laporan(int id, String pelapor, String kontak) => Barang(
      id: id,
      nama: 'Barang $id',
      jenis: 'Hilang',
      kategori: 'Lainnya',
      lokasi: 'GKU',
      tanggal: DateTime(2026, 10, 1),
      pelapor: pelapor,
      kontak: kontak,
    );

    test('waktuRelatif dan formatTanggalWaktu', () {
      final dibuat = DateTime(2026, 10, 1, 8);
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(seconds: 30))), 'baru saja');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(minutes: 5))), '5 menit lalu');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(hours: 3))), '3 jam lalu');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(days: 1))), 'kemarin');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(days: 4))), '4 hari lalu');
      expect(formatTanggalWaktu(DateTime(2026, 10, 1, 8, 5)), '1 Oktober 2026, 08.05');
    });

    test('ringkasanLaporan memuat kontak, dan menyembunyikannya jika sudah kembali', () {
      final teks = ringkasanLaporan(laporan(7, 'Rina', '081234567890'), tanggal: '30 Sep 2026');
      expect(teks, startsWith('[HILANG] Barang 7'));
      expect(teks, contains('Kontak: Rina, 081234567890'));
      expect(teks, endsWith('ID laporan: #7 (Temuin)'));

      final kembali = laporan(7, 'Rina', '081234567890').copyWith(selesai: true);
      expect(ringkasanLaporan(kembali, tanggal: 'x'), isNot(contains('Kontak:')));
    });

    test('bukuTelepon: hanya bernomor, nomor sama digabung, terurut abjad', () {
      final hasil = bukuTelepon([
        laporan(1, 'Tiara', '0821-0000-4444'),
        laporan(2, 'Salsa', ''),
        laporan(3, 'Dimas', '0813-0000-2222'),
        laporan(4, 'Dimas', '081300002222'),
      ]);
      expect(hasil.map((k) => k.nama), ['Dimas', 'Tiara']);
      expect(hasil.first.laporan.map((b) => b.id), [3, 4]);
      expect(hasil.first.nomor, '081300002222');
    });

    test('validasiNomorHp', () {
      expect(validasiNomorHp(''), 'Nomor HP wajib diisi');
      expect(validasiNomorHp('0712345678'), 'Nomor HP harus diawali 08');
      expect(validasiNomorHp('08123'), 'Nomor HP harus 10-13 digit');
      expect(validasiNomorHp('0812-3456-7890'), isNull);
    });

    test('Barang.fromJson membaca diubah, dan copyWith mempertahankannya', () {
      final json = laporan(1, 'Rafi', '').toJson()..['diubah'] = '2026-10-02T09:30:00.000';
      final barang = Barang.fromJson(json);
      expect(barang.diubah, DateTime(2026, 10, 2, 9, 30));
      expect(barang.copyWith(nama: 'Baru').diubah, DateTime(2026, 10, 2, 9, 30));
      expect(Barang.fromJson(laporan(1, 'Rafi', '').toJson()).diubah, isNull);
    });
  });
}
