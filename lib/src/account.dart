// The one place that knows whether the teacher is signed in. Every tool gets
// its session from here, so the question "sign in now?" and the sign-in itself
// exist once, whatever triggered them.
import 'dart:async';

import 'app.dart';
import 'config.dart';
import 'errors.dart';
import 'session.dart';
import 'sign_in.dart';

class Account {
  Account(this.config);

  final Config config;
  Session? _session;
  Completer<void>? _signingIn;
  final _shutdown = Completer<void>();

  /// A session AIS.chat accepts. Without one (none yet, expired, or ended by
  /// AIS.chat) the teacher is asked first; the browser window opens only after
  /// the teacher confirmed, never on the AI's say-so alone.
  ///
  /// [call] is moocp's token of the running call; [cancelled] completes when
  /// moocp gives the call up.
  Future<Session> session(
    App app, {
    required String? call,
    Future<void>? cancelled,
  }) async {
    final current = _session;
    if (current != null) {
      final check = await checkSession(config.base, current.cookies);
      if (check == SessionCheck.valid) return current;
      _session = null;
      await report(app);
    }
    if (_signingIn != null) {
      throw const AisException('Es läuft schon eine Anmeldung.');
    }
    final running = _signingIn = Completer<void>();
    try {
      final abort = Future.any([_shutdown.future, ?cancelled]);
      final confirmed = await app.hint(
        call: call,
        title: 'Bei AIS.chat anmelden',
        text:
            'Nach „OK“ öffnet sich ein Browserfenster mit der Anmeldeseite '
            'von AIS.chat. Dort melden Sie sich selbst an; die KI sieht Ihre '
            'Zugangsdaten nie. Das Fenster schließt danach von selbst. Wenn '
            'Sie sich jetzt nicht anmelden wollen, schließen Sie das Fenster.',
        cancelled: abort,
      );
      if (!confirmed || _shutdown.isCompleted) {
        throw const AisException('Nicht angemeldet: Anmeldung abgebrochen.');
      }
      final cookies = await signInWithBrowser(config, cancelled: abort);
      switch (await checkSession(config.base, cookies)) {
        case SessionCheck.valid:
          break;
        case SessionCheck.expired:
          throw const AisException(
            'AIS.chat hat die Sitzung nach der Anmeldung nicht angenommen.',
          );
        case SessionCheck.notCleared:
          throw const AisException(
            'Ihr Zugang ist bei VIDIS noch nicht für AIS.chat freigeschaltet '
            '(in Ihrem Bundesland ist dafür eine Schulung vorgeschrieben). '
            'Nach der Freischaltung bitte erneut anmelden.',
          );
      }
      final session = _session = Session(
        cookies: cookies,
        until: DateTime.now().add(sessionLifetime),
      );
      await report(app);
      return session;
    } finally {
      _signingIn = null;
      running.complete();
    }
  }

  /// Forgets the session.
  Future<void> signOut(App app) async {
    _session = null;
    await report(app);
  }

  /// Tells the teacher in moocp whether they are signed in.
  Future<void> report(App app) {
    final session = _session;
    return session == null
        ? app.state('hinweis', 'Nicht bei AIS.chat angemeldet.')
        : app.state(
            'in_ordnung',
            'Angemeldet bei AIS.chat bis ${clockTime(session.until)}.',
            until: session.until,
          );
  }

  /// Ends a running sign-in and waits until its browser is gone.
  Future<void> shutdown() async {
    if (!_shutdown.isCompleted) _shutdown.complete();
    await _signingIn?.future;
  }
}

/// "15:30" in local time.
String clockTime(DateTime time) {
  final local = time.toLocal();
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}
