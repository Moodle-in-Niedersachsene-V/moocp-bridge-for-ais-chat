// Early warning: checks the sources of FWU-DE/ais-chat for what
// the plugin relies on. Exit code 0: nothing found, 1: findings, 2: the check
// could not run.
//
//   dart tool/early_warning.dart <ais-chat checkout> [--issue]
import 'dart:convert';
import 'dart:io';

import 'package:ais_bridge/src/ais_limits.dart';
import 'package:ais_bridge/src/testids.dart';

import 'ais_chat_baseline.dart';

const _app = 'apps/chat-bot/src';
const _scenarios = '$_app/app/(authed)/(chat-bot)/learning-scenarios';
const _customChat = '$_app/components/custom-chat';
const _overview = '$_app/components/entity-overview';
const _ui = 'packages/ui/src/components';

/// The values behind `filter-tab-*`.
const _overviewFilter = 'packages/shared/src/overview-filter.ts';
const _messages = 'apps/chat-bot/messages/de.json';
const _edit =
    '$_scenarios/editor/[learningScenarioId]/learning-scenario-edit.tsx';
const _limits =
    '$_customChat/share-with-learners/'
    'custom-chat-share-with-learners-limit-params.ts';
const _const = '$_app/const.ts';
const _inputLimits = '$_app/configuration-text-inputs/const.ts';
const _imageUpload = '$_customChat/custom-chat-image-upload.tsx';
const _shareConst = 'packages/shared/src/sharing/const.ts';
const _share = '$_customChat/share-with-learners';

/// Where new testids matter. Testids in use may also sit in [_generic].
const _own = [_scenarios, _customChat, _overview];
const _generic = ['$_app/components/common', _ui];

