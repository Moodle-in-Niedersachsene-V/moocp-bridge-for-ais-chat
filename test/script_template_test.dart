// The script template moocp puts into an activity (`skript_einbauen`, ADR E51 of
// moocp). moocp's schema does not describe `scriptTemplates`, so its loading
// rules (README „Skript-Vorlagen“) are repeated here. The block is then built
// as moocp builds it and run in a real browser, without any network.
import 'dart:convert';
import 'dart:io';

import 'package:ais_bridge/src/browser/browser.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const link =
    'https://app.ais-chat.schule/ua/learning-scenarios/1/dialog?inviteCode=AB12';

Map<String, Object?> pluginJson() =>
    jsonDecode(File('plugin.json').readAsStringSync()) as Map<String, Object?>;

Map<String, Object?> chatTemplate() =>
    (pluginJson()['scriptTemplates'] as List).single as Map<String, Object?>;

/// The values escaped and put in as moocp's `ScriptTemplate.render` does it.
String render(Map<String, String> values) {
  const escape = HtmlEscape(
    HtmlEscapeMode(escapeLtGt: true, escapeQuot: true, escapeApos: true),
  );
  return (chatTemplate()['template'] as String).replaceAllMapped(
    RegExp(r'\{\{([a-z][a-z0-9_]*)\}\}'),
    (m) => escape.convert(values[m[1]] ?? ''),
  );
}

/// The DOM of a page with [block] after [steps] have run.
Future<String> run(String block, String steps) async {
  final directory = await Directory.systemTemp.createTemp('ais-t-');
  addTearDown(() => directory.delete(recursive: true));
  final page = File(p.join(directory.path, 'page.html'));
  await page.writeAsString(
    '<!doctype html><meta charset="utf-8"><body>$block'
    '<script>$steps</script></body>',
  );
  final result = await Process.run(findBrowsers().first, [
    '--headless=new',
    '--disable-gpu',
    '--no-first-run',
    // No name resolves: the frame must not reach the real AIS.chat.
    '--host-resolver-rules=MAP * ~NOTFOUND',
    '--user-data-dir=${p.join(directory.path, 'profile')}',
    '--dump-dom',
    page.uri.toString(),
  ], stdoutEncoding: utf8).timeout(const Duration(seconds: 60));
  expect(result.exitCode, 0, reason: '${result.stderr}');
  // Only what the block built: not the page's own scripts.
  return (result.stdout as String).replaceAll(
    RegExp(r'<(script|style)\b[\s\S]*?</\1>'),
    '',
  );
}

void main() {
  test('plugin.json keeps the rules of moocp for script templates', () {
    final templates = pluginJson()['scriptTemplates'] as List;
    expect(templates.length, lessThanOrEqualTo(5));

    final chat = chatTemplate();
    expect(chat['id'], 'chat');
    expect((chat['name'] as String).length, inInclusiveRange(1, 60));
    expect((chat['description'] as String).length, inInclusiveRange(1, 300));
    expect(chat['servers'], ['app.ais-chat.schule']);
    final placeholders = (chat['placeholders'] as List).cast<Map>();
    expect(
      {for (final h in placeholders) h['name']: h['type']},
      {'titel': 'text', 'link': 'url', 'bild': 'image'},
    );
    expect(
      {for (final h in placeholders) h['name']: h['optional'] == true},
      {'titel': false, 'link': false, 'bild': true},
    );

    final code = chat['template'] as String;
    expect(code.length, lessThanOrEqualTo(100000));
    expect(
      code,
      isNot(
        matches(
          RegExp(
            '[\\x00-\\x08\\x0b\\x0c\\x0e-\\x1f\\x7f-\\x9f\\u200b-\\u200f'
            '\\u202a-\\u202e\\u2060\\u2066-\\u2069\\ufeff]',
          ),
        ),
      ),
    );
    expect(code, isNot(contains('moocp-skript')));
    expect(code, isNot(contains('@@PLUGINFILE@@')));
    // Every placeholder is the whole value of a quoted data attribute.
    final whole = RegExp(r'\sdata-[a-z]+="\{\{([a-z]+)\}\}"');
    expect(
      [for (final m in whole.allMatches(code)) m[1]],
      ['titel', 'link', 'bild'],
    );
    expect('{{'.allMatches(code), hasLength(3));
    // No picture is built in; the neutral symbol stands for it.
    expect(code, isNot(contains('data:image')));
  });

  test('shows a symbol and loads the chat only when it is opened', () async {
    final block = render({'titel': 'Tutor "Bienen" <7b>', 'link': link});

    final closed = await run(block, '');
    final opened = await run(
      block,
      "document.getElementById('aisbot-icon').click()",
    );

    expect(closed, contains('💬'));
    expect(closed, isNot(contains('<img')));
    expect(closed, isNot(contains('src="$link"')));
    expect(opened, contains('src="$link"'));
    expect(opened, contains('<span>Tutor "Bienen" &lt;7b&gt;</span>'));
  });

  test('shows the picture of data-bild once it is given', () async {
    const dataUri = 'data:image/png;base64,iVBORw0KGgo=';
    final block = render({'titel': 'Tutor', 'link': link, 'bild': dataUri});

    final dom = await run(block, '');

    expect(dom, contains('<img alt="" src="$dataUri">'));
    expect(dom, isNot(contains('💬')));
  });

  test('the skill says how to put the chat into an activity', () {
    final skill = File('skills/ais/SKILL.md').readAsStringSync();

    for (final word in [
      '`skript_einbauen`',
      '`ais/chat`',
      '`titel`',
      '`link`',
      '`bild`',
    ]) {
      expect(skill, contains(word));
    }
  });
}
