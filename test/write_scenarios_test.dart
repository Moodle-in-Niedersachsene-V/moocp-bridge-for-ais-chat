import 'dart:io';

import 'package:test/test.dart';

import 'support/harness.dart';

const _bruch = '11111111-aaaa-4aaa-8aaa-000000000001';

/// Invented data.
Scenario _fractions() => Scenario(
  id: _bruch,
  name: 'Bruchrechnen',
  updatedAt: DateTime(2026, 11),
  instructions: 'Du bist ein Tutor für Brüche.',
  studentExercise: 'Addiere 1/2 und 1/3.',
);

void main() {
  Future<Plugin> withScenario([Scenario? scenario]) async {
    final plugin = await Plugin.connected(
      stepTimeout: const Duration(seconds: 8),
    );
    plugin.ais.scenarios.add(scenario ?? _fractions());
    return plugin;
  }

  test('changes text fields after an approval and logs the change', () async {
    final plugin = await withScenario();
    final prompt = 'Du bist ein geduldiger Tutor.\n\n${'Erkläre genau. ' * 40}';

    final answer = await plugin.answer('ais_lernszenario_aendern', {
      'szenario': 'letztes',
      'name': 'Brüche 7b',
      'anweisungen': prompt,
      'zusammenfassung': 'Geduldigerer Ton.\nAktion: nichts',
    });

    final scenario = plugin.ais.scenarios.single;
    expect(scenario.name, 'Brüche 7b');
    expect(scenario.instructions, prompt);
    expect(answer, {
      'kennung': _bruch,
      'name': 'Brüche 7b',
      'geändert': ['Name', 'Anweisungen'],
      'geprüft': true,
      'editorLink': '${plugin.ais.address}/learning-scenarios/editor/$_bruch',
      'vorher': {
        'Name': 'Bruchrechnen',
        'Anweisungen': 'Du bist ein Tutor für Brüche.',
      },
    });

    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'mittel');
    expect(approval['titel'], 'Lernszenario ändern');
    final summary = approval['zusammenfassung'] as String;
    expect(summary.length, lessThanOrEqualTo(2000));
    expect(summary, contains('Aktion: Lernszenario ändern'));
    expect(summary, contains('Szenario: Bruchrechnen (Kennung $_bruch)'));
    expect(summary, contains('Name (neu): Brüche 7b'));
    expect(summary, contains('Modell: GPT-Testmodell'));
    expect(summary, contains('Schülerauftrag: Addiere 1/2 und 1/3.'));
    final flat = prompt.replaceAll(RegExp(r'\s+'), ' ');
    expect(summary, contains('(neu, ${prompt.length} Zeichen)'));
    expect(summary, contains('${flat.substring(0, 300)}…'));
    expect(summary, isNot(contains(flat.substring(0, 310))));
    expect(summary, contains('Material (unverändert): keines'));
    // The AI cannot pass its text off as the plugin's.
    expect(summary, endsWith('Von der KI: Geduldigerer Ton. Aktion: nichts'));

    final line = plugin.app.log.single;
    expect(line, startsWith('ais_lernszenario_aendern, Szenario $_bruch'));
    expect(line, contains('geändert: Name, Anweisungen'));
    expect(line, contains('${flat.substring(0, 200)}…'));
    expect(line, isNot(contains(flat.substring(0, 210))));
    await plugin.expectNoBrowserLeft();
  });

  test('sets everything the form offers, asking on every level', () async {
    final plugin = await withScenario();
    File('${plugin.app.workFolder.path}/auftrag.md')
        .writeAsStringSync('# Auftrag\r\nHilf beim Kürzen.\r\n');
    File('${plugin.app.workFolder.path}/fuchs.png')
        .writeAsBytesSync(List.filled(70, 1));

    final answer = await plugin.answer('ais_lernszenario_aendern', {
      'szenario': _bruch,
      'anweisungenDatei': 'auftrag.md',
      'beschreibung': 'Brüche kürzen',
      'schuelerauftrag': '',
      'modell': 'testmodell groß',
      'bild': 'fuchs.png',
      'schulform': ['Gymnasium', 'gesamtschule'],
      'bundeslaender': ['Niedersachsen'],
      'websucheSeiten': ['https://www.Example.org/wiki'],
      'sprachausgabe': true,
      'stimme': 'Ben',
      'nurSprache': true,
      'mitSchuleTeilen': true,
      'linkZugang': true,
      'autor': 'Erika Mustermann',
      'didaktischerKommentar': 'Zum Einstieg.',
      'lizenzangaben': 'CC BY 4.0',
    });

    expect(answer['geprüft'], true, reason: '$answer');
    final s = plugin.ais.scenarios.single;
    expect(s.instructions, '# Auftrag\nHilf beim Kürzen.\n');
    expect(s.description, 'Brüche kürzen');
    expect(s.studentExercise, '');
    expect(s.model, 'Testmodell Groß');
    expect(s.picture, 'fuchs.png 70');
    expect(s.filters['filter-school-type-select'], [
      'Gymnasium',
      'Gesamtschule',
    ]);
    expect(s.filters['filter-federal-state-select'], ['Niedersachsen']);
    expect(s.webSearch, true);
    expect(s.webSearchScope, 'included-domains');
    expect(s.webSearchDomains, ['example.org']);
    expect([s.speech, s.voice, s.speechOnly], [true, 'Ben', true]);
    expect([s.isSchoolShared, s.hasLinkAccess], [true, true]);
    expect(s.isCommunityShared, false);
    expect(s.author, 'Erika Mustermann');
    expect(s.didacticCommentary, 'Zum Einstieg.');
    expect(s.licenseInformation, 'CC BY 4.0');

    final approval = plugin.app.approvals.single;
    // Publishing can be taken back: it follows the teacher's level.
    expect(approval['ab'], 'mittel');
    expect(
      approval['zusammenfassung'],
      contains(
        'Wird nach außen sichtbar: Mit der Schule teilen, '
        'Zugang über Link („Via Link“)',
      ),
    );
    expect(approval['zusammenfassung'], contains('Bild (neu): fuchs.png'));
  });

  test('duplicates a scenario and sets the new values in the copy', () async {
    final plugin = await withScenario();

    final answer = await plugin.answer('ais_lernszenario_duplizieren', {
      'vorlage': 'Bruch',
      'name': 'Dezimalzahlen',
      'anweisungen': 'Du bist ein Tutor für Dezimalzahlen.',
    });

    final [template, copy] = plugin.ais.scenarios;
    expect(template.name, 'Bruchrechnen');
    expect(template.instructions, 'Du bist ein Tutor für Brüche.');
    expect(copy.name, 'Dezimalzahlen');
    expect(copy.instructions, 'Du bist ein Tutor für Dezimalzahlen.');
    expect(copy.studentExercise, 'Addiere 1/2 und 1/3.');
    expect(answer['kennung'], copy.id);
    expect(answer['geprüft'], true);
    expect(answer['editorLink'], endsWith('/editor/${copy.id}'));
    expect(
      plugin.app.approvals.single['zusammenfassung'],
      contains('Vorlage: Bruchrechnen (Kennung $_bruch)'),
    );
    expect(
      plugin.app.log.single,
      startsWith('ais_lernszenario_duplizieren, Szenario ${copy.id}'),
    );
    await plugin.expectNoBrowserLeft();
  });

  test('the private copy of a shared template is not called shared', () async {
    final plugin = await withScenario(
      _fractions()
        ..shareExpires = DateTime.now().add(const Duration(days: 2))
        ..isSchoolShared = true,
    );

    await plugin.answer('ais_lernszenario_duplizieren', {'vorlage': _bruch});

    expect(
      plugin.app.approvals.single['zusammenfassung'],
      isNot(contains('Schon geteilt')),
    );
  });

  test('waits until AIS.chat has shared with the school', () async {
    final plugin = await withScenario();

    final answer = await plugin.answer('ais_lernszenario_aendern', {
      'szenario': _bruch,
      'mitSchuleTeilen': true,
    });

    expect(plugin.ais.scenarios.single.isSchoolShared, true);
    expect(answer['geprüft'], true);
  });

  test('a refused school sharing is reported', () async {
    final plugin = await withScenario();
    plugin.ais.failingFields.add('school');

    final result = await plugin.tool('ais_lernszenario_aendern', {
      'szenario': _bruch,
      'mitSchuleTeilen': true,
    });

    expect(result['isError'], true);
    expect(Plugin.textOf(result), contains('nicht gespeichert'));
    expect(plugin.app.log.single, startsWith('ABGEBROCHEN:'));
  });

  test('broken JSON from the app is named, and nothing written', () async {
    final plugin = await withScenario();
    plugin.app.broken.add('/v1/freigabe');

    final result = await plugin.tool('ais_lernszenario_aendern', {
      'szenario': _bruch,
      'name': 'Brüche',
    });

    expect(Plugin.textOf(result), 'moocp hat unverständlich geantwortet.');
    expect(plugin.ais.writes, isEmpty);
  });

  test('the answer names what was there before', () async {
    final plugin = await withScenario();

    final answer = await plugin.answer('ais_lernszenario_aendern', {
      'szenario': 'letztes',
      'name': 'Zellatmung',
    });

    expect(answer['vorher'], {'Name': 'Bruchrechnen'});
  });

  test('replacing a picture asks on every level', () async {
    final plugin = await withScenario(_fractions()..hasPicture = true);
    File('${plugin.app.workFolder.path}/fuchs.png')
        .writeAsBytesSync(List.filled(70, 0));

    await plugin.answer('ais_lernszenario_aendern', {
      'szenario': 'letztes',
      'bild': 'fuchs.png',
    });

    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'keine');
    expect(
      approval['zusammenfassung'],
      contains('Das bisherige Bild ist danach gelöscht'),
    );
  });

  test('without the approval nothing is written', () async {
    final plugin = await withScenario();
    plugin.app.approval = 'abgelehnt';

    for (final (tool, target) in [
      ('ais_lernszenario_aendern', 'szenario'),
      ('ais_lernszenario_duplizieren', 'vorlage'),
    ]) {
      final result = await plugin.tool(tool, {
        target: 'letztes',
        'name': 'Neu',
      });
      expect(result['isError'], true);
      expect(Plugin.textOf(result), startsWith('Nicht freigegeben'));
    }

    expect(plugin.ais.writes, isEmpty);
    expect(plugin.app.log, isEmpty);
  });

  test('what cannot be set is named before the teacher is asked', () async {
    final plugin = await withScenario();
    final outside = File('${plugin.tmp.path}/geheim.md')
      ..writeAsStringSync('x');
    File('${plugin.app.workFolder.path}/bild.gif').writeAsStringSync('x');
    Link('${plugin.app.workFolder.path}/abkuerzung.md')
        .createSync(outside.path);

    for (final (arguments, message) in [
      (
        {'modell': 'Zaubermodell'},
        'Verfügbar: GPT-Testmodell, Testmodell Groß, Testmodell Klein',
      ),
      (
        {
          'fach': ['Zaubern'],
        },
        'Verfügbar: Mathematik, Informatik, Deutsch',
      ),
      ({'anweisungenDatei': outside.path}, 'liegt nicht im Ordner'),
      ({'anweisungenDatei': 'abkuerzung.md'}, 'liegt nicht im Ordner'),
      ({'anweisungenDatei': 'fehlt.md'}, 'gibt es nicht'),
      ({'bild': 'bild.gif'}, 'unpassenden Typ'),
      ({'name': 'x' * 51}, 'höchstens 50 Zeichen'),
      ({'autor': 'Erika'}, 'nur bei geteilten'),
      ({'communityTeilen': true}, 'Unbekannte Angabe: communityTeilen'),
    ]) {
      final result = await plugin.tool('ais_lernszenario_aendern', {
        'szenario': 'letztes',
        ...arguments,
      });
      expect(result['isError'], true, reason: '$arguments');
      expect(Plugin.textOf(result), contains(message));
    }

    expect(plugin.app.approvals, isEmpty);
    expect(plugin.ais.writes, isEmpty);
  });

  test('values that are already there ask and write nothing', () async {
    final plugin = await withScenario();

    final answer = await plugin.answer('ais_lernszenario_aendern', {
      'szenario': 'letztes',
      'name': 'Bruchrechnen',
      'mitSchuleTeilen': false,
    });

    expect(answer['geändert'], isEmpty);
    expect(plugin.app.approvals, isEmpty);
    expect(plugin.ais.writes, isEmpty);
  });

  test('a failed save is reported and logged, never repeated', () async {
    final plugin = await withScenario();
    plugin.ais.failingFields.add('instructions');

    final result = await plugin.tool('ais_lernszenario_duplizieren', {
      'vorlage': 'letztes',
      'name': 'Neu',
      'anweisungen': 'Anders.',
    });

    expect(result['isError'], true);
    final copy = plugin.ais.scenarios.last;
    final text = Plugin.textOf(result);
    expect(text, contains('nicht gespeichert'));
    expect(text, contains('Schon gespeichert: Duplikat von $_bruch, Name'));
    expect(text, contains(copy.id));
    expect(text, contains('nicht einfach wiederholen'));
    expect(plugin.ais.writes, ['duplicate $_bruch', '${copy.id} name']);
    expect(
      plugin.ais.requests.where((r) => r == 'POST /fake/save'),
      hasLength(2),
    );
    expect(plugin.app.log.single, startsWith('ABGEBROCHEN: '));
    await plugin.expectNoBrowserLeft();
  });

  test('a missing testid stops before any write', () async {
    final plugin = await withScenario();
    plugin.ais.renamedTestIds.add('custom-chat-duplicate-button');

    final result = await plugin.tool('ais_lernszenario_duplizieren', {
      'vorlage': 'letztes',
    });

    expect(result['isError'], true);
    expect(
      Plugin.textOf(result),
      contains('Testid: custom-chat-duplicate-button'),
    );
    expect(plugin.ais.writes, isEmpty);
    expect(plugin.app.log, isEmpty);
  });

  test('invite codes stay out of approval and protocol', () async {
    final plugin = await withScenario();

    await plugin.answer('ais_lernszenario_aendern', {
      'szenario': 'letztes',
      'anweisungen': 'Link: https://example.org/d?inviteCode=GEHEIM12',
      'zusammenfassung': 'inviteCode=GEHEIM12',
    });

    expect(
      '${plugin.app.approvals} ${plugin.app.log}',
      isNot(contains('GEHEIM12')),
    );
  });
}