/// Structure around the testids that page control relies on.
const _anchors = [
  ('$_overview/entity-overview.tsx', r'aria-busy=', 'Liste mit `aria-busy`'),
  ('$_ui/filter-tabs.tsx', r'aria-pressed=', 'Reiter mit `aria-pressed`'),
  (
    _imageUpload,
    r'type="file"\s+accept="image/',
    'Bild: `input[type=file][accept^="image"]`',
  ),
  (
    '$_customChat/files-and-links/file-drop-area.tsx',
    r'type="file"[^>]*?(?:=>[^>]*?)*\smultiple\s',
    'Material: `input[type=file][multiple]`',
  ),
  (
    '$_customChat/files-and-links/file-upload-table.tsx',
    r'<span[^>]*title=\{fileName\}',
    'Dateiname als `span[title]`',
  ),
  (
    '$_customChat/files-and-links/custom-chat-links.tsx',
    r'href=\{link\.link\}',
    'Link als `a[href]`',
  ),
  (
    '$_scenarios/_components/count-down.tsx',
    r': \$\{formatDuration\(',
    'Restzeit im `aria-label` des Countdowns',
  ),
  (
    '$_ui/multiple-select-dropdown.tsx',
    r'<li[^>]*>\s*<DropdownMenuCheckboxItem',
    'Filteroptionen als `li [role=menuitemcheckbox]`',
  ),
  (
    '$_customChat/files-and-links/custom-chat-files-and-links.tsx',
    r'<CardContent>\s*<CustomChatLinks\b',
    'Links in eigener Karte',
  ),
  (
    '$_ui/card.tsx',
    r'data-slot="card-content"',
    'Karteninhalt mit `data-slot="card-content"`',
  ),
  (
    '$_ui/chip.tsx',
    r'href=\{href\}[\s\S]*<button\b',
    'Entfernen-Knopf neben dem Link',
  ),
  (
    '$_customChat/custom-chat-share-section.tsx',
    r'id="share-settings"\s+aria-busy=',
    'Teilen-Bereich `#share-settings` mit `aria-busy`',
  ),
  (
    '$_share/custom-chat-adjust-token-limit-dialog.tsx',
    r'<DialogContent>[\s\S]*<TokenPointsLimitSelect[\s\S]*'
        r"handleAdjustTokenLimit\(\)[\s\S]*t\('button-save'\)[\s\S]*"
        r'</DialogContent>',
    'Token-Limit-Dialog: letzter Knopf speichert',
  ),
  (
    '$_share/custom-chat-adjust-token-limit-dialog.tsx',
    r'if \(result\.success[^{]*\{[^}]*setOpen\(false\)',
    'Token-Limit-Dialog schließt bei Erfolg',
  ),
  (
    '$_customChat/web-search/web-search-scope-options.tsx',
    r'value="all-web"[\s\S]*value="included-domains"',
    'Umfang der Websuche als Radio mit `value`',
  ),
  (
    '$_customChat/web-search/web-search-edit-view.tsx',
    r'<Switch\b',
    'Websuche als `role="switch"`',
  ),
  (
    '$_customChat/speech/speech-edit-view.tsx',
    r'<Switch\b[\s\S]*<SelectItem\b',
    'Sprachausgabe als `role="switch"`, Stimmen als `role="option"`',
  ),
  (
    '$_customChat/custom-chat-model-select.tsx',
    r'<SelectItem\b',
    'Modelle als `role="option"`',
  ),
  (
    '$_customChat/custom-chat-avatar-crop-modal.tsx',
    r'role="dialog"[\s\S]*onClick=\{onClose\}[\s\S]*onClick=\{handleCropConfirm\}',
    'Zuschneide-Dialog: letzter Knopf lädt hoch',
  ),
  (
    '$_ui/chip.tsx',
    r'aria-label=\{ariaDeleteLabel\}',
    'Entfernen-Knopf einer Webseite mit `aria-label`',
  ),
  (
    '$_app/components/common/checkbox-with-info.tsx',
    r'aria-label=\{label\}',
    'Ankreuzfeld „Via Link“ mit `aria-label`',
  ),
  (
    '$_scenarios/editor/[learningScenarioId]/share/page.tsx',
    r'',
    'Teilen-Seite',
  ),
  (
    '$_share/custom-chat-share-with-learners.tsx',
    r'toast\.success[^\n]*\n\s*router\.push\(shareUILink\)',
    'Teilen-Seite nach dem Start',
  ),
  (
    '$_share/custom-chat-extend-share-expiration-dialog.tsx',
    r'<DialogContent>[\s\S]*<TimeLimitSelect[\s\S]*</DialogContent>',
    'Dauer-Auswahl im Verlängern-Dialog',
  ),
  (
    '$_share/custom-chat-extend-share-expiration-dialog.tsx',
    r'if \(result\.success[^{]*\{[^}]*setOpen\(false\)',
    'Verlängern-Dialog schließt bei Erfolg',
  ),
  (
    '$_share/custom-chat-stop-share-button.tsx',
    r'if \(result\.success\) \{[^}]*setOpen\(false\)',
    'Beenden-Dialog schließt bei Erfolg',
  ),
  // The direct way to the teacher's login portal (lib/src/portal.dart).
  (
    '$_app/proxy.ts',
    r"pathname === '/login'[\s\S]*get\('vidis_idp_hint'\)"
        r"[\s\S]*pathname = '/api/auth/vidis-signin'",
    '`/login?vidis_idp_hint=` führt zu VIDIS',
  ),
  (
    '$_app/app/api/auth/vidis-signin/route.ts',
    r"signIn\('vidis'[^;]*\{ vidis_idp_hint \}\)",
    '`vidis_idp_hint` wird an VIDIS durchgereicht',
  ),
  (
    '$_app/app/(unauth)/ua/learning-scenarios/[learningScenarioId]/dialog/'
        'page.tsx',
    r'',
    'Schüler-Seite',
  ),
];

