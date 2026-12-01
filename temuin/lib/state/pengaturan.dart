import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan pengguna yang disimpan di HP dengan shared_preferences.
/// ChangeNotifier memberi tahu widget yang "mendengarkan" setiap kali nilainya berubah.
class Pengaturan extends ChangeNotifier {
  static const _kunciNama = 'nama';
  static const _kunciNoHp = 'no_hp';
  static const _kunciTema = 'tema';
  static const _kunciSembunyikanSelesai = 'sembunyikan_selesai';

  SharedPreferences? _prefs;

  String nama = '';
  String noHp = '';
  ThemeMode tema = ThemeMode.system;
  bool sembunyikanSelesai = false;

  /// Dipanggil sekali saat aplikasi dimulai.
  Future<void> muat() async {
    _prefs = await SharedPreferences.getInstance();
    nama = _prefs!.getString(_kunciNama) ?? '';
    noHp = _prefs!.getString(_kunciNoHp) ?? '';
    tema = ThemeMode.values.byName(_prefs!.getString(_kunciTema) ?? 'system');
    sembunyikanSelesai = _prefs!.getBool(_kunciSembunyikanSelesai) ?? false;
    notifyListeners();
  }

  Future<void> ubahProfil({required String nama, required String noHp}) async {
    this.nama = nama;
    this.noHp = noHp;
    notifyListeners();
    await _prefs?.setString(_kunciNama, nama);
    await _prefs?.setString(_kunciNoHp, noHp);
  }

  Future<void> ubahTema(ThemeMode mode) async {
    tema = mode;
    notifyListeners();
    await _prefs?.setString(_kunciTema, mode.name);
  }

  Future<void> ubahSembunyikanSelesai(bool nilai) async {
    sembunyikanSelesai = nilai;
    notifyListeners();
    await _prefs?.setBool(_kunciSembunyikanSelesai, nilai);
  }
}
