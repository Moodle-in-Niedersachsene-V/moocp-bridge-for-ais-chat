import 'dart:convert';
import 'dart:io';

import 'errors.dart';

/// Auth.js in AIS.chat: fixed lifetime without sliding renewal.
const sessionLifetime = Duration(hours: 8);

/// A signed-in AIS.chat session. Lives in memory only and is never logged.
class Session {
  Session({required this.cookies, required this.until});

  /// The cookies of the AIS.chat host, as CDP describes them (name, value,
  /// domain, path, secure, httpOnly …), ready for `Network.setCookies`.
  final List<Map<String, dynamic>> cookies;
  final DateTime until;
}

/// What AIS.chat says about a session's cookies.
enum SessionCheck { valid, expired, notCleared }

/// Asks `GET /api/auth/session` with [cookies]. Throws if AIS.chat cannot be
/// reached or answers with a server error: that says nothing about the session.
Future<SessionCheck> checkSession(
  Uri base,
  List<Map<String, dynamic>> cookies,
) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.getUrl(base.resolve('/api/auth/session'));
    request.followRedirects = false;
    request.headers.set(
      HttpHeaders.cookieHeader,
      [for (final c in cookies) '${c['name']}=${c['value']}'].join('; '),
    );
    final response = await request.close().timeout(const Duration(seconds: 30));
    final body = await utf8.decoder.bind(response).join();
    // A redirect to /login: AIS.chat ended the session.
    if (response.isRedirect) return SessionCheck.expired;
    if (response.statusCode != HttpStatus.ok) {
      throw AisException(
        'AIS.chat antwortet mit HTTP ${response.statusCode}. Bitte später '
        'noch einmal versuchen.',
      );
    }
    // The answer holds personal data and a token: only look, never keep.
    final Object? json = jsonDecode(body);
    final user = json is Map ? json['user'] : null;
    if (json is! Map || user is! Map || user['id'] == null) {
      return SessionCheck.expired;
    }
    // The same rule AIS.chat applies before it lets a teacher in.
    final state = user['federalState'];
    final required =
        state is Map && state['mandatoryCertificationTeacher'] == true;
    return required && json['hasCompletedTraining'] == false
        ? SessionCheck.notCleared
        : SessionCheck.valid;
  } on IOException {
    throw const AisException('AIS.chat ist nicht erreichbar.');
  } on FormatException {
    throw const AisException(
      'AIS.chat hat sich geändert, Plugin-Update nötig (Sitzungsprüfung).',
    );
  } finally {
    client.close(force: true);
  }
}
