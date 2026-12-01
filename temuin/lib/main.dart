import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'barang_service.dart';
import 'state/barang_store.dart';
import 'draf.dart';
import 'firebase_options.dart';
import 'halaman_utama.dart';
import 'state/pengaturan.dart';
import 'pengumuman.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final pengaturan = Pengaturan();
  await pengaturan.muat();

  SumberPengumuman? pengumuman;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    pengumuman = PengumumanFirestore();
  } catch (e) {
    debugPrint('Firebase tidak aktif: $e');
  }

  runApp(
    TemuinApp(
      service: BarangService(),
      penyimpananDraf: DrafSqlite(),
      pengaturan: pengaturan,
      pengumuman: pengumuman,
    ),
  );
}

class TemuinApp extends StatelessWidget {
  const TemuinApp({
    super.key,
    required this.service,
    required this.penyimpananDraf,
    required this.pengaturan,
    this.pengumuman,
  });

  final BarangService service;
  final PenyimpananDraf penyimpananDraf;
  final Pengaturan pengaturan;
  final SumberPengumuman? pengumuman; // null = Firebase belum dikonfigurasi

  @override
  Widget build(BuildContext context) {
    // Semua objek bersama "ditaruh" di atas MaterialApp sehingga bisa diambil dari halaman mana pun:
    //   context.read<T>()  -> ambil sekali (di dalam fungsi/aksi)
    //   context.watch<T>() -> ambil dan bangun ulang widget setiap kali T berubah
    return MultiProvider(
      providers: [
        Provider.value(value: service),
        Provider.value(value: penyimpananDraf),
        Provider<SumberPengumuman?>.value(value: pengumuman),
        ChangeNotifierProvider.value(value: pengaturan),
        ChangeNotifierProvider(
          create: (_) => BarangStore(service: service, pengaturan: pengaturan)..muat(),
        ),
      ],
      child: Consumer<Pengaturan>(
        builder: (context, pengaturan, _) => MaterialApp(
          title: 'Temuin',
          debugShowCheckedModeBanner: false,
          theme: buatTema(Brightness.light),
          darkTheme: buatTema(Brightness.dark),
          themeMode: pengaturan.tema,
          home: const HalamanUtama(),
        ),
      ),
    );
  }
}