void main(List<String> args) {
  final root = args.first;
  if (!File('$root/$_messages').existsSync()) {
    stderr.writeln(
      'Kein Quelltext von AIS.chat unter $root ($_messages fehlt).',
    );
    exitCode = 2;
    return;
  }
  final findings = [
    ..._testIds(root),
    ..._formFields(root),
    ..._labels(root),
    ..._values(root),
    ..._structure(root),
  ];
  if (findings.isEmpty) {
    stdout.writeln('Keine Befunde.');
    return;
  }
  final list = findings.map((f) => '- $f').join('\n');
  stdout.writeln(list);
  if (args.contains('--issue')) {
    _report(list);
  } else {
    exitCode = 1;
  }
}

const _title = 'Frühwarnung: AIS.chat hat sich geändert';

/// Opens an issue in this repository, or brings the open one up to date if the
/// findings differ. Needs `gh` with a token.
void _report(String list) {
  String gh(List<String> args) {
    final result = Process.runSync('gh', args, stdoutEncoding: utf8);
    if (result.exitCode != 0) {
      throw ProcessException('gh', args, '${result.stderr}', result.exitCode);
    }
    return result.stdout as String;
  }

  final body =
      'Die tägliche Prüfung des `main` von FWU-DE/ais-chat hat Abweichungen '
      'gefunden. Erwartet wird, was in `lib/src/testids.dart`, '
      '`lib/src/ais_limits.dart` und `tool/ais_chat_baseline.dart` steht.\n\n'
      '$list\n';
  final open =
      (jsonDecode(
            gh([
              ...['issue', 'list', '--state', 'open', '--limit', '500'],
              ...['--json', 'number,title,body'],
            ]),
          ) as List)
          .cast<Map<String, dynamic>>()
          .where((issue) => issue['title'] == _title)
          .firstOrNull;
  if (open == null) {
    gh(['issue', 'create', '--title', _title, '--body', body]);
    return;
  }
  Set<String> items(String text) => {
    for (final line in const LineSplitter().convert(text))
      if (line.startsWith('- ')) line.trim(),
  };
  final before = items('${open['body']}');
  final now = items(list);
  if (before.length == now.length && before.containsAll(now)) return;
  final number = '${open['number']}';
  gh(['issue', 'edit', number, '--body', body]);
  gh([
    'issue',
    'comment',
    number,
    '--body',
    'Neuer Stand der Befunde:\n\n$list',
  ]);
}

String _read(String root, String path) {
  final file = File('$root/$path');
  return file.existsSync() ? file.readAsStringSync() : '';
}

/// The sources below [dirs], without tests.
List<String> _sources(String root, List<String> dirs) => [
  for (final dir in dirs)
    if (Directory('$root/$dir').existsSync())
      for (final file in Directory(
        '$root/$dir',
      ).listSync(recursive: true).whereType<File>())
        if (RegExp(r'\.tsx?$').hasMatch(file.path) &&
            !file.path.contains('.test.'))
          file.readAsStringSync(),
];

/// `data-testid="x"`, `testId="x"`, `confirmTestId: 'x'`, also templates;
/// their variable parts become `*`.
Set<String> _definedTestIds(List<String> sources) {
  final definition = RegExp(
    '(?:data-testid|[A-Za-z]*[tT]estId)\\s*[=:]\\s*\\{?\\s*'
    '(?:"([^"]+)"|\'([^\']+)\'|`([^`]+)`)',
  );
  return {
    for (final source in sources)
      for (final match in definition.allMatches(source))
        (match[1] ?? match[2] ?? match[3])!.replaceAll(
          RegExp(r'\$\{[^}]*\}'),
          '*',
        ),
  };
}

