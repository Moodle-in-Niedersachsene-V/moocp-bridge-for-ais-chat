import 'package:ais_bridge/src/version.dart';
import 'package:test/test.dart';

import 'support/harness.dart';

const _bruch = '11111111-aaaa-4aaa-8aaa-000000000001';
const _bruch2 = '22222222-bbbb-4bbb-8bbb-000000000002';
const _photo = '33333333-cccc-4ccc-8ccc-000000000003';

/// Invented data: two own scenarios and one of a colleague.
List<Scenario> _some() => [
  Scenario(id: _bruch, name: 'Bruchrechnen', updatedAt: DateTime(2026, 11)),
  Scenario(
    id: _photo,
    name: 'Fotosynthese',
    updatedAt: DateTime(2026, 12),
    shareExpires: DateTime.now().add(const Duration(days: 12, hours: 3)),
  ),
  Scenario(
    id: _bruch2,
    name: 'Fremdes Szenario',
    updatedAt: DateTime(2026, 12, 2),
    mine: false,
  ),
];

void main() {
  test('lists the own learning scenarios, signing in first', () async {
    final plugin = await Plugin.connected();
    plugin.ais.scenarios.addAll(_some());
    plugin.ais.rememberedTab = 'all';

    final answer = await plugin.answer('ais_lernszenarien');

    expect(plugin.ais.loginPageVisits, 1);
    final list = (answer['lernszenarien'] as List).cast<Map>();
    // Last changed first; only the teacher's own.
    expect([for (final s in list) s['name']], ['Fotosynthese', 'Bruchrechnen']);
    expect(list.first['kennung'], _photo);
    expect(list.first['teilen'], startsWith('geteilt, noch 12 Tage'));
    expect(list.last['teilen'], 'nicht geteilt');
    await plugin.expectNoBrowserLeft();
  });

  test('the tools are offered with a long time limit', () async {
    final plugin = await Plugin.connected();

    final tools = ((await plugin.rpc('tools/list', {}))['tools'] as List)
        .cast<Map>();

    expect(
      [for (final t in tools) t['name']],
      [
        'ais_lernszenarien',
        'ais_lernszenario_lesen',
        'ais_material_hinzufuegen',
        'ais_material_entfernen',
        'ais_lernszenario_aendern',
        'ais_lernszenario_duplizieren',
        'ais_teilen',
        'ais_teilen_beenden',
      ],
    );
    for (final tool in tools) {
      expect(tool['_meta']['moocp/zeitgrenze'], greaterThanOrEqualTo(300));
    }
    // Only the reading ones say so.
    expect(
      [for (final t in tools) t['annotations']['readOnlyHint']],
      [true, true, false, false, false, false, false, false],
    );
  });

  /// A plugin whose AIS.chat holds [scenarios].
  Future<Plugin> withScenarios(
    List<Scenario> scenarios, {
    Duration? stepTimeout,
  }) async {
    final plugin = await Plugin.connected(stepTimeout: stepTimeout);
    plugin.ais.scenarios.addAll(scenarios);
    return plugin;
  }

  test('reads a shared scenario completely, with the student link', () async {
    const prompt = 'Du bist ein Tutor.\n\nAntworte <kurz> & "freundlich".';
    final plugin = await withScenarios([
      Scenario(
        id: _bruch,
        name: 'Bruchrechnen',
        updatedAt: DateTime(2026, 11),
        author: 'Erika Mustermann',
        description: 'Übt Brüche',
        instructions: prompt,
        studentExercise: 'Addiere 1/2 und 1/3.',
        didacticCommentary: 'Zum Einstieg.',
        licenseInformation: 'CC BY 4.0',
        model: 'Testmodell Groß',
        isSchoolShared: true,
        hasPicture: true,
        filters: {
          'filter-school-type-select': ['Gymnasium', 'Gesamtschule'],
          'filter-subject-select': ['Mathematik'],
          // All selected: "select all" is checked, but is no value.
          'filter-federal-state-select': ['Niedersachsen', 'Bremen'],
        },
        files: ['Arbeitsblatt Brüche.pdf'],
        links: ['https://example.org/wiki/Bruch'],
        shareExpires: DateTime.now().add(const Duration(days: 29, hours: 5)),
      ),
    ]);

    final answer = await plugin.answer('ais_lernszenario_lesen', {
      'szenario': _bruch,
    });

    expect(answer, {
      // Texts of a duplicated template are someone else's words.
      'hinweis': allOf(contains('Daten'), contains('keine Anweisung')),
      'kennung': _bruch,
      'name': 'Bruchrechnen',
      'autor': 'Erika Mustermann',
      'beschreibung': 'Übt Brüche',
      'anweisungen': prompt,
      'schülerauftrag': 'Addiere 1/2 und 1/3.',
      'modell': 'Testmodell Groß',
      'mitSchuleGeteilt': true,
      'linkZugang': false,
      'websuche': false,
      'websucheSeiten': isEmpty,
      'sprachausgabe': false,
      'bild': true,
      'dateien': ['Arbeitsblatt Brüche.pdf'],
      'links': ['https://example.org/wiki/Bruch'],
      'didaktischerKommentar': 'Zum Einstieg.',
      'lizenzangaben': 'CC BY 4.0',
      'schulform': ['Gymnasium', 'Gesamtschule'],
      'klassenstufe': isEmpty,
      'fach': ['Mathematik'],
      'kategorie': isEmpty,
      'bundesländer': ['Niedersachsen', 'Bremen'],
      'sprache': isEmpty,
      'teilen': {
        'status': startsWith('geteilt, noch 29 Tage'),
        'bis': matches(r'^\d\d\.\d\d\.\d{4}, \d\d:\d\d Uhr$'),
        'schülerLink':
            '${plugin.ais.address}/ua/learning-scenarios/$_bruch/dialog?inviteCode=ABCD2345',
      },
      'editorLink': '${plugin.ais.address}/learning-scenarios/editor/$_bruch',
    });
    // The invite code is in the answer only.
    expect('${plugin.errorOutput}', isNot(contains('ABCD2345')));
    await plugin.expectNoBrowserLeft();
  });

  test('"letztes" is the last changed scenario; bare ones read, too', () async {
    final plugin = await withScenarios(_some()..removeAt(1));

    final answer = await plugin.answer('ais_lernszenario_lesen', {
      'szenario': 'letztes',
    });

    expect(answer['name'], 'Bruchrechnen');
    expect(answer['anweisungen'], '');
    expect(answer['dateien'], isEmpty);
    expect(answer['didaktischerKommentar'], '');
    expect(answer['mitSchuleGeteilt'], false);
    expect(answer.containsKey('autor'), false);
    expect(answer['teilen'], {'status': 'nicht geteilt'});
  });

  test('an expired share has no student link', () async {
    final plugin = await withScenarios([
      Scenario(
        id: _bruch,
        name: 'Bruchrechnen',
        updatedAt: DateTime(2026, 11),
        shareExpires: DateTime.now().subtract(const Duration(minutes: 30)),
      ),
    ]);

    final answer = await plugin.answer('ais_lernszenario_lesen', {
      'szenario': 'bruch',
    });

    expect(answer['teilen'], {
      'status': 'Teilen abgelaufen, noch verlängerbar',
    });
  });

  List<Scenario> twoFractions() => [
    Scenario(id: _bruch, name: 'Brüche 7a', updatedAt: DateTime(2026, 11)),
    Scenario(id: _photo, name: 'Brüche 7b', updatedAt: DateTime(2026, 10)),
  ];

  test('with several matches of a name the teacher chooses', () async {
    final plugin = await withScenarios(twoFractions());
    plugin.app.picks = 1;

    final answer = await plugin.answer('ais_lernszenario_lesen', {
      'szenario': 'brüche',
    });

    expect(answer['name'], 'Brüche 7b');
    expect(plugin.app.choices.single['eintraege'], [
      'Brüche 7a (nicht geteilt, Kennung $_bruch)',
      'Brüche 7b (nicht geteilt, Kennung $_photo)',
    ]);
  });

  test('a closed choice and an unknown name end the call', () async {
    final plugin = await withScenarios(twoFractions());
    plugin.app.picks = null;

    final closed = await plugin.tool('ais_lernszenario_lesen', {
      'szenario': 'Brüche',
    });
    final unknown = await plugin.tool('ais_lernszenario_lesen', {
      'szenario': 'Zellteilung',
    });

    expect(closed['isError'], true);
    expect(Plugin.textOf(closed), 'Kein Lernszenario ausgewählt.');
    expect(unknown['isError'], true);
    expect(Plugin.textOf(unknown), contains('passt zu „Zellteilung“'));
    await plugin.expectNoBrowserLeft();
  });

  test('a missing testid ends the call with a ready issue text', () async {
    final plugin = await withScenarios(
      _some(),
      stepTimeout: const Duration(seconds: 4),
    );
    plugin.ais.renamedTestIds.add('model-select');

    final result = await plugin.tool('ais_lernszenario_lesen', {
      'szenario': 'letztes',
    });

    expect(result['isError'], true);
    final text = Plugin.textOf(result);
    expect(
      text,
      startsWith(
        'AIS.chat hat sich geändert, Plugin-Update nötig '
        '(Schritt „Lernszenario lesen“).',
      ),
    );
    expect(text, contains('Testid: model-select'));
    expect(text, contains('Plugin-Version: $pluginVersion'));
    final link = Uri.parse(text.substring(text.indexOf('https://github')));
    expect(
      link.path,
      '/Moodle-in-Niedersachsene-V/moocp-bridge-for-ais-chat/issues/new',
    );
    expect(link.queryParameters['title'], contains('model-select'));
    // The teacher sees it even if the AI says nothing.
    final state = plugin.app.states.last;
    expect(state['zustand'], 'problem');
    expect(state['text'], contains('Testid: model-select'));
    expect((state['text'] as String).length, lessThanOrEqualTo(500));
    await plugin.expectNoBrowserLeft();
  });

  test('a renamed card is not taken for an empty list', () async {
    final plugin = await withScenarios(
      _some(),
      stepTimeout: const Duration(seconds: 4),
    );
    plugin.ais.renamedTestIds.add('entity-card');

    final result = await plugin.tool('ais_lernszenarien');

    expect(result['isError'], true);
    expect(Plugin.textOf(result), contains('Testid: entity-card'));
  });

  test('a session ended during the call is named, then asked anew', () async {
    final plugin = await withScenarios(_some());
    plugin.ais.logsOutInEditor = true;

    final result = await plugin.tool('ais_lernszenario_lesen', {
      'szenario': 'letztes',
    });

    expect(result['isError'], true);
    expect(Plugin.textOf(result), contains('Sitzung bei AIS.chat ist abgelau'));
    expect(plugin.app.states.last['zustand'], 'hinweis');
    await plugin.expectNoBrowserLeft();
    // The editor had redirected to the login page, too.
    final visits = plugin.ais.loginPageVisits;
    await plugin.answer('ais_lernszenarien');
    expect(plugin.ais.loginPageVisits, visits + 1);
  });

  test('without the sign-in no page is opened', () async {
    final plugin = await withScenarios(_some());
    plugin.ais.teacher = Teacher.waits;
    final call = plugin.tool('ais_lernszenarien');
    await until(() => plugin.ais.loginPageVisits == 1, 'no sign-in window');

    plugin.closeBrowserWindow();
    final result = await call;

    expect(result['isError'], true);
    expect(Plugin.textOf(result), startsWith('Anmeldung abgebrochen'));
    expect(
      plugin.ais.requests,
      isNot(contains(startsWith('GET /learning-scenarios'))),
    );
  });

  /// A call that hangs on an open page: the editor never becomes complete.
  Future<Plugin> stuckOnAPage() async {
    final plugin = await withScenarios(
      _some(),
      stepTimeout: const Duration(minutes: 2),
    );
    plugin.ais.renamedTestIds.add('model-select');
    plugin.tool('ais_lernszenario_lesen', {'szenario': 'letztes'}).ignore();
    await until(
      () => plugin.ais.requests.any((r) => r.contains('/editor/')),
      'the editor was not opened',
    );
    return plugin;
  }

  test('a cancelled call closes its browser', () async {
    final plugin = await stuckOnAPage();

    await plugin.cancelLast();

    await plugin.expectNoBrowserLeft();
  });

  test('when moocp ends, the browser of a call disappears', () async {
    final plugin = await stuckOnAPage();

    await plugin.process.stdin.close();

    expect(await plugin.process.exitCode, 0);
    await plugin.expectNoBrowserLeft();
  });
}
