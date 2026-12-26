import 'dart:convert';
import 'dart:io';

import 'package:ais_bridge/src/version.dart';
import 'package:test/test.dart';

import 'support/harness.dart';

void main() {
  test('introduces itself and reports the state', () async {
    final plugin = await Plugin.start();

    final initialized = await plugin.initialize();

    expect(initialized['serverInfo'], {
      'name': 'ais',
      'version': pluginVersion,
    });
    await until(() => plugin.app.states.isNotEmpty, 'no state reported');
    expect(plugin.app.states.single, {
      'zustand': 'hinweis',
      'text': 'Nicht bei AIS.chat angemeldet.',
    });
  });

  test('rejects requests without the key', () async {
    final plugin = await Plugin.connected();

    final result = await plugin.rpc('tools/list', {}, key: 'falsch');

    expect(result['_status'], anyOf(401, 403));
  });

  test('refuses a test address that is not on this machine', () async {
    final result = await Process.run(
      Platform.resolvedExecutable,
      [await compiledPlugin(), '--port', '47999'],
      environment: {
        'MOOCP_PLUGIN_SCHLUESSEL': testKey,
        'AIS_TEST_URL': 'https://elsewhere.example',
      },
    );

    expect(result.exitCode, 2);
  });

  test('plugin.json matches the program', () {
    final json = jsonDecode(File('plugin.json').readAsStringSync()) as Map;

    expect(json['version'], pluginVersion);
    expect(json['apiVersion'], 3);
    expect(json['shortName'], 'ais');
    expect(json['tools'], true);
    // moocp limits the publisher line to 100 characters.
    expect((json['publisher'] as String).length, lessThanOrEqualTo(100));
    expect(
      {for (final a in json['actions'] as List) (a as Map)['id']: a['forAi']},
      {
        'anmelden': true,
        'abmelden': null,
        'portal': null,
        'aufrechterhalten': null,
      },
    );
  });

  test('the skill knows every tool the AI is offered', () async {
    final plugin = await Plugin.connected();
    final json = jsonDecode(File('plugin.json').readAsStringSync()) as Map;
    final listed = await plugin.rpc('tools/list', {});
    final offered = [
      for (final tool in listed['tools'] as List) (tool as Map)['name'],
      // moocp makes a tool of every action for the AI.
      for (final action in json['actions'] as List)
        if ((action as Map)['forAi'] == true)
          '${json['shortName']}_${action['id']}',
    ];

    expect(json['skills'], ['ais']);
    final skill = File('skills/ais/SKILL.md').readAsStringSync();
    expect(skill, startsWith('---\nname: ais\n'));
    for (final name in offered) {
      expect(skill, contains('`$name`'));
    }
  });
}
