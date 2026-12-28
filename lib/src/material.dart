// The material of a learning scenario: files from the work folder and links.
// AIS.chat saves each one at once and without its autosave indicator, so every
// single change is confirmed by reading the page again.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'ais_limits.dart';
import 'errors.dart';
import 'learning_scenarios.dart';
import 'page.dart';
import 'testids.dart';
import 'work_files.dart';
import 'writing.dart';

/// What is to be attached or removed.
class MaterialChange {
  MaterialChange(
    this.files,
    this.fileNames,
    this.links, {
    required this.remove,
  });

  /// The local files to attach.
  final List<File> files;

  /// Their names, or the names of the files to remove.
  final List<String> fileNames;
  final List<String> links;
  final bool remove;
}

/// Reads and checks the arguments `dateien` and `links`; [folder] asks moocp
/// for the work folder.
Future<MaterialChange> parseMaterial(
  Map<String, dynamic> arguments, {
  required bool remove,
  required Future<String> Function() folder,
}) async {
  final unknown = arguments.keys.where(
    (key) => !const {
      'szenario',
      'dateien',
      'links',
      'zusammenfassung',
    }.contains(key),
  );
  if (unknown.isNotEmpty) {
    throw AisException('Unbekannte Angabe: ${unknown.join(', ')}.');
  }
  List<String> list(String key) {
    final value = arguments[key] ?? const [];
    if (value is! List || value.any((e) => e is! String)) {
      throw AisException('„$key“ muss eine Liste von Texten sein.');
    }
    return {for (final e in value.cast<String>()) e.trim()}.toList();
  }

  final names = list('dateien');
  final links = list('links');
  if (names.isEmpty && links.isEmpty) {
    throw const AisException('Welches Material („dateien“, „links“)?');
  }
  if (remove) return MaterialChange(const [], names, links, remove: true);

  for (final link in links) {
    final uri = Uri.tryParse(link);
    if (uri == null ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        !uri.host.contains('.') ||
        link.contains(RegExp(r'\s')) ||
        link.length > maxLinkLength) {
      throw AisException(
        '„$link“ ist kein vollständiger Link (https://…, höchstens '
        '$maxLinkLength Zeichen).',
      );
    }
  }
  final files = <File>[];
  if (names.isNotEmpty) {
    final path = await folder();
    for (final name in names) {
      files.add(
        await workFile(path, name, extensions: {...documentExtensions}),
      );
    }
  }
  final fileNames = [for (final file in files) p.basename(file.path)];
  if (fileNames.toSet().length < fileNames.length) {
    throw const AisException('Zwei Dateien haben denselben Namen.');
  }
  return MaterialChange(files, fileNames, links, remove: false);
}

/// The material the open editor shows.
({List<String> files, List<String> links}) materialOf(EditorState editor) => (
  files: (editor.fields['dateien']! as List).cast<String>(),
  links: (editor.fields['links']! as List).cast<String>(),
);

/// Checks [change] against what the editor shows.
void checkMaterial(MaterialChange change, EditorState editor) {
  final (:files, :links) = materialOf(editor);
  if (change.remove) {
    final missing = [
      ...change.fileNames.where((f) => !files.contains(f)),
      ...change.links.where((l) => !links.contains(l)),
    ];
    if (missing.isNotEmpty) {
      throw AisException(
        'Nicht angehängt: ${missing.join(', ')}. Vorhanden: '
        '${[...files, ...links].join(', ')}.',
      );
    }
    return;
  }
  final present = [
    ...change.fileNames.where(files.contains),
    ...change.links.where(links.contains),
  ];
  if (present.isNotEmpty) {
    throw AisException(
      'Schon angehängt: ${present.join(', ')}. Zum Ersetzen zuerst mit '
      'ais_material_entfernen entfernen.',
    );
  }
  if (files.length + change.files.length > maxMaterialFiles) {
    throw AisException(
      'AIS.chat nimmt höchstens $maxMaterialFiles Dateien je Lernszenario; '
      '${files.length} sind schon angehängt.',
    );
  }
  if (links.length + change.links.length > maxLinks) {
    throw AisException(
      'AIS.chat nimmt höchstens $maxLinks Links je Lernszenario; '
      '${links.length} sind schon angehängt.',
    );
  }
}

/// The lines of the approval about the material.
Future<List<String>> materialFacts(
  MaterialChange change,
  EditorState editor,
) async {
  final (:files, :links) = materialOf(editor);
  String all(Iterable<String> items) =>
      items.isEmpty ? 'keines' : shortened(items.join(', '), 450);
  final names = [...change.fileNames, ...change.links];
  return [
    'Material bisher: ${all([...files, ...links])}',
    '${change.remove ? 'Wird entfernt' : 'Kommt hinzu'}: ${all(names)}',
    if (change.remove && change.fileNames.isNotEmpty)
      'Entfernte Dateien sind in AIS.chat gelöscht.',
  ];
}

