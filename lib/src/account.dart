// The one place that knows whether the teacher is signed in. Every tool gets
// its session from here, so the question "sign in now?", the sign-in itself and
// what is kept of it exist once, whatever triggered them.
import 'dart:async';
import 'dart:io';

import 'app.dart';
import 'config.dart';
import 'errors.dart';
import 'kept_session.dart';
import 'portal.dart';
import 'session.dart';
import 'sign_in.dart';

const _refused = 'Nicht angemeldet: Anmeldung abgebrochen.';
const _notDeleted =
    'Abgemeldet. Die gespeicherte Sitzung ließ sich nicht aus dem '
    'Schlüsselbund löschen; sie wird nicht mehr verwendet und läuft von selbst '
    'ab.';

class Account {
  Account(this.config);

  final Config config;
  Session? _session;
  Timer? _keepAlive;

  /// Whether the session is to be stored; and whether storing it failed.
  var _keep = false;
  var _notStored = false;

  /// Counts sign-ins and sign-outs: what was started before one is void.
  var _epoch = 0;
  Future<void>? _restoring;

  /// Writes and deletions of the stored session, one after the other.
  Future<void> _storing = Future.value();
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
      if (running == null) {
        await _restore(app);
        if (_session != null) continue;
        // Another call may have started a sign-in meanwhile.
        if (_signingIn != null) continue;
        return _signIn(app, call, cancelled);
      }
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
    final keep = await keepChoice(app);
    // The teacher picks the portal, decides about keeping the sign-in or
    // confirms with "OK": the window never opens on the AI's say-so alone.
    final PortalChoice choice;
    if (stored == null) {
      final picked = await askForPortal(app, call: call, cancelled: abort);
      if (picked == null) throw const AisException(_refused);
      choice = picked;
    } else {
      if (keep != null && !await _confirm(app, stored.portal, call, abort)) {
        throw const AisException(_refused);
      }
      choice = stored;
    }
    if (keep == null) {
      final page = choice.portal == null
          ? 'der Anmeldeseite von AIS.chat'
          : 'der Anmeldung über ${choice.portal!.name}';
      final wanted = await askToKeep(
        app,
        call: call,
        before: 'Danach öffnet sich ein Browserfenster mit $page.\n\n',
        cancelled: abort,
      );
      if (wanted == null) throw const AisException(_refused);
      _keep = wanted;
      try {
        await saveKeepChoice(app, wanted);
      } on AisException {
        // Then the next sign-in asks again; this one goes on.
      }
    } else {
      _keep = keep;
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
    switch (await _check(session)) {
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
    await _adopt(app, session);
    return session;
  }

  /// [session] is the one from now on.
  Future<void> _adopt(App app, Session session) async {
    _epoch++;
    _session = session;
    _keepAlive?.cancel();
    _keepAlive = Timer.periodic(
      config.keepAlive,
      (_) => unawaited(_prolong(app, session)),
    );
    await _store(app);
    await report(app);
  }

  /// Takes up the stored session, if there is one AIS.chat still accepts.
  /// Throws if AIS.chat cannot be asked; then it stays stored.
  Future<void> _restore(App app) => _restoring ??= () async {
    if (_session != null) return;
    final epoch = _epoch;
    final session = await storedSession(app, config.base);
    if (session == null) return;
    // Before asking: the teacher may switch it off while AIS.chat answers.
    _keep = true;
    final check = await _check(session);
    // The teacher signed in or out meanwhile.
    if (epoch != _epoch) return;
    if (check == SessionCheck.valid) {
      await _adopt(app, session);
    } else {
      await _drop(app);
    }
  }().whenComplete(() => _restoring = null);

  Future<SessionCheck> _check(Session session) =>
      checkSession(config.base, session, timeout: config.stepTimeout);

  /// At the start of the plugin: as signed in as before, and says so.
  Future<void> start(App app) async {
    // Nothing waits for this: an error must not end the program. The first
    // call tries again.
    try {
      await _restore(app);
    } on Object catch (error) {
      stderr.writeln('ais: restore failed: ${error.runtimeType}');
    }
    if (_session == null) await report(app);
  }

  Future<void> _store(App app) => _serially(() async {
    final session = _session;
    if (session == null || !_keep) return;
    _notStored = !await storeSession(app, config.base, session);
  });

  /// Deletes what is stored. False if it could not be deleted.
  Future<bool> _drop(App app) async {
    var deleted = false;
    await _serially(() async => deleted = await deleteStoredSession(app));
    return deleted;
  }

  Future<void> _serially(Future<void> Function() step) {
    final done = _storing.then((_) => step());
    _storing = done.then((_) {}, onError: (Object _) {});
    return done;
  }

  /// The action "Anmeldung aufrechterhalten …". Returns what to tell the
  /// teacher.
  Future<String> chooseKeep(
    App app, {
    required String? call,
    Future<void>? cancelled,
  }) async {
    final current = await keepChoice(app);
    final wanted = await askToKeep(
      app,
      call: call,
      before:
          'Zurzeit: ${current == true ? 'aufrechterhalten' : 'nicht '
                    'aufrechterhalten'}.\n\n',
      cancelled: cancelled,
    );
    if (wanted == null) return 'Nichts geändert.';
    await saveKeepChoice(app, wanted);
    _keep = wanted;
    if (!wanted) {
      _notStored = false;
      final deleted = await _drop(app);
      await report(app);
      return deleted
          ? 'Die Anmeldung wird nicht mehr gespeichert.'
          : 'Die gespeicherte Sitzung ließ sich nicht aus dem Schlüsselbund '
                'löschen; sie wird nicht mehr verwendet und läuft von selbst ab.';
    }
    await _store(app);
    await report(app);
    return _notStored && _session != null
        ? 'Nicht gespeichert: Der Schlüsselbund ist nicht nutzbar.'
        : 'Die Anmeldung bleibt auch nach einem Neustart von moocp erhalten.';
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
    final valid = await _check(current) == SessionCheck.valid;
    // Another call may have signed in or out while this one asked.
    if (!identical(_session, current)) return valid;
    if (!valid) {
      _forget();
      await _drop(app);
      await report(app);
    } else if (current.until != before) {
      await _store(app);
      await report(app);
    }
    return valid;
  }

