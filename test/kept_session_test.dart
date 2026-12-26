// "Anmeldung aufrechterhalten": only if wanted, only in moocp's secret store,
// gone with signing out.
import 'dart:convert';

import 'package:test/test.dart';

import 'support/harness.dart';

const _on = 'Anmeldung aufrechterhalten (auch nach einem Neustart)';

void main() {
  /// The teacher uses the action and picks [keep].
  Future<Map<String, dynamic>> choose(Plugin plugin, bool keep) async {
    plugin.app.picks = keep ? 1 : 0;
    return plugin.action('aufrechterhalten');
  }

  /// Signed in, with the sign-in kept.
  Future<Plugin> kept() async {
    final plugin = await Plugin.connected();
    await choose(plugin, true);
    await plugin.action('anmelden');
    expect(plugin.app.secrets, hasLength(1));
    return plugin;
  }

  Object? stateOf(Plugin plugin) => plugin.app.states.lastOrNull?['zustand'];

  Future<void> expectState(Plugin plugin, String state) =>
      until(() => stateOf(plugin) == state, 'state ${plugin.app.states}');

  test('the first sign-in asks and keeps the session on "yes"', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {'portal': 'keine'};
    plugin.app.picks = 1;

    await plugin.action('anmelden');

    final dialog = plugin.app.choices.single;
    expect(dialog['titel'], 'Anmeldung aufrechterhalten?');
    expect(dialog['eintraege'], ['Nur solange moocp läuft', _on]);
    expect(dialog['text'], contains('nie Benutzername oder Passwort'));
    // The answer is the confirmation.
    expect(plugin.app.hints, isEmpty);
    expect(plugin.app.settings, containsPair('angemeldetBleiben', true));
    expect(plugin.app.settings, containsPair('portal', 'keine'));
    final stored = jsonDecode(plugin.app.secrets['sitzung']!) as Map;
    expect([
      for (final c in stored['cookies'] as List) (c as Map)['name'],
    ], unorderedEquals(['$sessionCookie.0', '$sessionCookie.1']));
    // Nowhere else: not in the settings, the protocol, the state or the output.
    expect(
      '${plugin.app.settings} ${plugin.app.log} ${plugin.app.states} '
      '${plugin.errorOutput}',
      isNot(contains('testtoken')),
    );
  });

  test('without the wish nothing is stored', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {'portal': 'keine'};
    plugin.app.picks = 0;

    await plugin.action('anmelden');
    final next = await plugin.restarted();
    await next.action('anmelden');

    expect(next.app.secrets, isEmpty);
    expect(next.ais.loginPageVisits, 2);
    expect(next.app.choices, hasLength(1));
    expect(next.app.requests, isNot(contains('POST /v1/geheimnis/lesen')));
  });

  test('closing the question cancels the sign-in', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {'portal': 'keine'};
    plugin.app.picks = null;

    final result = await plugin.action('anmelden');

    expect(result['text'], 'Nicht angemeldet: Anmeldung abgebrochen.');
    expect(plugin.app.settings, {'portal': 'keine'});
    expect(plugin.ais.requests, isEmpty);
  });

  test('after a restart the teacher is still signed in', () async {
    final plugin = await kept();

    final next = await plugin.restarted();

    await expectState(next, 'in_ordnung');
    await next.answer('ais_lernszenarien');
    expect(next.ais.loginPageVisits, 1);
    expect(next.app.hints, hasLength(1));
  });

  test('a prolonged cookie is what gets stored', () async {
    final plugin = await kept();
    final first = plugin.app.secrets['sitzung'];
    plugin.ais.renewal = const Duration(hours: 10);

    await plugin.action('anmelden');

    expect(plugin.app.secrets['sitzung'], isNot(first));
    final newest = plugin.ais.sessions.last;
    plugin.ais.sessions.removeWhere((token) => token != newest);
    plugin.ais.renewal = null;
    final next = await plugin.restarted();
    await expectState(next, 'in_ordnung');
    expect(next.ais.loginPageVisits, 1);
  });

  test('signing out deletes the stored session', () async {
    final plugin = await kept();

    await plugin.action('abmelden');

    expect(plugin.app.secrets, isEmpty);
    final next = await plugin.restarted();
    await expectState(next, 'hinweis');
    await next.action('anmelden');
    expect(next.ais.loginPageVisits, 2);
  });

  test('a stored session AIS.chat ended is deleted', () async {
    final plugin = await kept();
    plugin.ais.sessions.clear();

    final next = await plugin.restarted();

    await until(() => next.app.secrets.isEmpty, 'the secret is still there');
    await expectState(next, 'hinweis');
  });

  test('an unreachable AIS.chat keeps the stored session', () async {
    final plugin = await kept();
    plugin.ais.unavailable = true;

    final next = await plugin.restarted();
    final failed = await next.tool('ais_lernszenarien');

    expect(Plugin.textOf(failed), contains('HTTP 502'));
    expect(next.app.secrets, hasLength(1));
    expect(next.ais.loginPageVisits, 1);
    next.ais.unavailable = false;
    await next.answer('ais_lernszenarien');
    expect(next.ais.loginPageVisits, 1);
  });

  test('an AIS.chat that does not answer does not end the plugin', () async {
    final plugin = await kept();
    plugin.ais.sessionDelay = const Duration(seconds: 8);
    plugin.app.states.clear();

    final next = await plugin.restarted(
      stepTimeout: const Duration(seconds: 5),
    );
    await expectState(next, 'hinweis');
    next.ais.sessionDelay = null;

    await next.answer('ais_lernszenarien');
    expect(next.ais.loginPageVisits, 1);
  });

  test('switched off while restoring, nothing is stored again', () async {
    final plugin = await kept();
    plugin.ais.sessionDelay = const Duration(seconds: 3);
    plugin.app.states.clear();
    final checks = plugin.ais.sessionChecks;

    final next = await plugin.restarted();
    await until(() => next.ais.sessionChecks > checks, 'no restore');
    await choose(next, false);

    await expectState(next, 'in_ordnung');
    expect(next.app.secrets, isEmpty);
  });

  test('a session stored for another address is not sent', () async {
    final plugin = await kept();
    plugin.app.secrets['sitzung'] = plugin.app.secrets['sitzung']!.replaceFirst(
      '"adresse":"http://localhost',
      '"adresse":"http://elsewhere',
    );
    final checks = plugin.ais.sessionChecks;

    final next = await plugin.restarted();

    await until(() => next.app.secrets.isEmpty, 'the secret is still there');
    expect(next.ais.sessionChecks, checks);
  });

  test('switching it off deletes, switching it on stores', () async {
    final plugin = await kept();

    await choose(plugin, false);
    expect(plugin.app.secrets, isEmpty);

    final result = await choose(plugin, true);
    expect(result['text'], contains('bleibt'));
    expect(plugin.app.secrets, hasLength(1));
  });

  test('switching off says so if the keyring keeps the secret', () async {
    final plugin = await kept();
    plugin.app.keyringLocked = true;

    final result = await choose(plugin, false);

    expect(result['text'], contains('ließ sich nicht'));
    expect(result['text'], isNot(contains('Abgemeldet')));
    expect(stateOf(plugin), 'in_ordnung');
  });

  test('without a keyring the sign-in works and says so', () async {
    final plugin = await Plugin.connected();
    await choose(plugin, true);
    plugin.app.keyringLocked = true;

    final result = await plugin.action('anmelden');

    expect(result['isError'], isNot(true));
    expect(plugin.app.states.last['text'], contains('Nicht gespeichert'));
  });

  test('a session that cannot be deleted is not used any more', () async {
    final plugin = await kept();
    plugin.app.keyringLocked = true;

    final result = await plugin.action('abmelden');

    expect(result['text'], contains('ließ sich nicht'));
    plugin.app.keyringLocked = false;
    final next = await plugin.restarted();
    await expectState(next, 'hinweis');
    expect(next.ais.sessionChecks, 1);
  });
}
