import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'errors.dart';

/// The moocp app's address for plugins (`/v1/…`), authorised with the plugin's
/// key and, where needed, the token of the running call. Later tickets add
/// approvals, log lines and the work folder here.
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
        if (response.statusCode != HttpStatus.ok) {
          throw AisException(
            'moocp hat die Anfrage abgelehnt (HTTP ${response.statusCode}).',
          );
        }
        return (jsonDecode(text) as Map).cast<String, dynamic>();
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
