import 'package:flutter/material.dart';

import 'barang.dart';

/// Dialog konfirmasi hapus laporan. Dipakai di menu detail dan di geser-untuk-hapus pada beranda.
/// Mengembalikan true hanya jika pengguna menekan Hapus.
Future<bool> konfirmasiHapus(BuildContext context, Barang barang) async {
  final yakin = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.delete_outline),
      title: const Text('Hapus laporan?'),
      content: Text('"${barang.nama}" akan dihapus dari server dan tidak bisa dikembalikan.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
      ],
    ),
  );
  return yakin ?? false; // null jika dialog ditutup dengan mengetuk di luar
}
