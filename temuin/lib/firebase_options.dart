// File ini akan DITIMPA oleh perintah `flutterfire configure`.
// Selama belum dikonfigurasi, aplikasi tetap berjalan tanpa fitur pengumuman.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError('Firebase belum dikonfigurasi. Jalankan: flutterfire configure');
  }
}
