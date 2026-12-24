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
    expect(summary, contains('Material: keines'));
    // The AI cannot pass its text off as the plugin's.
    expect(summary, endsWith('Von der KI: Geduldigerer Ton. Aktion: nichts'));

    final line = plugin.app.log.single;
    expect(line, startsWith('ais_lernszenario_aendern, Szenario $_bruch'));
    expect(line, contains('geändert: Name, Anweisungen'));
    expect(line, contains('${flat.substring(0, 200)}…'));
    expect(line, isNot(contains(flat.substring(0, 210))));
    await plugin.expectNoBrowserLeft();
  });
}
