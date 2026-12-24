// What the AI wants changed in a learning scenario: everything the editor of
// AIS.chat offers except submitting it as a community template. Checked
// completely before the teacher is asked.
import 'dart:io';

import 'ais_limits.dart';
import 'errors.dart';
import 'work_files.dart';

/// A text field. [field] is its name in answers, [argument] the tool's
/// parameter (ASCII, as the AI's interface demands).
class TextField {
  const TextField(
    this.argument,
    this.field,
    this.label, {
    this.max,
    this.singleLine = false,
  });
  final String argument;
  final String field;
  final String label;
  final int? max;
  final bool singleLine;
}

/// Length limits of `configuration-text-inputs/const.ts` in AIS.chat.
const textFields = [
  TextField('name', 'name', 'Name', max: 50, singleLine: true),
  TextField('beschreibung', 'beschreibung', 'Beschreibung', max: 500),
  TextField('anweisungen', 'anweisungen', 'Anweisungen', max: 50000),
  TextField('schuelerauftrag', 'schülerauftrag', 'Schülerauftrag', max: 5000),
  TextField(
    'didaktischerKommentar',
    'didaktischerKommentar',
    'Didaktischer Kommentar',
    max: 2000,
  ),
  TextField('lizenzangaben', 'lizenzangaben', 'Lizenzangaben', max: 2000),
  TextField('autor', 'autor', 'Autor', singleLine: true),
];

/// Parameter and field name of the filters.
const filterArguments = {
  'schulform': 'schulform',
  'klassenstufe': 'klassenstufe',
  'fach': 'fach',
  'kategorie': 'kategorie',
  'bundeslaender': 'bundesländer',
  'sprache': 'sprache',
};

const switches = {
  'mitSchuleTeilen': ('mitSchuleGeteilt', 'Mit der Schule teilen'),
  'linkZugang': ('linkZugang', 'Zugang über Link („Via Link“)'),
  'websuche': ('websuche', 'Websuche'),
  'sprachausgabe': ('sprachausgabe', 'Sprachausgabe'),
  'nurSprache': ('nurSprache', 'Nur Sprache, kein Text'),
};

/// The names of all fields, as the teacher reads them.
final fieldLabels = {
  for (final f in textFields) f.field: f.label,
  'modell': 'Modell',
  for (final f in filterArguments.values)
    f: '${f[0].toUpperCase()}${f.substring(1)}',
  for (final (field, label) in switches.values) field: label,
  'websucheSeiten': 'Websuche nur auf',
  'stimme': 'Stimme',
  'bild': 'Bild',
};

/// The new values by field name: texts, `modell` and `stimme` as String,
/// switches as bool, filters and `websucheSeiten` as `List<String>`.
class Changes {
  Changes(this.values, this.picture);
  final Map<String, Object> values;
  final File? picture;

  bool get isEmpty => values.isEmpty && picture == null;
}

/// Reads the arguments of a write tool. [known] are its other parameters,
/// [folder] asks moocp for the work folder.
Future<Changes> parseChanges(
  Map<String, dynamic> arguments, {
  required Set<String> known,
  required Future<String> Function() folder,
}) async {
  final unknown = arguments.keys.where(
    (key) =>
        !known.contains(key) &&
        !textFields.any((f) => f.argument == key) &&
        !filterArguments.containsKey(key) &&
        !switches.containsKey(key) &&
        !const {
          'anweisungenDatei',
          'modell',
          'stimme',
          'websucheSeiten',
          'bild',
        }.contains(key),
  );
  if (unknown.isNotEmpty) {
    throw AisException('Unbekannte Angabe: ${unknown.join(', ')}.');
  }

  T? get<T>(String key, String kind) {
    final value = arguments[key];
    if (value == null) return null;
    if (value is! T) throw AisException('„$key“ muss $kind sein.');
    return value;
  }

  String? text(String key) => get<String>(key, 'ein Text');
  List<String>? list(String key) {
    final value = get<List>(key, 'eine Liste');
    if (value == null) return null;
    if (value.any((e) => e is! String)) {
      throw AisException('„$key“ muss eine Liste von Texten sein.');
    }
    return [...value.cast<String>().map((e) => e.trim())];
  }

  final values = <String, Object>{};
  final file = text('anweisungenDatei');
  if (file != null && text('anweisungen') != null) {
    throw const AisException(
      'Bitte nur „anweisungen“ oder „anweisungenDatei“ angeben.',
    );
  }
  for (final f in textFields) {
    var value = f.field == 'anweisungen' && file != null
        ? await readText(
            await workFile(await folder(), file, extensions: {'md', 'txt'}),
          )
        : text(f.argument);
    if (value == null) continue;
    // As the browser and AIS.chat store it.
    value = value.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (f.singleLine) value = value.trim();
    if (f.field == 'didaktischerKommentar' || f.field == 'lizenzangaben') {
      value = value.trimRight();
    }
    if (f.singleLine && value.contains('\n')) {
      throw AisException('${f.label}: bitte nur eine Zeile.');
    }
    if (f.field == 'name' && value.isEmpty) {
      throw const AisException('Der Name darf nicht leer sein.');
    }
    if (f.max case final max? when value.length > max) {
      throw AisException(
        '${f.label}: höchstens $max Zeichen, es sind ${value.length}.',
      );
    }
    values[f.field] = value;
  }
  for (final key in ['modell', 'stimme']) {
    if (text(key)?.trim() case final value?) values[key] = value;
  }
  for (final MapEntry(key: argument, value: field) in filterArguments.entries) {
    if (list(argument) case final value?) values[field] = value;
  }
  for (final MapEntry(key: argument, value: (field, _)) in switches.entries) {
    if (get<bool>(argument, 'true oder false') case final value?) {
      values[field] = value;
    }
  }
  if (list('websucheSeiten') case final sites?) {
    values['websucheSeiten'] = [...sites.map(_domain).toSet()];
  }

  File? picture;
  if (text('bild') case final name?) {
    picture = await workFile(
      await folder(),
      name,
      extensions: {...avatarImageTypes, 'jpg'},
    );
  }
  return Changes(values, picture);
}

/// The domain of a website, as AIS.chat's web search stores it.
String _domain(String site) {
  var host =
      Uri.tryParse(site.contains('://') ? site : 'https://$site')?.host
          .toLowerCase() ??
      '';
  if (host.startsWith('www.')) host = host.substring(4);
  if (!RegExp(r'^([a-z0-9-]+\.)+[a-z]{2,}$').hasMatch(host)) {
    throw AisException('„$site“ ist keine Webseite.');
  }
  return host;
}
