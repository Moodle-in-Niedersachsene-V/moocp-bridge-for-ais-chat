import 'package:test/test.dart';

import 'support/harness.dart';

void main() {
  test('the teacher signs in and the plugin reports until when', () async {
    final plugin = await Plugin.connected();

    final result = await plugin.action('anmelden');

    expect(result['isError'], isNot(true), reason: '$result');
    expect(result['text'], matches(r'Angemeldet bei AIS\.chat bis \d\d:\d\d'));
    expect(plugin.app.hints, hasLength(1));
    final state = plugin.app.states.last;
    expect(state['zustand'], 'in_ordnung');
    expect(state['text'], startsWith('Angemeldet'));
    final until = DateTime.parse(state['bis'] as String);
    expect(
      until.difference(DateTime.now()).inMinutes,
      inInclusiveRange(470, 480),
    );
    // Every cookie of the AIS.chat host, none of the provider.
    expect(
      plugin.ais.checkedCookies,
      unorderedEquals(['$sessionCookie.0', '$sessionCookie.1']),
    );
    // The token appears neither in the answer nor in the program's output.
    expect('$result ${plugin.errorOutput}', isNot(contains('testtoken-1')));
    await plugin.expectNoBrowserLeft();
  });

  test('a signed-in teacher is not asked again', () async {
    final plugin = await Plugin.connected();
    await plugin.action('anmelden');

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    expect(plugin.app.hints, hasLength(1));
    expect(plugin.ais.loginPageVisits, 1);
  });

  test('when AIS.chat ended the session, the teacher is asked again', () async {
    final plugin = await Plugin.connected();
    await plugin.action('anmelden');
    plugin.ais.sessions.clear();

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    expect(plugin.app.hints, hasLength(2));
    expect(plugin.ais.loginPageVisits, 2);
    await plugin.expectNoBrowserLeft();
  });

  test('signing out forgets the session', () async {
    final plugin = await Plugin.connected();
    await plugin.action('anmelden');

    final result = await plugin.action('abmelden');

    expect(result['text'], 'Bei AIS.chat abgemeldet.');
    expect(plugin.app.states.last, {
      'zustand': 'hinweis',
      'text': 'Nicht bei AIS.chat angemeldet.',
    });
    await plugin.action('anmelden');
    expect(plugin.app.hints, hasLength(2));
  });

  test('without the teacher\'s OK no window opens', () async {
    final plugin = await Plugin.connected();
    plugin.app.confirmsHints = false;

    final result = await plugin.action('anmelden');

    expect(result['isError'], true);
    expect(result['text'], 'Nicht angemeldet: Anmeldung abgebrochen.');
    expect(plugin.ais.requests, isEmpty);
  });

  /// A sign-in that fails: a clear message, no session, nothing left over.
  Future<void> expectFailure(Plugin plugin, Object message) async {
    final result = await plugin.action('anmelden');

    expect(result['isError'], true);
    expect(result['text'], message);
    expect(plugin.app.states.last['zustand'], 'hinweis');
    await plugin.expectNoBrowserLeft();
  }

  test('an error of the sign-in provider is reported', () async {
    final plugin = await Plugin.connected();
    plugin.ais.provider = Provider.fails;

    await expectFailure(
      plugin,
      'Die Anmeldung bei AIS.chat ist gescheitert (error=OAuthCallbackError).',
    );
    expect(plugin.ais.loginPageVisits, 2, reason: 'nothing is retried');
  });

  test('an incomplete profile is reported', () async {
    final plugin = await Plugin.connected();
    plugin.ais.provider = Provider.missingProfile;

    await expectFailure(plugin, contains('(profile_error=rolle)'));
  });

  test('a missing clearance at VIDIS is named', () async {
    final plugin = await Plugin.connected();
    plugin.ais.eligible = false;

    await expectFailure(
      plugin,
      contains('bei VIDIS noch nicht für AIS.chat freigeschaltet'),
    );
  });

  test('closing the window cancels the sign-in', () async {
    final plugin = await Plugin.connected();
    plugin.ais.teacher = Teacher.waits;
    final result = plugin.action('anmelden');
    await until(() => plugin.ais.loginPageVisits == 1, 'no sign-in window');

    plugin.closeBrowserWindow();

    expect(
      (await result)['text'],
      'Anmeldung abgebrochen: Das Anmeldefenster wurde geschlossen.',
    );
    await plugin.expectNoBrowserLeft();
  });

  test('the sign-in gives up after the time limit', () async {
    final plugin = await Plugin.connected(
      loginTimeout: const Duration(seconds: 3),
    );
    plugin.ais.teacher = Teacher.waits;

    await expectFailure(plugin, contains('nicht rechtzeitig angemeldet'));
  });

  /// Starts a sign-in that never finishes and waits for its window.
  Future<Plugin> waitingForTheTeacher() async {
    final plugin = await Plugin.connected();
    plugin.ais.teacher = Teacher.waits;
    plugin.action('anmelden').ignore();
    await until(() => plugin.ais.loginPageVisits == 1, 'no sign-in window');
    return plugin;
  }

  test('a cancelled call closes the window', () async {
    final plugin = await waitingForTheTeacher();

    await plugin.cancelLast();

    await plugin.expectNoBrowserLeft();
  });

  test('a second sign-in does not open a second window', () async {
    final plugin = await waitingForTheTeacher();

    final result = await plugin.action('anmelden');

    expect(result['text'], 'Es läuft schon eine Anmeldung.');
    expect(plugin.ais.loginPageVisits, 1);
  });

  test('when moocp ends, window and profile disappear', () async {
    final plugin = await waitingForTheTeacher();

    await plugin.process.stdin.close();

    expect(await plugin.process.exitCode, 0);
    await plugin.expectNoBrowserLeft();
  });
}
