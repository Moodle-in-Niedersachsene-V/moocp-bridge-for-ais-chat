// The one place that knows whether the teacher is signed in. Every tool gets
// its session from here, so the question "sign in now?" and the sign-in itself
// exist once, whatever triggered them.
import 'dart:async';

import 'app.dart';
import 'config.dart';
import 'errors.dart';
import 'portal.dart';
import 'session.dart';
import 'sign_in.dart';

const _refused = 'Nicht angemeldet: Anmeldung abgebrochen.';

class Account {
  Account(this.config);

  final Config config;
  Session? _session;
  Timer? _keepAlive;
  _SignIn? _signingIn;
  final _shutdown = Completer<void>();

  /// A session AIS.chat accepts. Without one (none yet, expired, or ended by
  /// AIS.chat) the teacher is asked first; the browser window opens only after
  /// the teacher confirmed, never on the AI's say-so alone. A call that comes
  /// during a sign-in waits for it and shares its outcome.
  ///
  /// [call] is moocp's token of the running call; [cancelled] completes when
  /// moocp gives the call up.
  Future<Session> session(
    App app, {
    required String? call,
    Future<void>? cancelled,
  }) async {
    while (true) {
      final current = _session;
      if (current != null) {
        if (await _stillValid(app, current)) return current;
        continue;
      }
      final running = _signingIn;
      if (running == null) return _signIn(app, call, cancelled);
      try {
        return await Future.any([
          running.outcome.future,
          if (cancelled != null)
            cancelled.then(
              (_) => throw const AisException('Anmeldung abgebrochen.'),
            ),
        ]);
      } on Object {
        // Given up by its caller, not failed: this call starts its own.
        if (!running.givenUp || _shutdown.isCompleted) rethrow;
      }
    }
  }

  /// Signs in for [call] and hands the outcome to the calls that wait.
  Future<Session> _signIn(
    App app,
    String? call,
    Future<void>? cancelled,
  ) async {
    final running = _signingIn = _SignIn();
    unawaited(cancelled?.then((_) => running.givenUp = true));
    // Nobody may be waiting for it.
    running.outcome.future.ignore();
    try {
      final session = await _askAndSignIn(app, call, cancelled);
      running.outcome.complete(session);
      return session;
    } catch (error, stack) {
      running.outcome.completeError(error, stack);
      rethrow;
    } finally {
      _signingIn = null;
    }
  }

  Future<Session> _askAndSignIn(
    App app,
    String? call,
    Future<void>? cancelled,
  ) async {
    final abort = Future.any([_shutdown.future, ?cancelled]);
    final stored = await storedChoice(app);
    // Either the teacher picks the portal now or confirms with "OK": the window
    // never opens on the AI's say-so alone.
    final PortalChoice choice;
    if (stored == null) {
      final picked = await askForPortal(app, call: call, cancelled: abort);
      if (picked == null) throw const AisException(_refused);
      choice = picked;
    } else {
      if (!await _confirm(app, stored.portal, call, abort)) {
        throw const AisException(_refused);
      }
      choice = stored;
    }
    if (_shutdown.isCompleted) throw const AisException(_refused);
    final cookies = await signInWithBrowser(
      config,
      portal: choice.portal,
      cancelled: abort,
    );
    final session = Session(
      cookies: cookies,
      until: DateTime.now().add(sessionLifetime),
    );
    switch (await checkSession(config.base, session)) {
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
    _session = session;
    _keepAlive?.cancel();
    _keepAlive = Timer.periodic(
      config.keepAlive,
      (_) => unawaited(_prolong(app, session)),
    );
    await report(app);
    return session;
  }

  Future<bool> _confirm(
    App app,
    Portal? portal,
    String? call,
    Future<void> abort,
  ) {
    const settingName = 'Unter „Plugins“ → „Anmeldeportal wählen“';
    final page = portal == null
        ? 'der Anmeldeseite von AIS.chat'
        : 'der Anmeldung über ${portal.name}';
    final tip = portal == null
        ? 'Tipp: $settingName überspringen Sie die Anmeldeseite und die '
              'Suche nach Ihrem Bundesland.'
        : '$settingName stellen Sie ein anderes Portal ein.';
    return app.hint(
      call: call,
      title: 'Bei AIS.chat anmelden',
      text:
          'Nach „OK“ öffnet sich ein Browserfenster mit $page. Dort melden '
          'Sie sich selbst an; die KI sieht Ihre Zugangsdaten nie. Das '
          'Fenster schließt danach von selbst. Wenn Sie sich jetzt nicht '
          'anmelden wollen, schließen Sie das Fenster.\n\n$tip',
      cancelled: abort,
    );
  }

  /// Whether AIS.chat still accepts [current], which this prolongs. Otherwise
  /// the session is forgotten. The teacher is told what changed.
  Future<bool> _stillValid(App app, Session current) async {
    final before = current.until;
    final valid =
        await checkSession(config.base, current) == SessionCheck.valid;
    // Another call may have signed in or out while this one asked.
    if (!identical(_session, current)) return valid;
    if (!valid) _forget();
    if (!valid || current.until != before) await report(app);
    return valid;
  }

  /// Like an open tab of AIS.chat: keeps the session alive between calls.
  Future<void> _prolong(App app, Session session) async {
    try {
      await _stillValid(app, session);
    } on AisException {
      // Not reachable just now; the next time or the next call tries again.
    }
  }

  void _forget() {
    _keepAlive?.cancel();
    _session = null;
  }

  /// Forgets the session.
  Future<void> signOut(App app) async {
    _forget();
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
    _keepAlive?.cancel();
    await _signingIn?.outcome.future.then((_) {}, onError: (Object _) {});
  }
}

/// A running sign-in.
class _SignIn {
  final outcome = Completer<Session>();

  /// Whether moocp gave up the call that started it.
  var givenUp = false;
}

/// "15:30" in local time.
String clockTime(DateTime time) {
  final local = time.toLocal();
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}
