// What the plugin does with learning scenarios, on top of the page control.
// The selectors come from testids.dart; structure around them follows the
// source of AIS.chat (apps/chat-bot).
import 'dart:convert';

import 'errors.dart';
import 'page.dart';
import 'testids.dart';

/// A share as the countdown shows it; null [left] would be "not shared".
class Share {
  const Share(this.left);

  /// Zero: expired, AIS.chat still allows extending it.
  final Duration left;

  bool get running => left > Duration.zero;

  /// From the aria-label "…: 29d 23h 59m", "1h 2m 3s" or "05 : 00".
  static Share? parse(Object? label) {
    if (label is! String) return null;
    final text = label.substring(label.indexOf(': ') + 2);
    final clock = RegExp(r'^(\d+) : (\d+)$').firstMatch(text);
    int unit(String name) => int.parse(
      RegExp('(\\d+)$name(?![a-z])').firstMatch(text)?.group(1) ?? '0',
    );
    return Share(
      clock != null
          ? Duration(
              minutes: int.parse(clock.group(1)!),
              seconds: int.parse(clock.group(2)!),
            )
          : Duration(
              days: unit('d'),
              hours: unit('h'),
              minutes: unit('m'),
              seconds: unit('s'),
            ),
    );
  }

  String get remaining {
    String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
    final parts = [
      if (left.inDays > 0) count(left.inDays, 'Tag', 'Tage'),
      if (left.inHours % 24 > 0) count(left.inHours % 24, 'Stunde', 'Stunden'),
      if (left.inDays == 0) count(left.inMinutes % 60, 'Minute', 'Minuten'),
    ];
    return parts.join(' ');
  }

  /// "bis 05.01.2027, 14:30 Uhr", calculated from the time left.
  String get until {
    final end = DateTime.now().add(left);
    String two(int n) => '$n'.padLeft(2, '0');
    return '${two(end.day)}.${two(end.month)}.${end.year}, '
        '${two(end.hour)}:${two(end.minute)} Uhr';
  }
}

/// "nicht geteilt", "geteilt, noch …" or expired.
String shareStatus(Share? share) => share == null
    ? 'nicht geteilt'
    : share.running
    ? 'geteilt, noch ${share.remaining} (bis ${share.until})'
    : 'Teilen abgelaufen, noch verlängerbar';

class ScenarioSummary {
  const ScenarioSummary(this.id, this.name, this.share);
  final String id;
  final String name;
  final Share? share;
}

const editorPath = '/learning-scenarios/editor';

/// The teacher's own learning scenarios, last changed first.
Future<List<ScenarioSummary>> listScenarios(AisPage page) async {
  const step = 'Lernszenarien auflisten';
  const loaded = "el.getAttribute('aria-busy') === 'false'";
  await page.open('/learning-scenarios');
  // Loaded means hydrated, too.
  await page.waitForId(TestId.entityList, step: step, condition: loaded);
  await page.clickUntil(
    TestId.filterTabMine,
    "el.getAttribute('aria-pressed') === 'true'",
    step: step,
  );
  await page.waitForId(TestId.entityList, step: step, condition: loaded);
  final cards =
      (await page.read('''
[...byId('${TestId.entityList.id}').children].map((entry) => {
  const card = entry.dataset.testid === '${TestId.entityCard.id}'
    ? entry : allById('${TestId.entityCard.id}', entry)[0];
  if (!card) return {missing: '${TestId.entityCard.id}'};
  const link = allById('${TestId.entityLink.id}', card)[0];
  if (!link) return {missing: '${TestId.entityLink.id}'};
  const timer = allById('${TestId.countdownTimer.id}', card)[0];
  return {
    href: link.getAttribute('href'),
    name: link.getAttribute('aria-label'),
    timer: timer?.getAttribute('aria-label') ?? null,
  };
})'''))!
          as List;
  return [
    for (final card in cards.cast<Map<String, dynamic>>())
      if (card['missing'] case final String missing)
        throw PageChanged(step, missing)
      else
        ScenarioSummary(
          Uri.parse(card['href'] as String).pathSegments.last,
          card['name'] as String,
          Share.parse(card['timer']),
        ),
  ];
}

const _filters = {
  'schulform': TestId.schoolTypeFilter,
  'klassenstufe': TestId.gradeRangeFilter,
  'fach': TestId.subjectFilter,
  'kategorie': TestId.categoryFilter,
  'bundesländer': TestId.federalStateFilter,
  'sprache': TestId.languageFilter,
};

