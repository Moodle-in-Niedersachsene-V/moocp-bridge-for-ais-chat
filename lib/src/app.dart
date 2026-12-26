import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'errors.dart';

const _unreadable = 'moocp hat unverständlich geantwortet.';

/// The moocp app's address for plugins (`/v1/…`), authorised with the plugin's
/// key and, where needed, the token of the running call.
class App {
  App({required this.address, required this.key});

  /// The address named in `initialize`; null if moocp named none.
  final Uri? Function() address;
  final String key;

  /// Shows a hint dialog with the single button "OK". Returns false if it was
  /// not confirmed (closed, expired, or [cancelled] completed).
  Future<bool> hint({
    required String? call,
    required String title,
    required String text,
    Future<void>? cancelled,
  }) async {
    if (call == null || call.isEmpty) {
      throw const AisException('Der Aufruf trägt kein Token von moocp.');
    }
    final answer = await _post(
      '/v1/dialog/hinweis',
      {'titel': title, 'text': text},
      call: call,
      cancelled: cancelled,
    );
    return answer != null && answer['abgebrochen'] != true;
  }

  /// Lets the teacher choose one of [entries]. Returns its index, or null if
  /// the dialog was closed (or [cancelled] completed).
  Future<int?> choose({
    required String? call,
    required String title,
    required String text,
    required List<String> entries,
    Future<void>? cancelled,
  }) async {
    if (call == null || call.isEmpty) {
      throw const AisException('Der Aufruf trägt kein Token von moocp.');
    }
    final answer = await _post(
      '/v1/dialog/auswahl',
      {'titel': title, 'text': text, 'eintraege': entries, 'mehrfach': false},
      call: call,
      cancelled: cancelled,
    );
    if (answer == null || answer['abgebrochen'] == true) return null;
    final chosen = answer['gewaehlt'];
    return chosen is List && chosen.length == 1 && chosen.single is int
        ? chosen.single as int
        : null;
  }

  /// Asks the teacher to approve a write. [from] is the level from which moocp
  /// asks: `mittel`, or `keine` for every level. Returns false if refused,
  /// closed, or [cancelled] completed.
  Future<bool> approve({
    required String? call,
    required String title,
    required String summary,
    required String from,
    Future<void>? cancelled,
  }) async {
    if (call == null || call.isEmpty) {
      throw const AisException('Der Aufruf trägt kein Token von moocp.');
    }
    final answer = await _post(
      '/v1/freigabe',
      {'titel': title, 'zusammenfassung': summary, 'ab': from},
      call: call,
      cancelled: cancelled,
    );
    return answer?['ausgang'] == 'freigegeben';
  }

  /// One line of moocp's protocol. After a cancelled call its token no longer
  /// counts, so the line goes without. A failure is only noted on stderr.
  Future<void> log(String text, {String? call}) async {
    for (final token in [?call, null]) {
      try {
        await _post('/v1/protokoll', {
          'text': text,
        }, call: token).timeout(const Duration(seconds: 3));
        return;
      } on Object catch (error) {
        stderr.writeln('ais: protocol line failed: ${error.runtimeType}');
      }
    }
  }

  /// The plugin's settings, which moocp keeps across restarts and updates.
  Future<Map<String, dynamic>> settings() async {
    final values = (await _post('/v1/einstellungen/lesen', {}))?['werte'];
    return values is Map ? values.cast<String, dynamic>() : {};
  }

  /// Changes the settings in [values] and keeps the others: moocp only takes
  /// all of them at once.
  Future<void> saveSettings(Map<String, Object?> values) {
    final done = _saving.then(
      (_) async => _post('/v1/einstellungen/setzen', {
        'werte': {...await settings(), ...values},
      }),
    );
    _saving = done.then((_) {}, onError: (Object _) {});
    return done;
  }

  Future<void> _saving = Future.value();

  /// A secret in moocp's secret store (the system's keyring), or null if there
  /// is none.
  Future<String?> secret(String name) async {
    final value = (await _post('/v1/geheimnis/lesen', {
      'name': name,
    }, missingIsEmpty: true))?['wert'];
    return value is String ? value : null;
  }

  Future<void> saveSecret(String name, String value) =>
      _post('/v1/geheimnis/setzen', {'name': name, 'wert': value});

  Future<void> deleteSecret(String name) =>
      _post('/v1/geheimnis/loeschen', {'name': name}, missingIsEmpty: true);

  /// The plugin's folder in moocp's work folder, which the AI can write to.
  Future<String> workFolder({required String? call}) async {
    if (call == null || call.isEmpty) {
      throw const AisException('Der Aufruf trägt kein Token von moocp.');
    }
    final answer = await _post('/v1/arbeitsordner', {}, call: call);
    final path = answer?['pfad'];
    if (path is! String) {
      throw const AisException('moocp nennt keinen Arbeitsordner.');
    }
    return path;
  }

  /// Reports the plugin's state to the teacher (never to the AI). [kind] is
  /// `in_ordnung`, `hinweis` or `problem`. A failure is only noted on stderr:
  /// the state is not worth failing a call.
  Future<void> state(String kind, String text, {DateTime? until}) async {
    try {
      await _post('/v1/zustand', {
        'zustand': kind,
        'text': text,
        'bis': ?until?.toUtc().toIso8601String(),
      }).timeout(const Duration(seconds: 3));
    } on Object catch (error) {
      stderr.writeln('ais: state report failed: $error');
    }
  }

  /// Returns null if [cancelled] completed first.
  Future<Map<String, dynamic>?> _post(
    String path,
    Map<String, Object?> data, {
    String? call,
    Future<void>? cancelled,
    bool missingIsEmpty = false,
  }) async {
    final target = address();
    if (target == null) {
      throw const AisException('moocp hat keine Adresse für Plugins genannt.');
    }
    final client = HttpClient();
    try {
      Future<Map<String, dynamic>> send() async {
        final request = await client.postUrl(target.resolve(path));
        request.headers
          ..set(HttpHeaders.authorizationHeader, 'Bearer $key')
          ..contentType = ContentType.json;
        if (call != null) request.headers.set('Moocp-Aufruf', call);
        request.add(utf8.encode(jsonEncode(data)));
        final response = await request.close();
        final text = await utf8.decoder.bind(response).join();
        if (missingIsEmpty && response.statusCode == HttpStatus.notFound) {
          return {};
        }
        if (response.statusCode != HttpStatus.ok) {
          throw AisException(
            'moocp hat die Anfrage abgelehnt (HTTP ${response.statusCode}).',
          );
        }
        final Object? json;
        try {
          json = jsonDecode(text);
        } on FormatException {
          throw const AisException(_unreadable);
        }
        if (json is! Map) throw const AisException(_unreadable);
        return json.cast<String, dynamic>();
      }

      return await Future.any([
        send(),
        if (cancelled != null) cancelled.then((_) => null),
      ]);
    } on IOException {
      throw const AisException('moocp ist nicht erreichbar.');
    } finally {
      client.close(force: true);
    }
  }
}
