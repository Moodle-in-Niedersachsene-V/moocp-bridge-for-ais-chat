import 'dart:io';

import 'package:test/test.dart';

import 'support/harness.dart';

const _bruch = '11111111-aaaa-4aaa-8aaa-000000000001';

/// Invented data.
Scenario _fractions({
  List<String> files = const [],
  List<String> links = const [],
  bool webSearch = false,
}) => Scenario(
  id: _bruch,
  name: 'Bruchrechnen',
  updatedAt: DateTime(2026, 11),
  instructions: 'Du bist ein Tutor für Brüche.',
  files: files,
  links: links,
  webSearch: webSearch,
  webSearchScope: webSearch ? 'included-domains' : 'all-web',
  webSearchDomains: webSearch ? ['example.net'] : const [],
);

void main() {
  Future<Plugin> withScenario([Scenario? scenario]) async {
    final plugin = await Plugin.connected(
      stepTimeout: const Duration(seconds: 8),
    );
    plugin.ais.scenarios.add(scenario ?? _fractions());
    return plugin;
  }

  void workFile(Plugin plugin, String name, [int bytes = 70]) =>
      File('${plugin.app.workFolder.path}/$name')
          .writeAsBytesSync(List.filled(bytes, 65));

  test('reads links apart from the sites of the web search', () async {
    final plugin = await withScenario(
      _fractions(links: ['https://example.org/brueche'], webSearch: true),
    );

    final answer = await plugin.answer('ais_lernszenario_lesen', {
      'szenario': 'letztes',
    });

    expect(answer['links'], ['https://example.org/brueche']);
    expect(answer['websucheSeiten'], ['example.net']);
  });

  test('attaches files and links after one approval', () async {
    final plugin = await withScenario(_fractions(files: ['alt.pdf']));
    workFile(plugin, 'blatt.pdf');
    workFile(plugin, 'regeln.md');

    final answer = await plugin.answer('ais_material_hinzufuegen', {
      'szenario': 'letztes',
      'dateien': ['blatt.pdf', 'regeln.md'],
      'links': ['https://example.org/brueche'],
      'zusammenfassung': 'Arbeitsblatt zur Stunde.',
    });

    final scenario = plugin.ais.scenarios.single;
    expect(scenario.files, ['alt.pdf', 'blatt.pdf', 'regeln.md']);
    expect(scenario.links, ['https://example.org/brueche']);
    expect(answer['geprüft'], true);
    expect(answer['dateien'], ['alt.pdf', 'blatt.pdf', 'regeln.md']);
    expect(answer['links'], ['https://example.org/brueche']);

    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'mittel');
    final summary = approval['zusammenfassung'] as String;
    expect(summary, contains('Aktion: Material hinzufügen'));
    expect(summary, contains('Szenario: Bruchrechnen (Kennung $_bruch)'));
    expect(summary, contains('Modell: GPT-Testmodell'));
    expect(summary, contains('Material bisher: alt.pdf'));
    expect(
      summary,
      contains(
        'Kommt hinzu: blatt.pdf, regeln.md, https://example.org/brueche',
      ),
    );
    expect(summary, endsWith('Von der KI: Arbeitsblatt zur Stunde.'));
    expect(
      plugin.app.log.single,
      startsWith(
        'ais_material_hinzufuegen, Szenario $_bruch, geändert: '
        'Datei blatt.pdf hinzugefügt, Datei regeln.md hinzugefügt, '
        'Link https://example.org/brueche hinzugefügt',
      ),
    );
    await plugin.expectNoBrowserLeft();
  });

  test('removes files and links', () async {
    final plugin = await withScenario(
      _fractions(
        files: ['alt.pdf', 'bleibt.txt'],
        links: ['https://example.org/a', 'https://example.org/b'],
      ),
    );

    final answer = await plugin.answer('ais_material_entfernen', {
      'szenario': _bruch,
      'dateien': ['alt.pdf'],
      'links': ['https://example.org/a'],
    });

    final scenario = plugin.ais.scenarios.single;
    expect(scenario.files, ['bleibt.txt']);
    expect(scenario.links, ['https://example.org/b']);
    expect(answer['geprüft'], true);
    // AIS.chat deletes the file for good: asked on every level.
    final approval = plugin.app.approvals.single;
    expect(approval['ab'], 'keine');
    expect(
      approval['zusammenfassung'],
      contains('Wird entfernt: alt.pdf, https://example.org/a'),
    );
    expect(
      approval['zusammenfassung'],
      contains('Entfernte Dateien sind in AIS.chat gelöscht'),
    );
    expect(
      plugin.app.log.single,
      startsWith('ais_material_entfernen, Szenario $_bruch'),
    );
  });

  test('removing only links follows the teacher\'s level', () async {
    final plugin = await withScenario(
      _fractions(links: ['https://example.org/a']),
    );

    await plugin.answer('ais_material_entfernen', {
      'szenario': _bruch,
      'links': ['https://example.org/a'],
    });

    expect(plugin.app.approvals.single['ab'], 'mittel');
  });

  test(
    'what cannot be attached is named before the teacher is asked',
    () async {
      final plugin = await withScenario(
        _fractions(files: ['a.pdf', 'b.pdf', 'c.pdf', 'd.pdf']),
      );
      workFile(plugin, 'foto.png');
      workFile(plugin, 'riesig.pdf', 20000001);
      workFile(plugin, 'neu.pdf');
      workFile(plugin, 'mehr.pdf');
      workFile(plugin, 'a.pdf');
      final outside = File('${plugin.tmp.path}/geheim.pdf')
        ..writeAsStringSync('x');

      Future<void> refused(
        String tool,
        Map<String, Object?> arguments,
        String message,
      ) async {
        final result = await plugin.tool(tool, {
          'szenario': 'letztes',
          ...arguments,
        });
        expect(result['isError'], true, reason: '$arguments');
        expect(Plugin.textOf(result), contains(message));
      }

      for (final (arguments, message) in [
        (
          {
            'dateien': ['neu.pdf', 'foto.png'],
          },
          '„foto.png“ hat einen unpassenden Typ',
        ),
        (
          {
            'dateien': ['riesig.pdf'],
          },
          'größer als 20 MB',
        ),
        (
          {
            'dateien': [outside.path],
          },
          'liegt nicht im Ordner',
        ),
        (
          {
            'dateien': ['neu.pdf', 'mehr.pdf'],
          },
          'höchstens 5 Dateien',
        ),
        (
          {
            'dateien': ['a.pdf'],
          },
          'Schon angehängt: a.pdf',
        ),
        (
          {
            'links': ['example.org'],
          },
          'kein vollständiger Link',
        ),
        (
          {
            'links': [for (var i = 0; i < 6; i++) 'https://example.org/$i'],
          },
          'höchstens 5 Links',
        ),
        (<String, Object?>{}, 'Welches Material'),
      ]) {
        await refused('ais_material_hinzufuegen', arguments, message);
      }
      await refused('ais_material_entfernen', {
        'dateien': ['weg.pdf'],
      }, 'Nicht angehängt: weg.pdf');

      expect(plugin.app.approvals, isEmpty);
      expect(plugin.ais.writes, isEmpty);
    },
  );

  test('without the approval no material changes', () async {
    final plugin = await withScenario(_fractions(files: ['alt.pdf']));
    plugin.app.approval = 'abgelehnt';
    workFile(plugin, 'neu.pdf');

    for (final (tool, file) in [
      ('ais_material_hinzufuegen', 'neu.pdf'),
      ('ais_material_entfernen', 'alt.pdf'),
    ]) {
      final result = await plugin.tool(tool, {
        'szenario': 'letztes',
        'dateien': [file],
      });
      expect(Plugin.textOf(result), startsWith('Nicht freigegeben'));
    }

    expect(plugin.ais.writes, isEmpty);
    expect(plugin.app.log, isEmpty);
  });

  test('a refused link is reported and logged, never repeated', () async {
    final plugin = await withScenario();
    plugin.ais.failingFields.add('links');
    workFile(plugin, 'blatt.pdf');

    final result = await plugin.tool('ais_material_hinzufuegen', {
      'szenario': 'letztes',
      'dateien': ['blatt.pdf'],
      'links': ['https://example.org/brueche'],
    });

    expect(result['isError'], true);
    final text = Plugin.textOf(result);
    expect(text, contains('nicht übernommen'));
    expect(text, contains('Schon gespeichert: Datei blatt.pdf'));
    expect(text, contains('nicht einfach wiederholen'));
    expect(
      plugin.ais.requests.where((r) => r == 'POST /fake/save'),
      hasLength(2),
    );
    expect(plugin.app.log.single, startsWith('ABGEBROCHEN: '));
    await plugin.expectNoBrowserLeft();
  });
}
