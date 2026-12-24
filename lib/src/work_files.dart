// Files the AI hands to the plugin: only from the plugin's folder in moocp's
// work folder, and checked before anything is asked or uploaded.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'errors.dart';

/// AIS.chat takes at most 20 MB per file.
const maxFileSize = 20 * 1000 * 1000;

/// The file [name] (relative to [folder], or absolute inside it) with one of
/// [extensions]. Links that lead out of the folder are refused.
Future<File> workFile(
  String folder,
  String name, {
  required Set<String> extensions,
}) async {
  final file = File(p.normalize(p.join(folder, name)));
  final outside = AisException(
    '„$name“ liegt nicht im Ordner $folder. Bitte die Datei zuerst dorthin '
    'legen.',
  );
  if (!p.isWithin(folder, file.path)) throw outside;
  if (!await file.exists()) {
    throw AisException('Die Datei „$name“ gibt es nicht (Ordner $folder).');
  }
  if (!p.isWithin(
    await Directory(folder).resolveSymbolicLinks(),
    await file.resolveSymbolicLinks(),
  )) {
    throw outside;
  }
  final extension = p.extension(file.path).toLowerCase().replaceFirst('.', '');
  if (!extensions.contains(extension)) {
    throw AisException(
      '„$name“ hat einen unpassenden Typ. Erlaubt: ${extensions.join(', ')}.',
    );
  }
  if (await file.length() > maxFileSize) {
    throw AisException('„$name“ ist größer als 20 MB.');
  }
  return file;
}

/// The text of a UTF-8 file, without byte order mark.
Future<String> readText(File file) async {
  try {
    final text = utf8.decode(await file.readAsBytes());
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  } on FormatException {
    throw AisException('„${p.basename(file.path)}“ ist keine UTF-8-Datei.');
  }
}