List<String> _testIds(String root) {
  final own = _sources(root, _own);
  final all = [...own, ..._sources(root, _generic)];
  final defined = _definedTestIds(all);
  final values = _read(root, _overviewFilter);

  /// A template covers [id] if its variable part is a number or a value of the
  /// overview's filter.
  bool fromTemplate(String id) => defined
      .where((d) => d.contains('*') && d.replaceAll('*', '').isNotEmpty)
      .any((template) {
        final pattern = template.split('*').map(RegExp.escape).join('(.*)');
        final match = RegExp('^$pattern\$').firstMatch(id);
        if (match == null) return false;
        final value = match[1]!;
        return RegExp(r'^\d*$').hasMatch(value) || values.contains("'$value'");
      });

  final used = {
    for (final testId in TestId.values) testId.id,
    for (final testId in TestIdPrefix.values) '${testId.prefix}*',
  };
  return [
    for (final id in used)
      if (!defined.contains(id) && !fromTemplate(id)) 'Testid fehlt: `$id`',
    for (final id in _definedTestIds(own).toList()..sort())
      if (!used.contains(id) && !knownTestIds.contains(id))
        'Neue Testid: `$id`',
  ];
}

/// The keys of the zod objects behind the editor and the share form.
List<String> _formFields(String root) {
  final fields = <String>{};
  final missing = <String>[];
  for (final (path, start) in [
    (_edit, 'function createLearningScenarioFormValuesSchema'),
    (_limits, 'ShareWithLearnersLimitParamsSchema = '),
  ]) {
    final source = _read(root, path);
    final from = source.indexOf(start);
    final object = from < 0
        ? null
        : RegExp(
            r'z\.object\(\{(.*?)\n *\}\)',
            dotAll: true,
          ).firstMatch(source.substring(from))?[1];
    if (object == null) {
      missing.add('Formular nicht gefunden: `$start` in `$path`');
      continue;
    }
    fields.addAll([
      for (final m in RegExp(r'^ +(\w+):', multiLine: true).allMatches(object))
        m[1]!,
    ]);
  }
  if (missing.isNotEmpty) return missing;
  return [
    for (final field in knownFormFields)
      if (!fields.contains(field)) 'Formularfeld fehlt: `$field`',
    for (final field in fields)
      if (!knownFormFields.contains(field)) 'Neues Formularfeld: `$field`',
  ];
}

/// Each label: the German text behind its key, and a component that uses it.
List<String> _labels(String root) {
  final messages = jsonDecode(_read(root, _messages)) as Map<String, dynamic>;
  final sources = _sources(root, [..._own, ..._generic]);

  /// `useTranslations('a.b')` with `t('c.d')`, however the key is split.
  bool used(String key) {
    final parts = key.split('.');
    return [for (var i = 1; i < parts.length; i++) i].any((i) {
      final namespace = "useTranslations('${parts.take(i).join('.')}')";
      final call = RegExp(
        "\\bt\\w*\\('${RegExp.escape(parts.skip(i).join('.'))}'",
      );
      return sources.any((s) => s.contains(namespace) && call.hasMatch(s));
    });
  }

  return [
    for (final label in Label.values)
      ...() {
        Object? node = messages;
        for (final part in label.messageKey.split('.')) {
          node = node is Map ? node[part] : null;
        }
        return [
          if (node != label.text)
            'Text geändert: `${label.messageKey}` ist '
                '${node == null ? 'nicht mehr da' : '„$node“'} '
                '(erwartet „${label.text}“)',
          if (!used(label.messageKey))
            'Textschlüssel nicht mehr benutzt: `${label.messageKey}`',
        ];
      }(),
  ];
}

/// The numbers of `name = [1, 2 * 60, // …\n]`.
List<int>? _numbers(String source, String name) {
  final body = RegExp('\\b$name = \\[([^\\]]*)\\]')
      .firstMatch(source.replaceAll(RegExp('//.*'), ''))?[1];
  return body == null
      ? null
      : [
          for (final item in body.split(','))
            if (item.trim().isNotEmpty)
              item
                  .split('*')
                  .fold(1, (a, b) => a * (int.tryParse(b.trim()) ?? 0)),
        ];
}

List<String>? _strings(String source, String name) {
  final body = RegExp('\\b$name = \\[([^\\]]*)\\]').firstMatch(source)?[1];
  return body == null
      ? null
      : [for (final m in RegExp("'([^']*)'").allMatches(body)) m[1]!];
}

