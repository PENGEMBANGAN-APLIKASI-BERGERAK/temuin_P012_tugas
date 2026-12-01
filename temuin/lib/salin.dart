import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Menyalin [teks] ke clipboard, lalu memberi tahu pengguna lewat SnackBar.
Future<void> salinKeClipboard(BuildContext context, String teks, String pesan) async {
  await Clipboard.setData(ClipboardData(text: teks));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
}
