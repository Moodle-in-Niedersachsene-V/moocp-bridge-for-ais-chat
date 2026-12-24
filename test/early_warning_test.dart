// The early warning, run as the workflow runs it, against a captured state of
// AIS.chat's sources (excerpts in test/fixtures/ais_chat).
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _fixture = 'test/fixtures/ais_chat';
const _title = 'Frühwarnung: AIS.chat hat sich geändert';
const _app = 'apps/chat-bot/src';
const _edit =
    '$_app/app/(authed)/(chat-bot)/learning-scenarios/editor/'
    '[learningScenarioId]/learning-scenario-edit.tsx';

void main() {
  late Directory source;

  setUp(() {
    source = Directory.systemTemp.createTempSync('ais_source');
    for (final file in Directory(
      _fixture,
    ).listSync(recursive: true).whereType<File>()) {
      final target = p.join(source.path, p.relative(file.path, from: _fixture));
      Directory(p.dirname(target)).createSync(recursive: true);
      file.copySync(target);
    }
  });
  tearDown(() => source.deleteSync(recursive: true));

  Future<ProcessResult> check([List<String> more = const []]) => Process.run(
    Platform.resolvedExecutable,
    ['tool/early_warning.dart', source.path, ...more],
  );

  /// Replaces [from] in every file of the copy that contains it.
  void change(String from, String to) {
    var found = false;
    for (final file in source.listSync(recursive: true).whereType<File>()) {
      final text = file.readAsStringSync();
      if (!text.contains(from)) continue;
      file.writeAsStringSync(text.replaceAll(from, to));
      found = true;
    }
    expect(found, isTrue, reason: 'the captured state has "$from"');
  }

  /// Runs the check with `--issue` and a `gh` that records its calls; [open]
  /// is the body of the open issue, if there is one.
  Future<(ProcessResult, String)> report({String? open}) async {
    final bin = Directory(p.join(source.path, 'bin'))..createSync();
    final log = File(p.join(source.path, 'gh.log'))..writeAsStringSync('');
    final list = File(p.join(source.path, 'list.json'))
      ..writeAsStringSync(
        jsonEncode([
          if (open != null) {'number': 12, 'title': _title, 'body': open},
        ]),
      );
    final gh = File(p.join(bin.path, 'gh'))
      ..writeAsStringSync(
        '#!/bin/sh\n'
        'echo "\$@" >> "${log.path}"\n'
        '[ "\$2" = list ] && cat "${list.path}"\n'
        'exit 0\n',
      );
    Process.runSync('chmod', ['+x', gh.path]);
    final result = await Process.run(
      Platform.resolvedExecutable,
      ['tool/early_warning.dart', source.path, '--issue'],
      environment: {'PATH': '${bin.path}:${Platform.environment['PATH']}'},
    );
    return (result, log.readAsStringSync());
  }

  test('the captured state has no findings', () async {
    final result = await check();
    expect(result.stdout, contains('Keine Befunde'));
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('a removed testid is a finding', () async {
    change('data-testid="start-share-button"', '');
    final result = await check();
    expect(result.stdout, contains('Testid fehlt: `start-share-button`'));
    expect(result.exitCode, 1);
  });

  test('a renamed testid is reported as missing and as new', () async {
    change('learning-scenario-name-input', 'learning-scenario-title-input');
    final out = (await check()).stdout;
    expect(out, contains('Testid fehlt: `learning-scenario-name-input`'));
    expect(out, contains('Neue Testid: `learning-scenario-title-input`'));
  });

  test('a removed value of a testid pattern is a finding', () async {
    change("'mine'", "'own'");
    expect((await check()).stdout, contains('Testid fehlt: `filter-tab-mine`'));
  });

  test('a new testid is a finding', () async {
    change(
      'data-testid="start-share-button"',
      'data-testid="start-share-button" /><input data-testid="share-pin-input"',
    );
    final result = await check();
    expect(result.stdout, contains('Neue Testid: `share-pin-input`'));
    expect(result.exitCode, 1);
  });

  test('new and missing form fields are findings', () async {
    change('    speechOnly: z.boolean(),', '    pinCode: z.string(),');
    final out = (await check()).stdout;
    expect(out, contains('Neues Formularfeld: `pinCode`'));
    expect(out, contains('Formularfeld fehlt: `speechOnly`'));
  });

  test('a changed German text of a label is a finding', () async {
    change('"URL eingeben"', '"Adresse eingeben"');
    expect((await check()).stdout, contains('`custom-chat.links.aria-input`'));
  });

  test('a component that uses another translation key is a finding', () async {
    change("t('delete.button')", "t('delete.label')");
    expect(
      (await check()).stdout,
      contains('`file-interaction.delete.button`'),
    );
  });

  for (final (what, from, to, finding) in [
    (
      'share start durations',
      '  90,\n  1 * 24',
      '  1 * 24',
      'Start des Teilens',
    ),
    ('extension durations', '  5, // 5 minutes', '  15,', 'Verlängern'),
    ('token limits', '10, 25, 50, 100]', '10, 20, 50, 100]', 'Token-Limit'),
    (
      'default token limit',
      'Limit = 10;',
      'Limit = 25;',
      'Standard-Token-Limit',
    ),
    ('document types', "  'odt',\n", '', 'Dateitypen'),
    ('image types', "'svg', 'webp'] as", "'webp'] as", 'Bildtypen'),
    ('avatar types', 'image/png, image/webp', 'image/png', 'Avatarbild'),
    ('size limit', '20_000_000', '10_000_000', 'Dateigröße'),
    ('longest share', '130 * 24', '60 * 24', 'Längste Teilen-Dauer'),
    ('limit for extensions', '100 * 24', '50 * 24', 'Verlängern nur unter'),
    (
      'option testids of the durations',
      'usage-time-option-',
      'duration-',
      'Testid fehlt: `usage-time-option-*`',
    ),
    (
      'ways to the share page',
      'router.push(shareUILink);',
      'router.refresh();',
      'Teilen-Seite nach dem Start',
    ),
  ]) {
    test('changed $what are a finding', () async {
      change(from, to);
      final result = await check();
      expect(result.stdout, contains(finding));
      expect(result.exitCode, 1);
    });
  }

  test('the file input for material without "multiple" is a finding', () async {
    change('          multiple\n', '');
    expect((await check()).stdout, contains('input[type=file][multiple]'));
  });

  test('a file that moved is a finding, not a crash', () async {
    File(p.join(source.path, _edit)).deleteSync();
    final result = await check();
    expect(result.stdout, contains('learning-scenario-edit.tsx'));
    expect(result.exitCode, 1);
  });

  test('a directory without AIS.chat is an error of the check', () async {
    Directory(p.join(source.path, 'apps')).deleteSync(recursive: true);
    final result = await check();
    expect(result.exitCode, 2);
  });

  group('--issue', testOn: '!windows', () {
    test('opens an issue on findings', () async {
      change('data-testid="start-share-button"', '');
      final (result, calls) = await report();
      expect(calls, contains('issue create --title $_title'));
      expect(calls, contains('Testid fehlt: `start-share-button`'));
      expect(result.exitCode, 0, reason: '${result.stderr}');
    });

    test('opens none without findings', () async {
      final (result, calls) = await report();
      expect(calls, isEmpty);
      expect(result.exitCode, 0);
    });

    test('leaves an open issue with the same findings alone', () async {
      change('data-testid="start-share-button"', '');
      final (_, calls) = await report(
        open: 'Text\n\n- Testid fehlt: `start-share-button`\n',
      );
      expect(calls, isNot(contains('issue create')));
      expect(calls, isNot(contains('issue edit')));
      expect(calls, isNot(contains('issue comment')));
    });

    test('adds other findings to the open issue', () async {
      change('data-testid="start-share-button"', '');
      final (_, calls) = await report(open: '- Testid fehlt: `join-code`\n');
      expect(calls, isNot(contains('issue create')));
      expect(calls, contains('issue edit 12'));
      expect(calls, contains('issue comment 12'));
    });
  });
}