int? _number(String source, String name) => int.tryParse(
  RegExp('\\b$name = ([0-9_]+);').firstMatch(source)?[1]?.replaceAll('_', '') ??
      '',
);

/// The value of `name = 2 * 60;`.
int? _product(String source, String name) => RegExp('\\b$name = ([0-9_* ]+);')
    .firstMatch(source)?[1]
    ?.split('*')
    .fold<int>(
      1,
      (a, b) => a * (int.tryParse(b.trim().replaceAll('_', '')) ?? 0),
    );

List<String> _values(String root) {
  final limits = _read(root, _limits);
  final constants = _read(root, _const);
  final inputs = _read(root, _inputLimits);
  final shared = _read(root, _shareConst);
  final accept = RegExp('accept="(image/[^"]*)"')
      .firstMatch(_read(root, _imageUpload))?[1];
  return [
    for (final (what, expected, actual) in <(String, Object, Object?)>[
      (
        'Dauern für den Start des Teilens (Minuten)',
        shareStartMinutes,
        _numbers(limits, 'usageTimeValuesInMinutes'),
      ),
      (
        'Dauern zum Verlängern (Minuten)',
        shareExtendMinutes,
        _numbers(limits, 'extendTimeValuesInMinutes'),
      ),
      (
        'Werte für das Token-Limit (%)',
        tokenLimitPercentages,
        _numbers(limits, 'tokenPointsPercentageValues'),
      ),
      (
        'Standard-Token-Limit (%)',
        defaultTokenLimitPercentage,
        _number(limits, 'DefaultTokenPointsPercentageLimit'),
      ),
      (
        'Längste Teilen-Dauer (Minuten)',
        maxShareMinutes,
        _product(shared, 'MAX_SHARE_USAGE_TIME_LIMIT_IN_MINUTES'),
      ),
      (
        'Verlängern nur unter (Sekunden Restzeit)',
        extendableBelowMinutes * 60,
        _product(shared, 'MAX_EXTENDABLE_USAGE_TIME_IN_SECONDS'),
      ),
      (
        'Dateitypen für Material',
        documentExtensions,
        _strings(constants, 'SUPPORTED_DOCUMENTS_EXTENSIONS'),
      ),
      (
        'Bildtypen',
        imageExtensions,
        _strings(constants, 'SUPPORTED_IMAGE_EXTENSIONS'),
      ),
      (
        'Dateitypen für das Avatarbild',
        avatarImageTypes,
        accept == null
            ? null
            : [
                for (final type in accept.split(','))
                  type.trim().replaceFirst('image/', ''),
              ],
      ),
      (
        'Dateien je Lernszenario',
        maxMaterialFiles,
        _number(inputs, 'NUMBER_OF_FILES_LIMIT_FOR_SHARED_CHAT'),
      ),
      (
        'Links je Lernszenario',
        maxLinks,
        _number(inputs, 'NUMBER_OF_LINKS_LIMIT_FOR_SHARED_CHAT'),
      ),
      (
        'Längster Link (Zeichen)',
        maxLinkLength,
        _number(inputs, 'TEXT_INPUT_FIELDS_LENGTH_LIMIT'),
      ),
      (
        'Größte Dateigröße (Byte)',
        maxFileBytes,
        _number(constants, 'MAX_FILE_SIZE'),
      ),
    ])
      // Order does not matter.
      if (_sorted(expected) != _sorted(actual))
        '$what: ${actual == null ? 'nicht gefunden' : _sorted(actual)}, '
            'erwartet ${_sorted(expected)}',
  ];
}

String _sorted(Object? value) => value is List
    ? ([
        ...value,
      ]..sort((a, b) => Comparable.compare(a as Comparable, b))).join(', ')
    : '$value';

List<String> _structure(String root) => [
  for (final (path, pattern, what) in _anchors)
    if (!File('$root/$path').existsSync())
      '$what: Datei fehlt: `$path`'
    else if (!RegExp(pattern).hasMatch(_read(root, path)))
      '$what: nicht mehr gefunden in `$path`',
];
