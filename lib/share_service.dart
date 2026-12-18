import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// Partage un fichier avec les applications installées (WhatsApp, e-mail, Bluetooth...).
/// Si le partage n'est pas disponible (ordinateur, navigateur), le fichier est enregistré.
Future<void> shareBytes(
  BuildContext context,
  Uint8List bytes,
  String fileName,
  String mime, {
  String? text,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await Share.shareXFiles(
      [XFile.fromData(bytes, name: fileName, mimeType: mime)],
      fileNameOverrides: [fileName],
      text: text,
    );
    return;
  } catch (_) {
    // on essaie d'enregistrer le fichier à la place
  }
  try {
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;
    final ext = dot > 0 ? fileName.substring(dot + 1) : '';
    final path = await FileSaver.instance.saveFile(
      name: base,
      bytes: bytes,
      ext: ext,
      mimeType: MimeType.other,
    );
    messenger.showSnackBar(SnackBar(
        content: Text('Partage indisponible ici : fichier enregistré ($path).')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Partage impossible : $e')));
  }
}

/// Nom de fichier sans caractères gênants.
String safeFileName(String s) =>
    s.replaceAll(RegExp(r'[^A-Za-z0-9_\-]+'), '_').replaceAll(RegExp(r'_+'), '_');
