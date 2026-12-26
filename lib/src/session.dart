import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'errors.dart';

/// Auth.js in AIS.chat: a session lives this long after the last request to
/// `/api/auth/session`, which answers with a new cookie every time.
const sessionLifetime = Duration(hours: 8);

/// A signed-in AIS.chat session. Never logged; kept beyond a restart only as
/// kept_session.dart says.
class Session {
  Session({required this.cookies, required this.until});

  /// The cookies of the AIS.chat host, as CDP describes them (name, value,
  /// domain, path, secure, httpOnly …), ready for `Network.setCookies`.
  List<Map<String, dynamic>> cookies;

  /// When the session ends unless it is prolonged.
  DateTime until;

  /// Takes what the `Set-Cookie` headers of [host] change: new values and
  /// expiries, new chunks of a split token and deletions.
  void _take(List<String> headers, String host) {
    final now = DateTime.now();
    final next = [...cookies];
    for (final header in headers) {
      final Cookie cookie;
      try {
        cookie = Cookie.fromSetCookieValue(header);
      } on Exception {
        continue;
      }
      final age = cookie.maxAge;
      final expires = age == null
          ? cookie.expires
          : now.add(Duration(seconds: age));
      final at = next.indexWhere((c) => c['name'] == cookie.name);
      if (expires != null && !expires.isAfter(now)) {
        if (at >= 0) next.removeAt(at);
        continue;
      }
      final taken = <String, dynamic>{
        if (at >= 0)
          ...next[at]
        else ...{
          'name': cookie.name,
          'domain': host,
          'path': cookie.path ?? '/',
          'secure': cookie.secure,
          'httpOnly': cookie.httpOnly,
          'sameSite': ?cookie.sameSite?.name,
        },
        'value': cookie.value,
        // As CDP writes it: seconds, -1 for a session cookie.
        'expires': expires == null ? -1 : expires.millisecondsSinceEpoch / 1000,
      };
      at >= 0 ? next[at] = taken : next.add(taken);
      if (expires != null && cookie.name.contains('session-token')) {
        until = expires;
      }
    }
    cookies = next;
  }
}

/// What AIS.chat says about a session's cookies.
enum SessionCheck { valid, expired, notCleared }

/// Asks `GET /api/auth/session` with [session] and takes the prolonged cookie
/// of a session AIS.chat accepts. Throws if AIS.chat cannot be reached or
/// answers with a server error: that says nothing about the session.
Future<SessionCheck> checkSession(
  Uri base,
  Session session, {
  required Duration timeout,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.getUrl(base.resolve('/api/auth/session'));
    request.followRedirects = false;
    request.headers.set(
      HttpHeaders.cookieHeader,
      [for (final c in session.cookies) '${c['name']}=${c['value']}']
          .join('; '),
    );
    final response = await request.close().timeout(timeout);
    final body = await utf8.decoder.bind(response).join().timeout(timeout);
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
    session._take(
      response.headers[HttpHeaders.setCookieHeader] ?? const [],
      base.host,
    );
    // The same rule AIS.chat applies before it lets a teacher in.
    final state = user['federalState'];
    final required =
        state is Map && state['mandatoryCertificationTeacher'] == true;
    return required && json['hasCompletedTraining'] == false
        ? SessionCheck.notCleared
        : SessionCheck.valid;
  } on IOException {
    throw const AisException('AIS.chat ist nicht erreichbar.');
  } on TimeoutException {
    throw const AisException('AIS.chat ist nicht erreichbar.');
  } on FormatException {
    throw const AisException(
      'AIS.chat hat sich geändert, Plugin-Update nötig (Sitzungsprüfung).',
    );
  } finally {
    client.close(force: true);
  }
}
