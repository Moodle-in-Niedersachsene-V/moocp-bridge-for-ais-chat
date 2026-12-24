import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'support/harness.dart';

/// A browser under the name the plugin looks for first. It runs the installed
/// one and keeps a copy of each profile as the browser left it on disk, before
/// the plugin deletes it.
Future<({Map<String, String> environment, Directory kept})>
_keepingBrowser() async {
  final folder = await Directory.systemTemp.createTemp('ais-keep-');
  addTearDown(() => folder.delete(recursive: true));
  final real = Process.runSync('/bin/sh', [
    '-c',
    'for n in microsoft-edge microsoft-edge-stable google-chrome '
        'google-chrome-stable chromium chromium-browser; do '
        'command -v "\$n" && break; done',
  ]).stdout.toString().trim();
  final wrapper = File('${folder.path}/microsoft-edge')
    ..writeAsStringSync('''
#!/bin/sh
for a in "\$@"; do
  case "\$a" in --user-data-dir=*) dir="\${a#--user-data-dir=}" ;; esac
done
"$real" "\$@"
rm -f "\$dir/cdp-in" "\$dir/cdp-out"
cp -R "\$dir" "${folder.path}/kept/\$\$"
''');
  Process.runSync('chmod', ['+x', wrapper.path]);
  final kept = await Directory('${folder.path}/kept').create();
  return (
    environment: {'PATH': '${folder.path}:${Platform.environment['PATH']}'},
    kept: kept,
  );
}

void main() {
  test('the session cookie never reaches the disk', testOn: 'linux', () async {
    final (:environment, :kept) = await _keepingBrowser();
    // The wrapper is a shell around the browser: killing it would leave the
    // browser behind, which then writes its profile again.
    final plugin = await Plugin.connected(
      environment: {...environment, 'AIS_TEST_EXIT_TIMEOUT_MS': '30000'},
    );

    await plugin.answer('ais_lernszenarien');
    await plugin.expectNoBrowserLeft();

    // The sign-in and the page call.
    expect(kept.listSync(), hasLength(2));
    final found = [
      for (final file in kept.listSync(recursive: true).whereType<File>())
        for (final needle in ['geheimes-testtoken', sessionCookie])
          if (latin1.decode(file.readAsBytesSync()).contains(needle))
            '$needle in ${file.path.substring(kept.path.length)}',
    ];
    expect(found, isEmpty);
  });

  test(
    'a browser that does not start is passed over',
    testOn: 'linux',
    () async {
      final folder = await Directory.systemTemp.createTemp('ais-broken-');
      addTearDown(() => folder.delete(recursive: true));
      final broken = File('${folder.path}/microsoft-edge')
        ..writeAsStringSync('#!/bin/sh\nexit 134\n');
      Process.runSync('chmod', ['+x', broken.path]);
      final plugin = await Plugin.connected(
        environment: {'PATH': '${folder.path}:${Platform.environment['PATH']}'},
      );

      final result = await plugin.action('anmelden');

      expect(result['isError'], isNot(true), reason: '$result');
      await plugin.expectNoBrowserLeft();
    },
  );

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

  test('a second call waits for the running sign-in', () async {
    final plugin = await Plugin.connected();

    // As an AI that calls two tools at once.
    final results = await Future.wait([
      plugin.tool('ais_lernszenarien'),
      plugin.tool('ais_lernszenarien'),
    ]);

    for (final result in results) {
      expect(result['isError'], isNot(true), reason: '$result');
    }
    expect(plugin.app.hints, hasLength(1));
    expect(plugin.ais.loginPageVisits, 1);
    await plugin.expectNoBrowserLeft();
  });

  test('if that sign-in fails, the waiting call says why, too', () async {
    final plugin = await Plugin.connected(
      loginTimeout: const Duration(seconds: 5),
    );
    plugin.ais.teacher = Teacher.waits;

    final results = await Future.wait([
      plugin.action('anmelden'),
      plugin.action('anmelden'),
    ]);

    for (final result in results) {
      expect(result['text'], contains('nicht rechtzeitig angemeldet'));
    }
    expect(plugin.app.hints, hasLength(1));
    expect(plugin.ais.loginPageVisits, 1);
  });

  test('a waiting call signs in itself if the first is given up', () async {
    final plugin = await waitingForTheTeacher();
    final second = plugin.action('anmelden');
    // The id of the first call: the harness numbers its requests.
    final first = plugin.lastId - 1;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    plugin.ais.teacher = Teacher.signsIn;

    await plugin.cancel(first);

    expect((await second)['text'], startsWith('Angemeldet'));
    expect(plugin.app.hints, hasLength(2));
    await plugin.expectNoBrowserLeft();
  });

  test('when moocp ends, window and profile disappear', () async {
    final plugin = await waitingForTheTeacher();

    await plugin.process.stdin.close();

    expect(await plugin.process.exitCode, 0);
    await plugin.expectNoBrowserLeft();
  });
}
