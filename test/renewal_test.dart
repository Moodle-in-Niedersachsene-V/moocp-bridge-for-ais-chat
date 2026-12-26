// AIS.chat prolongs a session with every session check; the plugin takes the
// new cookie, in memory only.
import 'package:test/test.dart';

import 'support/harness.dart';

void main() {
  /// Minutes until the time of the last state report.
  int signedInFor(Plugin plugin) =>
      DateTime.parse(plugin.app.states.last['bis'] as String)
          .difference(DateTime.now())
          .inMinutes;

  /// Signs in, then lets AIS.chat prolong sessions to ten hours.
  Future<Plugin> renewing({Duration? keepAlive}) async {
    final plugin = await Plugin.connected(keepAlive: keepAlive);
    await plugin.action('anmelden');
    plugin.ais.renewal = const Duration(hours: 10);
    return plugin;
  }

  /// Ends every token issued so far but the newest.
  void endOlderTokens(Plugin plugin) {
    final newest = plugin.ais.sessions.last;
    plugin.ais.sessions.removeWhere((token) => token != newest);
  }

  test('a prolonged cookie replaces the old one', () async {
    final plugin = await renewing();

    final result = await plugin.action('anmelden');

    expect(signedInFor(plugin), inInclusiveRange(590, 600));
    expect(result['text'], matches(r'Angemeldet bei AIS\.chat bis \d\d:\d\d'));
    plugin.ais.renewal = null;
    endOlderTokens(plugin);
    await plugin.answer('ais_lernszenarien');
    expect(plugin.app.hints, hasLength(1));
    expect(plugin.ais.loginPageVisits, 1);
    expect('${plugin.errorOutput}', isNot(contains('testtoken')));
  });

  test('the browser keeps the cookie beyond its first expiry', () async {
    final plugin = await Plugin.connected();
    plugin.ais.loginMaxAge = 8;
    await plugin.action('anmelden');
    plugin.ais.renewal = const Duration(hours: 10);
    await plugin.action('anmelden');
    await Future<void>.delayed(const Duration(seconds: 9));

    plugin.ais.renewal = null;
    final answer = await plugin.answer('ais_lernszenarien');

    expect(answer['lernszenarien'], isEmpty);
  });

  test('chunks AIS.chat deletes are gone', () async {
    final plugin = await renewing();
    plugin.ais.renewsInOneCookie = true;
    await plugin.action('anmelden');

    await plugin.action('anmelden');

    expect(plugin.ais.checkedCookies, [sessionCookie]);
  });

  test('the running plugin keeps the session alive', () async {
    final plugin = await renewing(keepAlive: const Duration(milliseconds: 200));

    await until(
      () => signedInFor(plugin) > 500,
      'the session was not prolonged: ${plugin.app.states.last}',
    );

    expect(plugin.app.hints, hasLength(1));
  });

  test('the running plugin reports a session AIS.chat ended', () async {
    final plugin = await renewing(keepAlive: const Duration(milliseconds: 200));

    plugin.ais.sessions.clear();

    await until(
      () => plugin.app.states.last['zustand'] == 'hinweis',
      'the end of the session was not reported',
    );
  });

  test('signing out ends the keep-alive', () async {
    final plugin = await renewing(keepAlive: const Duration(milliseconds: 200));

    await plugin.action('abmelden');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final checks = plugin.ais.sessionChecks;
    await Future<void>.delayed(const Duration(seconds: 1));

    expect(plugin.ais.sessionChecks, checks);
    expect(plugin.app.states.last['zustand'], 'hinweis');
  });
}
