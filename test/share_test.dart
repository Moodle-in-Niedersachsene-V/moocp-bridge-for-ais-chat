import 'package:test/test.dart';

import 'support/harness.dart';

const _id = '22222222-bbbb-4bbb-8bbb-000000000002';
const _code = 'ABCD2345';

/// Invented data.
Scenario _planets({DateTime? shareExpires}) => Scenario(
  id: _id,
  name: 'Planeten',
  updatedAt: DateTime(2026, 11),
  instructions: 'Du bist ein Tutor für Astronomie.',
  studentExercise: 'Nenne alle Planeten.',
  shareExpires: shareExpires,
);

Future<Plugin> _withScenario([Scenario? scenario]) async {
  final plugin = await Plugin.connected(
    stepTimeout: const Duration(seconds: 8),
  );
  plugin.ais.scenarios.add(scenario ?? _planets());
  return plugin;
}

/// How long the share of the scenario still runs, rounded to minutes.
int _minutesLeft(Plugin plugin) =>
    (plugin.ais.scenarios.single.secondsLeft / 60).round();

void main() {
  test('shares for longer than 30 days with one approval', () async {
    final plugin = await _withScenario();

    final answer = await plugin.answer('ais_teilen', {
      'szenario': 'letztes',
      'tage': 60,
    });

    expect(plugin.ais.writes, ['$_id share 43200 10', '$_id extend 43200']);
    expect(
      answer['schülerLink'],
      '${plugin.ais.address}/ua/learning-scenarios/$_id/dialog'
      '?inviteCode=$_code',
    );
    expect(answer['name'], 'Planeten');
    expect(answer['bis'], matches(r'^\d\d\.\d\d\.\d{4}, \d\d:\d\d Uhr$'));
    expect(answer['editorLink'], endsWith('/editor/$_id'));
    expect(answer['tokenLimit'], '10 %');

    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'mittel');
    expect(approval['titel'], 'Lernszenario teilen');
    final summary = approval['zusammenfassung'] as String;
    expect(summary, contains('Szenario: Planeten (Kennung $_id)'));
    expect(summary, contains('Modell: GPT-Testmodell'));
    expect(summary, contains('Schülerauftrag: Nenne alle Planeten.'));
    expect(
      summary,
      contains('Teilen-Dauer: 60 Tage (Start 30 Tage, Verlängerung 30 Tage)'),
    );
    expect(summary, contains('Token-Limit: 10 %'));

    final line = plugin.app.log.single;
    expect(line, startsWith('ais_teilen, Szenario $_id'));
    expect(line, contains('Start 30 Tage, Verlängerung 30 Tage'));
    expect(line, contains('Teilen: bis '));
    expect(line, isNot(contains(_code)));
    expect(plugin.errorOutput.toString(), isNot(contains(_code)));
    await plugin.expectNoBrowserLeft();
  });

  test('reaches any number of days up to what AIS.chat allows', () async {
    final plugin = await _withScenario();

    await plugin.answer('ais_teilen', {'szenario': _id, 'tage': 125});

    expect(_minutesLeft(plugin), 125 * 1440);
    expect(plugin.ais.writes.first, '$_id share 43200 10');

    final writes = plugin.ais.writes.length;
    final result = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tage': 10,
    });
    expect(result['isError'], true);
    expect(Plugin.textOf(result), contains('100 Tage'));
    final tooLong = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tage': 150,
    });
    expect(Plugin.textOf(tooLong), contains('höchstens 130 Tage'));
    expect(plugin.ais.writes, hasLength(writes));
    expect(plugin.app.approvals, hasLength(1));
  });

  test('shares for the longest AIS.chat allows, exactly 130 days', () async {
    final plugin = await _withScenario();

    await plugin.answer('ais_teilen', {'szenario': _id, 'tage': 130});

    expect(_minutesLeft(plugin), 130 * 1440);
  });

  test('says how much longer a running share can get', () async {
    final plugin = await _withScenario(
      _planets(
        shareExpires: DateTime.now().add(const Duration(days: 40, hours: 1)),
      ),
    );

    final result = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tage': 90,
    });

    expect(result['isError'], true);
    final text = Plugin.textOf(result);
    expect(text, contains('Möglich sind höchstens 89 Tage mehr'));
    expect(text, isNot(contains('weniger als 100 Tage')));
    expect(plugin.ais.writes, isEmpty);
    await plugin.answer('ais_teilen', {'szenario': _id, 'tage': 89});
    expect(_minutesLeft(plugin), 129 * 1440 + 60);
  });

  test('only extends a scenario that is shared already', () async {
    final plugin = await _withScenario(
      _planets(shareExpires: DateTime.now().add(const Duration(days: 2))),
    );

    final answer = await plugin.answer('ais_teilen', {
      'szenario': _id,
      'tage': 4,
    });

    // Shortest first.
    expect(plugin.ais.writes, ['$_id extend 1440', '$_id extend 4320']);
    expect(_minutesLeft(plugin), 6 * 1440);
    expect(answer['schülerLink'], endsWith('?inviteCode=$_code'));
    expect(answer['dauer'], 'verlängert um 4 Tage');
    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'mittel');
    expect(approval['titel'], 'Teilen verlängern');
    expect(approval['zusammenfassung'], contains('Verlängern um: 4 Tage'));
  });

  test('extends a share that has just expired', () async {
    final plugin = await _withScenario(
      _planets(
        shareExpires: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    );

    await plugin.answer('ais_teilen', {'szenario': _id, 'minuten': 7});

    expect(plugin.ais.writes, ['$_id extend 10']);
  });

  test('takes minutes and rounds up to what AIS.chat offers', () async {
    final plugin = await _withScenario();

    final answer = await plugin.answer('ais_teilen', {
      'szenario': _id,
      'minuten': 7,
    });

    expect(plugin.ais.writes, ['$_id share 30 10']);
    expect(answer['hinweis'], contains('gewählt: 30 Minuten'));
  });

  test('rounds the token limit up and says so', () async {
    final plugin = await _withScenario();

    final answer = await plugin.answer('ais_teilen', {
      'szenario': _id,
      'tage': 1,
      'tokenLimit': 20,
    });

    expect(plugin.ais.writes, ['$_id share 1440 25']);
    expect(answer['tokenLimit'], '25 %');
    expect(answer['hinweis'], contains('gewünscht 20 %, gewählt 25 %'));
    expect(
      plugin.app.approvals.single['zusammenfassung'],
      contains('Token-Limit: 25 %'),
    );
  });

  test('takes the rest of the budget if no higher value is left', () async {
    final plugin = await _withScenario();
    plugin.ais.usedBudgetPercent = 70;

    final answer = await plugin.answer('ais_teilen', {
      'szenario': _id,
      'tage': 1,
      'tokenLimit': 40,
    });

    expect(plugin.ais.writes, ['$_id share 1440 -1']);
    expect(answer['tokenLimit'], '30 % (Maximum)');
    expect(
      answer['hinweis'],
      'Token-Limit: gewünscht 40 %, so viel Guthaben ist nicht mehr frei; '
      'gewählt: 30 % (Maximum).',
    );
  });

  test('says nothing about rounding if the wish is met', () async {
    final plugin = await _withScenario();

    final answer = await plugin.answer('ais_teilen', {
      'szenario': _id,
      'tage': 1,
      'tokenLimit': 100,
    });

    expect(answer['tokenLimit'], '100 % (Maximum)');
    expect(answer, isNot(contains('hinweis')));
  });

  /// Shared for two more days with a token limit of 10 %.
  Future<Plugin> shared() => _withScenario(
    _planets(shareExpires: DateTime.now().add(const Duration(days: 2))),
  );

  test('raises the token limit of a running share after an approval', () async {
    final plugin = await shared();

    final answer = await plugin.answer('ais_teilen', {
      'szenario': _id,
      'tokenLimit': 20,
    });

    expect(plugin.ais.writes, ['$_id adjust 25']);
    expect(answer['tokenLimit'], '25 %');
    expect(answer['hinweis'], contains('gewünscht 20 %, gewählt 25 %'));
    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'mittel');
    expect(approval['titel'], 'Token-Limit erhöhen');
    expect(
      approval['zusammenfassung'],
      contains('Token-Limit (neu): 25 % (bisher 10 %)'),
    );
    expect(plugin.app.log.single, contains('Token-Limit 25 %'));
    await plugin.expectNoBrowserLeft();
  });

  test('extends and raises the token limit with one approval', () async {
    final plugin = await shared();

    await plugin.answer('ais_teilen', {
      'szenario': _id,
      'tage': 1,
      'tokenLimit': 100,
    });

    expect(plugin.ais.writes, ['$_id adjust -1', '$_id extend 1440']);
    expect(plugin.app.approvals, hasLength(1));
  });

  test('a token limit is never lowered', () async {
    final plugin = await shared();

    final result = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tokenLimit': 5,
    });

    expect(Plugin.textOf(result), contains('nur erhöhen'));
    expect(plugin.ais.writes, isEmpty);
    expect(plugin.app.approvals, isEmpty);
  });

  test('says so if no higher token limit is left', () async {
    final plugin = await shared();
    plugin.ais.usedBudgetPercent = 92;

    final result = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tokenLimit': 25,
    });

    expect(Plugin.textOf(result), contains('kein höheres'));
    expect(plugin.app.approvals, isEmpty);
  });

  test('says so if AIS.chat does not let it be shared', () async {
    final plugin = await _withScenario();
    plugin.ais.sharingLocked = true;

    final result = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tage': 1,
    });

    expect(Plugin.textOf(result), contains('nicht zu'));
    expect(plugin.app.approvals, isEmpty);
  });

  test('a failed extension is not repeated and tells how far it got', () async {
    final plugin = await _withScenario();
    plugin.ais.extensionsBeforeFailure = 1;

    final result = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tage': 90,
    });

    expect(result['isError'], true);
    final text = Plugin.textOf(result);
    expect(text, contains('Start 30 Tage, Verlängerung 30 Tage'));
    expect(text, contains('Bestätigt geteilt bis '));
    expect(text, contains('Es fehlen noch: Verlängerung 30 Tage.'));
    expect(text, isNot(contains(_code)));
    expect(
      plugin.ais.requests.where((r) => r == 'POST /fake/extend'),
      hasLength(2),
    );
    expect(plugin.app.log.single, startsWith('ABGEBROCHEN: ais_teilen'));
    expect(plugin.app.log.single, contains('Teilen: bis '));
    await plugin.expectNoBrowserLeft();
  });

  test('stops at once if the extension dialog has changed', () async {
    final plugin = await _withScenario();
    plugin.ais.renamedTestIds.add('add-additional-time-confirm-button');

    final result = await plugin.tool('ais_teilen', {
      'szenario': _id,
      'tage': 60,
    });

    final text = Plugin.textOf(result);
    expect(text, contains('AIS.chat hat sich geändert'));
    expect(text, contains('add-additional-time-confirm-button'));
    expect(text, contains('Es fehlen noch: Verlängerung 30 Tage.'));
    expect(plugin.ais.writes, ['$_id share 43200 10']);
    expect(plugin.app.states.last['zustand'], 'problem');
  });

  test('stops a share after an approval', () async {
    final plugin = await _withScenario(
      _planets(shareExpires: DateTime.now().add(const Duration(days: 2))),
    );

    final answer = await plugin.answer('ais_teilen_beenden', {
      'szenario': 'Planeten',
    });

    expect(answer['teilen'], 'beendet');
    expect(plugin.ais.writes, ['$_id unshare']);
    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'keine');
    expect(approval['titel'], 'Teilen beenden');
    expect(approval['zusammenfassung'], contains('geteilt, noch'));
    expect(
      plugin.app.log.single,
      startsWith('ais_teilen_beenden, Szenario $_id'),
    );
    expect(plugin.app.log.single, contains('Teilen: beendet'));

    final again = await plugin.tool('ais_teilen_beenden', {'szenario': _id});
    expect(Plugin.textOf(again), contains('ist nicht geteilt'));
    await plugin.expectNoBrowserLeft();
  });

  test('without the approval nothing is shared or stopped', () async {
    final plugin = await _withScenario();
    plugin.app.approval = 'abgelehnt';

    final share = await plugin.tool('ais_teilen', {'szenario': _id, 'tage': 1});
    expect(Plugin.textOf(share), startsWith('Nicht freigegeben'));
    plugin.ais.scenarios.single.shareExpires = DateTime.now().add(
      const Duration(days: 1),
    );
    final stop = await plugin.tool('ais_teilen_beenden', {'szenario': _id});
    expect(Plugin.textOf(stop), startsWith('Nicht freigegeben'));

    expect(plugin.ais.writes, isEmpty);
    expect(plugin.app.log, isEmpty);
  });
}