  /// Like an open tab of AIS.chat: keeps the session alive between calls.
  Future<void> _prolong(App app, Session session) async {
    // The next time or the next call tries again.
    try {
      await _stillValid(app, session);
    } on Object catch (error) {
      stderr.writeln('ais: keep-alive failed: ${error.runtimeType}');
    }
  }

  void _forget() {
    _epoch++;
    _keepAlive?.cancel();
    _session = null;
    _notStored = false;
  }

  /// Forgets the session, also the stored one. Returns what to tell the
  /// teacher.
  Future<String> signOut(App app) async {
    _forget();
    final deleted = await _drop(app);
    await report(app);
    return deleted ? 'Bei AIS.chat abgemeldet.' : _notDeleted;
  }

  /// Tells the teacher in moocp whether they are signed in.
  Future<void> report(App app) {
    final session = _session;
    return session == null
        ? app.state('hinweis', 'Nicht bei AIS.chat angemeldet.')
        : app.state(
            'in_ordnung',
            'Angemeldet bei AIS.chat bis ${clockTime(session.until)}.'
                '${_notStored ? ' Nicht gespeichert: Der Schlüsselbund ist nicht '
                          'nutzbar.' : ''}',
            until: session.until,
          );
  }

  /// Ends a running sign-in and waits until its browser is gone.
  Future<void> shutdown() async {
    if (!_shutdown.isCompleted) _shutdown.complete();
    _keepAlive?.cancel();
    await _signingIn?.outcome.future.then((_) {}, onError: (Object _) {});
    await _storing;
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