/// Everything the editor of the scenario [id] shows, as the answer for the AI.
Future<Map<String, Object?>> readScenario(AisPage page, String id) async {
  const step = 'Lernszenario lesen';
  await page.open('$editorPath/$id');
  await page.waitForId(TestId.nameInput, step: step);
  // The server renders the values; the model appears with hydration.
  await page.waitForId(
    TestId.modelSelect,
    step: step,
    condition: "el.textContent.trim() !== ''",
  );
  await page.waitFor(
    "byId('${TestId.startShare.id}') || byId('${TestId.addShareTime.id}') "
    '? true : null',
    step: step,
    missing: TestId.startShare.id,
  );

  // Elements that must be there, by testid or else by their label.
  final required = [
    TestId.descriptionInput,
    TestId.instructionsInput,
    TestId.studentExerciseInput,
    TestId.didacticCommentaryToggle,
    TestId.licenseInformationToggle,
    ..._filters.values,
  ];
  final missing = await page.read('''
${jsonEncode([for (final t in required) t.id])}.find((id) => !byId(id))
  ?? (!byLabel(${jsonEncode(Label.linkInput.text)}) ? ${jsonEncode(Label.linkInput.text)}
  : !document.querySelector('input[type=file][multiple]') ? 'input[type=file]'
  : null)''');
  if (missing is String) throw PageChanged(step, missing);

  String value(TestId id) => "(byId('${id.id}')?.value ?? null)";
  final fields =
      (await page.read('''
({
  name: ${value(TestId.nameInput)},
  autor: ${value(TestId.authorInput)},
  beschreibung: ${value(TestId.descriptionInput)},
  anweisungen: ${value(TestId.instructionsInput)},
  'schülerauftrag': ${value(TestId.studentExerciseInput)},
  modell: byId('${TestId.modelSelect.id}').textContent.trim(),
  // Not every federal state offers sharing with the school.
  mitSchuleGeteilt: byId('${TestId.schoolSharing.id}')
    ?.getAttribute('aria-checked') ?? null,
  bild: !!document.querySelector('input[type=file][accept^="image"]')
    ?.parentElement.parentElement.querySelector('img'),
  // Each file row has a delete button and the full name as a title.
  dateien: [...document.querySelectorAll(
      '[aria-label="${Label.deleteFile.text}"]')].map((button) => {
    let row = button;
    while (row && !row.querySelector('span[title]')) row = row.parentElement;
    return row?.querySelector('span[title]').getAttribute('title') ?? null;
  }),
  // The chips follow the row of the link input.
  links: [...byLabel('${Label.linkInput.text}').closest('div').parentElement
    .querySelectorAll('a[href]')].map((a) => a.getAttribute('href')),
  'didaktischerKommentar': ${value(TestId.didacticCommentaryInput)},
  lizenzangaben: ${value(TestId.licenseInformationInput)},
  timer: byId('${TestId.countdownTimer.id}')?.getAttribute('aria-label') ?? null,
})'''))!
          as Map<String, dynamic>;
  final share = Share.parse(fields.remove('timer'));
  if (share == null &&
      await page.read("!!byId('${TestId.addShareTime.id}')") == true) {
    throw PageChanged(step, TestId.countdownTimer.id);
  }
  final school = fields.remove('mitSchuleGeteilt');
  if (school != null) fields['mitSchuleGeteilt'] = school == 'true';
  // The author field only exists while the scenario is shared.
  if (fields['autor'] == null) {
    if (school == 'true') throw PageChanged(step, TestId.authorInput.id);
    fields.remove('autor');
  }
  // An empty field is collapsed and not there; an open one must be.
  for (final (field, toggle, input) in [
    (
      'didaktischerKommentar',
      TestId.didacticCommentaryToggle,
      TestId.didacticCommentaryInput,
    ),
    (
      'lizenzangaben',
      TestId.licenseInformationToggle,
      TestId.licenseInformationInput,
    ),
  ]) {
    if (fields[field] != null) continue;
    final open = await page.read(
      "byId('${toggle.id}').getAttribute('aria-expanded') === 'true'",
    );
    if (open == true) throw PageChanged(step, input.id);
    fields[field] = '';
  }

  for (final MapEntry(key: field, value: id) in _filters.entries) {
    fields[field] = await _selected(page, id, step);
  }

  return {
    'kennung': id,
    ...fields,
    'teilen': {
      'status': shareStatus(share),
      if (share != null && share.running) ...{
        'bis': share.until,
        'schülerLink': await _studentLink(page, id, step),
      },
    },
    'editorLink': '${page.base.resolve('$editorPath/$id')}',
  };
}

/// The chosen values of a multiple-select: opens the menu and looks at the
/// options (the entries of its lists, not "select all").
Future<List<Object?>> _selected(AisPage page, TestId id, String step) async {
  await page.clickUntil(
    id,
    "document.getElementById(el.getAttribute('aria-controls'))",
    step: step,
  );
  final selected =
      (await page.read('''
[...document.getElementById(byId('${id.id}').getAttribute('aria-controls'))
  .querySelectorAll('li [role="menuitemcheckbox"][aria-checked="true"]')]
  .map((item) => (item.querySelector('[id\$="-label"]') ?? item)
    .textContent.trim())'''))!
          as List;
  await page.pressEscape();
  await page.waitForId(
    id,
    step: step,
    condition: "el.getAttribute('aria-expanded') !== 'true'",
  );
  return selected;
}

/// The share page shows the join code; the address follows from it.
Future<String> _studentLink(AisPage page, String id, String step) async {
  await page.open('$editorPath/$id/share');
  final code = await page.waitFor(
    "byId('${TestId.joinCode.id}')?.textContent.replace(/\\s/g, '') || null",
    step: step,
    missing: TestId.joinCode.id,
  );
  if (code is! String || !RegExp(r'^[0-9A-Z]{8}$').hasMatch(code)) {
    throw const AisException(
      'AIS.chat hat sich geändert, Plugin-Update nötig (Teilnahme-Code).',
    );
  }
  return '${page.base.resolve('/ua/learning-scenarios/$id/dialog?inviteCode=$code')}';
}
