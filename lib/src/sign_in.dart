// The sign-in in the visible browser: the teacher clicks and types, the plugin
// only watches where the top frame goes and takes the AIS.chat cookies at the
// end. The pattern follows moocp (lib/moodle/sso_anmeldung.dart), AGPLv3.
import 'dart:async';

import 'browser/browser.dart';
import 'config.dart';
import 'errors.dart';
import 'portal.dart';

/// How the navigation [url] ends the sign-in: null while it is still running,
/// `true` once the browser is back in AIS.chat. Throws if it failed.
bool? _outcome(Uri url, Uri base) {
  if (url.origin != base.origin) return null;
  final path = url.path;
  final errors = [
    for (final name in ['profile_error', 'auth_error', 'error'])
      for (final value in url.queryParametersAll[name] ?? const <String>[])
        '$name=$value',
  ];
  if (path == '/login/error' || (path == '/login' && errors.isNotEmpty)) {
    final reason = errors.isEmpty ? '' : ' (${errors.join(', ')})';
    throw AisException('Die Anmeldung bei AIS.chat ist gescheitert$reason.');
  }
  if (path.startsWith('/login') || path.startsWith('/api/auth/')) return null;
  return true;
}

/// Opens the browser at the sign-in page, or with [portal] straight there, and returns the cookies of the
/// AIS.chat host. Browser and profile are gone afterwards in every case:
/// success, failure, closed window, timeout and [cancelled].
Future<List<Map<String, dynamic>>> signInWithBrowser(
  Config config, {
  Portal? portal,
  required Future<void> cancelled,
}) async {
  final browser = await Browser.launch(headless: config.headless);
  final done = Completer<void>();
  void fail(Object error) {
    if (!done.isCompleted) done.completeError(error);
  }

  Timer? timer;
  StreamSubscription<Uri>? navigations;
  // Errors may arrive before the await below listens.
  done.future.ignore();
  try {
    navigations = browser.navigations.listen((url) {
      try {
        if (_outcome(url, config.base) == true && !done.isCompleted) {
          done.complete();
        }
      } on AisException catch (error) {
        fail(error);
      }
    });
    unawaited(
      browser.closed.then(
        (_) => fail(
          const AisException(
            'Anmeldung abgebrochen: Das Anmeldefenster wurde geschlossen.',
          ),
        ),
      ),
    );
    unawaited(
      cancelled.then((_) => fail(const AisException('Anmeldung abgebrochen.'))),
    );
    timer = Timer(
      config.loginTimeout,
      () => fail(
        const AisException(
          'Anmeldung abgebrochen: Es wurde nicht rechtzeitig angemeldet '
          '(höchstens 4 Minuten).',
        ),
      ),
    );
    final login = config.base.resolve('/login');
    unawaited(
      browser
          .navigate(
            portal == null
                ? login
                : login.replace(queryParameters: {'vidis_idp_hint': portal.id}),
          )
          .catchError(fail),
    );
    await done.future;
    final cookies = await browser.cookies(
      config.base.resolve('/api/auth/session'),
    );
    if (cookies.isEmpty) {
      throw const AisException(
        'Nach der Anmeldung gibt es kein Cookie von AIS.chat.',
      );
    }
    return cookies;
  } finally {
    timer?.cancel();
    await navigations?.cancel();
    await browser.close();
  }
}
