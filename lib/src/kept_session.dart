// "Anmeldung aufrechterhalten", as moocp does it for its SSO sign-in (E41
// there): only if the teacher wants it, only the session's cookies, only in
// moocp's secret store (the system's keyring), never a name or password, and
// gone with signing out. The settings say whether to keep it and whether
// something is stored, so that a start without it never touches the keyring.
import 'dart:convert';

import 'app.dart';
import 'errors.dart';
import 'session.dart';

const _secret = 'sitzung';
const _keepSetting = 'angemeldetBleiben';
const _storedSetting = 'sitzungGespeichert';

/// What the teacher decided: keep the sign-in beyond a restart or not. Null if
/// not decided yet; false with unreadable settings, so that nothing is stored.
Future<bool?> keepChoice(App app) async {
  try {
    final keep = (await app.settings())[_keepSetting];
    return keep is bool ? keep : null;
  } on AisException {
    return false;
  }
}

Future<void> saveKeepChoice(App app, bool keep) =>
    app.saveSettings({_keepSetting: keep});

const _keepEntry = 'Anmeldung aufrechterhalten (auch nach einem Neustart)';
const _dropEntry = 'Nur solange moocp läuft';

/// Asks whether the sign-in is to be kept. Null if the dialog was closed.
Future<bool?> askToKeep(
  App app, {
  required String? call,
  required String before,
  Future<void>? cancelled,
}) async {
  final chosen = await app.choose(
    call: call,
    title: 'Anmeldung aufrechterhalten?',
    text:
        '${before}Mit „aufrechterhalten“ sind Sie auch nach einem Neustart von '
        'moocp angemeldet, wenn die letzte Verlängerung höchstens etwa 8 '
        'Stunden her ist. Gespeichert wird dafür nur das Sitzungs-Cookie von '
        'AIS.chat, verschlüsselt im Schlüsselbund Ihres Systems, nie '
        'Benutzername oder Passwort. „Von AIS.chat abmelden“ löscht es. Ändern '
        'können Sie die Wahl unter „Plugins“ → „Anmeldung aufrechterhalten …“.',
    entries: [_dropEntry, _keepEntry],
    cancelled: cancelled,
  );
  return chosen == 0 || chosen == 1 ? chosen == 1 : null;
}

/// Stores [session] of [base]. False if the keyring cannot be used.
Future<bool> storeSession(App app, Uri base, Session session) async {
  try {
    await app.saveSecret(
      _secret,
      jsonEncode({
        'adresse': base.origin,
        'bis': session.until.toUtc().toIso8601String(),
        'cookies': [
          // Nothing else AIS.chat sets is needed to stay signed in.
          for (final c in session.cookies)
            if ('${c['name']}'.contains('session-token')) c,
        ],
      }),
    );
    await app.saveSettings({_storedSetting: true});
    return true;
  } on AisException {
    return false;
  }
}

/// The stored session of [base]. Null if there is none to use: none stored,
/// the keyring cannot be used, for another address, expired or unreadable.
Future<Session?> storedSession(App app, Uri base) async {
  try {
    final settings = await app.settings();
    if (settings[_keepSetting] != true || settings[_storedSetting] != true) {
      return null;
    }
    final value = await app.secret(_secret);
    if (value == null) return null;
    final Object? json = jsonDecode(value);
    if (json
        case {
          'adresse': final String address,
          'bis': final String until,
          'cookies': final List<dynamic> cookies,
        }
        when address == base.origin) {
      final end = DateTime.parse(until);
      if (end.isAfter(DateTime.now())) {
        return Session(
          cookies: [
            for (final c in cookies) (c as Map).cast<String, dynamic>(),
          ],
          until: end,
        );
      }
    }
    await deleteStoredSession(app);
    return null;
  } on AisException {
    return null;
  } on FormatException {
    await deleteStoredSession(app);
    return null;
  }
}

/// Forgets the stored session. False if it could not be deleted; it is not
/// used any more either way.
Future<bool> deleteStoredSession(App app) async {
  try {
    await app.saveSettings({_storedSetting: false});
  } on AisException {
    // The deletion below still counts.
  }
  try {
    await app.deleteSecret(_secret);
    return true;
  } on AisException {
    return false;
  }
}