/// Attaches or removes one file or link after the other, on a fresh editor
/// each time, and notes in [record] what AIS.chat then shows.
Future<void> writeMaterial(
  AisPage page,
  String id,
  MaterialChange change,
  WriteRecord record,
  String step,
) async {
  Future<void> one(
    String what,
    bool Function(EditorState editor) done,
    Future<void> Function() act,
  ) async {
    await openEditor(page, id, step);
    await _countRequests(page);
    record.started = true;
    await act();
    await _confirm(page, id, what, done, step);
    record.done.add('$what ${change.remove ? 'entfernt' : 'hinzugefügt'}');
  }

  for (final (i, name) in change.fileNames.indexed) {
    await one(
      'Datei $name',
      (editor) => materialOf(editor).files.contains(name) != change.remove,
      () => change.remove
          ? _removeFile(page, name, step)
          : _upload(page, change.files[i].path, name, step),
    );
  }
  for (final link in change.links) {
    await one(
      'Link $link',
      (editor) => materialOf(editor).links.contains(link) != change.remove,
      () => change.remove
          ? _removeLink(page, link, step)
          : _addLink(page, link, step),
    );
  }
}

/// Counts the requests of the page, to leave it only once they are answered.
Future<void> _countRequests(AisPage page) => page.read('''
(() => {
  window.__aisOpen = 0;
  const send = window.fetch;
  window.fetch = (...request) => {
    window.__aisOpen++;
    return send(...request).finally(() => window.__aisOpen--);
  };
})()''');

/// Embedding a large file takes much longer than an element.
Duration _patience(AisPage page) => page.stepTimeout * 6;

/// Waits for [done] on the page and for the requests behind it. [seen] holds
/// while AIS.chat works on the entry; if it disappears, AIS.chat refused it.
Future<void> _settle(
  AisPage page,
  String done, {
  String? seen,
  required String refused,
}) async {
  final state =
      '''
(window.__aisOpen === 0 && ($done)) ? 'done'
  : ${seen == null ? 'null' : "($seen) ? (window.__aisSeen = true, null) : window.__aisSeen ? 'refused' : null"}''';
  if (!await page.appears(state, _patience(page)) ||
      await page.read(state) == 'refused') {
    throw AisException(refused);
  }
  // A request that follows another one starts a moment later.
  await Future<void>.delayed(const Duration(seconds: 1));
  await page.appears('window.__aisOpen === 0', _patience(page));
}

/// Reads the editor until it shows the change, as AIS.chat takes a moment.
Future<void> _confirm(
  AisPage page,
  String id,
  String what,
  bool Function(EditorState editor) done,
  String step,
) async {
  final deadline = DateTime.now().add(page.stepTimeout);
  while (true) {
    await openEditor(page, id, step);
    if (done(await readEditor(page, step))) return;
    if (DateTime.now().isAfter(deadline)) {
      throw AisException('AIS.chat hat „$what“ nicht gespeichert.');
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
}

/// The row of the file [name]: around its title, up to the delete button.
String _fileButton(String name) =>
    '''
((title) => {
  let row = title;
  while (row && !row.querySelector('[aria-label="${Label.deleteFile.text}"]')) {
    row = row.parentElement;
    if (row && row.querySelectorAll('span[title]').length > 1) return null;
  }
  return row?.querySelector('[aria-label="${Label.deleteFile.text}"]') ?? null;
})([...document.querySelectorAll('span[title]')]
  .find((span) => span.getAttribute('title') === ${jsonEncode(name)}))''';

Future<void> _upload(
  AisPage page,
  String path,
  String name,
  String step,
) async {
  await page.setFiles(
    'document.querySelector(\'input[type=file][multiple]\')',
    [p.absolute(path)],
    step: step,
    missing: 'input[type=file]',
  );
  await _settle(
    page,
    '!!(${_fileButton(name)})',
    seen:
        "[...document.querySelectorAll('span[title]')]"
        ".some((span) => span.getAttribute('title') === ${jsonEncode(name)})",
    refused: 'AIS.chat hat die Datei „$name“ nicht angenommen.',
  );
}

Future<void> _removeFile(AisPage page, String name, String step) async {
  final confirm = element(TestId.duplicateConfirm);
  await page.clickOnce(
    _fileButton(name),
    step: step,
    missing: TestId.deleteButton.id,
  );
  await page.clickOnce(
    confirm,
    step: step,
    missing: TestId.duplicateConfirm.id,
  );
  await _settle(
    page,
    '!(${_fileButton(name)})',
    refused: 'AIS.chat hat die Datei „$name“ nicht entfernt.',
  );
}

/// The chip of the link [link].
String _chip(String link) =>
    '[...($linkBox?.querySelectorAll(\'a[href]\') ?? [])]'
    '.find((a) => a.getAttribute(\'href\') === ${jsonEncode(link)})';

Future<void> _addLink(AisPage page, String link, String step) async {
  await page.type(
    'byLabel(${jsonEncode(Label.linkInput.text)})',
    link,
    step: step,
    missing: Label.linkInput.text,
  );
  await page.pressEnter();
  // The delete button stays disabled while the website is loaded.
  await _settle(
    page,
    "((a) => !!a && !a.parentElement.querySelector('button')?.disabled)"
    '(${_chip(link)})',
    seen: '!!(${_chip(link)})',
    refused:
        'AIS.chat hat den Link $link nicht übernommen (Webseite nicht '
        'ladbar?).',
  );
}

Future<void> _removeLink(AisPage page, String link, String step) async {
  await page.clickOnce(
    "${_chip(link)}?.parentElement.querySelector('button')",
    step: step,
    missing: Label.linkInput.text,
  );
  await _settle(
    page,
    '!(${_chip(link)})',
    refused: 'AIS.chat hat den Link $link nicht entfernt.',
  );
}
