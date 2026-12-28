// Duplicating and changing learning scenarios: find out what really differs,
// ask the teacher, write field by field, wait for the autosave each time and
// read everything back at the end. Nothing is written twice.
import 'dart:convert';

import 'package:path/path.dart' as p;

import 'changes.dart';
import 'errors.dart';
import 'learning_scenarios.dart';
import 'page.dart';
import 'testids.dart';
import 'writing.dart';

/// What the editor shows before a change, with the choices it offers for the
/// fields to be changed.
class Before {
  Before(this.editor, this.fields);
  final EditorState editor;

  /// All fields; filters only if they are to be changed.
  final Map<String, Object?> fields;
}

/// Reads the open editor and checks [changes] against what it offers. Returns
/// the values that differ from [before], with the offered spelling.
Future<(Before, Map<String, Object>)> plan(
  AisPage page,
  Changes changes,
  String step, {
  bool ofCopy = false,
}) async {
  final editor = await readEditor(page, step);
  final fields = {...editor.fields};
  if (ofCopy) {
    // A copy is private, whatever its template was.
    if (fields.containsKey('mitSchuleGeteilt')) {
      fields['mitSchuleGeteilt'] = false;
    }
    fields['linkZugang'] = false;
    fields.remove('autor');
    fields.remove('bild');
  }
  final wanted = {...changes.values};

  Never notOffered(String what) => throw AisException(
    '$what bietet AIS.chat hier nicht an. Es wurde nichts geändert.',
  );

  for (final field in ['mitSchuleGeteilt', 'websuche', 'sprachausgabe']) {
    if (wanted.containsKey(field) && !editor.fields.containsKey(field)) {
      notOffered(fieldLabels[field]!);
    }
  }
  if (wanted.containsKey('mitSchuleGeteilt') ||
      wanted.containsKey('linkZugang')) {
    final locked = await page.read('$linkSharingBox.disabled === true');
    if (locked == true && !ofCopy) {
      throw const AisException(
        'Die Teilen-Einstellungen sind gesperrt (Community-Vorlage oder '
        'gesperrtes Szenario). Es wurde nichts geändert.',
      );
    }
  }
  if (wanted.containsKey('autor') &&
      !((wanted['mitSchuleGeteilt'] ?? fields['mitSchuleGeteilt']) == true ||
          (wanted['linkZugang'] ?? fields['linkZugang']) == true)) {
    throw const AisException(
      'Den Autor zeigt AIS.chat nur bei geteilten Szenarien (mit der Schule '
      'oder über Link). Es wurde nichts geändert.',
    );
  }

  if (wanted['websucheSeiten'] != null) {
    if (!editor.fields.containsKey('websuche')) notOffered('Websuche');
    if (wanted['websuche'] == false) {
      throw const AisException(
        '„websucheSeiten“ braucht eine eingeschaltete Websuche.',
      );
    }
    // Sites only count with the web search on.
    wanted['websuche'] = true;
  }
  if (wanted.containsKey('stimme') || wanted.containsKey('nurSprache')) {
    if (!editor.fields.containsKey('sprachausgabe')) notOffered('Sprache');
    if ((wanted['sprachausgabe'] ?? fields['sprachausgabe']) != true) {
      throw const AisException(
        '„stimme“ und „nurSprache“ brauchen die Sprachausgabe '
        '(„sprachausgabe“: true).',
      );
    }
  }

  if (wanted['modell'] case final String model) {
    wanted['modell'] = _offered(
      model,
      await _selectOptions(page, TestId.modelSelect, step),
      'Modell',
    );
  }
  // Voices show up only with speech on; an unknown one then fails later.
  if (wanted['stimme'] case final String voice) {
    if (fields['sprachausgabe'] == true) {
      wanted['stimme'] = _offered(
        voice,
        await _selectOptions(page, TestId.voiceSelect, step),
        'Stimme',
      );
    }
  }
  for (final MapEntry(key: field, value: testId) in filterFields.entries) {
    if (wanted[field] case final List<String> values) {
      final menu = await readMenu(page, testId, step);
      wanted[field] = [
        for (final value in values)
          _offered(value, menu.options, fieldLabels[field]!),
      ];
      fields[field] = menu.selected;
    }
  }

  wanted.removeWhere((field, value) => _same(fields[field], value));
  // Nor does a copy take over the running share of its template.
  final shown = ofCopy ? EditorState(editor.fields, null) : editor;
  return (Before(shown, fields), wanted);
}

bool _same(Object? now, Object value) => value is List
    ? now is List && now.length == value.length && value.every(now.contains)
    : now == value;

String _offered(String wanted, List<String> options, String what) {
  for (final option in options) {
    if (option.toLowerCase() == wanted.toLowerCase()) return option;
  }
  throw AisException(
    '$what „$wanted“ gibt es nicht. Verfügbar: ${options.join(', ')}.',
  );
}

const _options = 'document.querySelectorAll(\'[role="option"]\')';

/// Opens a select; before hydration a click is lost, so it is repeated.
Future<void> _openSelect(AisPage page, TestId id, String step) =>
    page.clickUntil(id, '$_options.length > 0', step: step);

Future<List<String>> _selectOptions(
  AisPage page,
  TestId id,
  String step,
) async {
  await _openSelect(page, id, step);
  final options =
      (await page.read('[...$_options].map((o) => o.textContent.trim())'))!
          as List;
  await page.pressEscape();
  await page.waitFor(
    '$_options.length === 0 ? true : null',
    step: step,
    missing: id.id,
  );
  return options.cast<String>();
}

/// Whether a new picture deletes one: AIS.chat removes the old file, and the
/// plugin cannot read it back. A copy has a picture of its own, so its
/// template keeps the original.
bool replacesPicture(Before before) => before.fields['bild'] == true;

/// The lines of the approval, all determined by the plugin. [values] are the
/// values that will change, [fields] the ones before.
List<String> facts({
  required String action,
  required String scenario,
  required Before before,
  required Map<String, Object> values,
  String? picture,
  List<String>? material,
}) {
  final fields = before.fields;
  final publishing = [
    for (final field in ['mitSchuleGeteilt', 'linkZugang'])
      if (values[field] == true) fieldLabels[field]!,
  ];
  String mark(String field) => values.containsKey(field) ? ' (neu)' : '';
  String after(String field) => '${values[field] ?? fields[field] ?? ''}';

  final prompt = after('anweisungen');
  final files = (fields['dateien'] as List?) ?? const [];
  final links = (fields['links'] as List?) ?? const [];
  final shared = [
    if (fields['mitSchuleGeteilt'] == true) 'mit der Schule',
    if (fields['linkZugang'] == true) 'über Link',
    if (before.editor.share?.running ?? false) 'mit Lernenden',
  ];
  return [
    'Aktion: $action',
    scenario,
    if (publishing.isNotEmpty)
      'Wird nach außen sichtbar: ${publishing.join(', ')}',
    if (shared.isNotEmpty) 'Schon geteilt: ${shared.join(', ')}',
    if (values.containsKey('name')) 'Name (neu): ${values['name']}',
    'Modell${mark('modell')}: ${after('modell')}',
    'Schülerauftrag${mark('schülerauftrag')}: '
        '${shortened(after('schülerauftrag'), 200)}',
    'Anweisungen (Prompt)${values.containsKey('anweisungen') ? ' (neu, ' : ' (unverändert, '}'
        '${prompt.length} Zeichen): ${shortened(prompt, 300)}',
    ...material ??
        [
          'Material (unverändert): '
              '${files.isEmpty && links.isEmpty ? 'keines' : shortened([...files, ...links].join(', '), 200)}',
        ],
    if (picture != null) 'Bild (neu): ${shortened(picture, 60)}',
    if (picture != null && replacesPicture(before))
      'Das bisherige Bild ist danach gelöscht.',
    for (final MapEntry(key: field, value: value) in values.entries)
      if (!const {
        'name',
        'modell',
        'schülerauftrag',
        'anweisungen',
      }.contains(field))
        '${fieldLabels[field]} (neu): ${shortened(_shown(value), 60)}',
  ];
}

String _shown(Object value) => switch (value) {
  true => 'ein',
  false => 'aus',
  List list => list.isEmpty ? '–' : list.join(', '),
  _ => '$value' == '' ? '(leer)' : '$value',
};

/// Writes [values] and [changes.picture] into the open editor, noting in
/// [record] what AIS.chat has saved. Content first, sharing last.
Future<void> write(
  AisPage page,
  Changes changes,
  Map<String, Object> values,
  WriteRecord record,
  String step,
) async {
  // Without the indicator nothing could be confirmed.
  await page.waitForId(TestId.autosaveSaved, step: step);

  Future<void> field(String name, Future<void> Function() set) async {
    if (!values.containsKey(name)) return;
    record.started = true;
    await set();
    record.done.add(fieldLabels[name]!);
  }

  for (final (name, id) in [
    ('name', TestId.nameInput),
    ('beschreibung', TestId.descriptionInput),
    ('anweisungen', TestId.instructionsInput),
    ('schülerauftrag', TestId.studentExerciseInput),
    for (final MapEntry(key: name, value: (_, input)) in collapsible.entries)
      (name, input),
  ]) {
    await field(name, () async {
      if (collapsible[name] case (final toggle, _)) {
        await page.clickUntil(
          toggle,
          "el.getAttribute('aria-expanded') === 'true'",
          step: step,
        );
      }
      await _typeAndSave(page, id, values[name]! as String, step);
    });
  }

  await field(
    'modell',
    () => _choose(page, TestId.modelSelect, values['modell']! as String, step),
  );

  for (final MapEntry(key: name, value: id) in filterFields.entries) {
    await field(name, () async {
      final wanted = values[name]! as List<String>;
      await openMenu(page, id, step);
      final differing =
          (await page.read('''
${menuOptions(id)}.map((item, index) => [index, $optionLabel(item),
  item.getAttribute('aria-checked') === 'true'])'''))!
              as List;
      for (final [index, label, checked] in differing.cast<List>()) {
        if (wanted.contains(label) == checked) continue;
        await _saving(
          page,
          step,
          () => page.clickOnce(
            '${menuOptions(id)}[$index]',
            step: step,
            missing: id.id,
          ),
        );
      }
      await closeMenu(page, id, step);
    });
  }

  await field(
    'websuche',
    () => _switch(
      page,
      webSearchSwitch,
      values['websuche']! as bool,
      Label.webSearch.text,
      step,
    ),
  );
  await field(
    'websucheSeiten',
    () => _sites(page, values['websucheSeiten']! as List<String>, step),
  );
  await field(
    'sprachausgabe',
    () => _switch(
      page,
      speechSwitch,
      values['sprachausgabe']! as bool,
      Label.speech.text,
      step,
    ),
  );
  await field(
    'stimme',
    () => _choose(page, TestId.voiceSelect, values['stimme']! as String, step),
  );
  await field(
    'nurSprache',
    () => _switch(
      page,
      element(TestId.speechOnly),
      values['nurSprache']! as bool,
      TestId.speechOnly.id,
      step,
    ),
  );

  if (changes.picture case final picture?) {
    record.started = true;
    await _upload(page, picture.path, step);
    record.done.add(fieldLabels['bild']!);
  }

  await field(
    'mitSchuleGeteilt',
    () => _share(
      page,
      element(TestId.schoolSharing),
      values['mitSchuleGeteilt']! as bool,
      TestId.schoolSharing.id,
      step,
    ),
  );
  await field(
    'linkZugang',
    () => _share(
      page,
      linkSharingBox,
      values['linkZugang']! as bool,
      Label.linkSharing.text,
      step,
    ),
  );
  await field(
    'autor',
    () => _typeAndSave(
      page,
      TestId.authorInput,
      values['autor']! as String,
      step,
    ),
  );
}

final _saved = '!!${element(TestId.autosaveSaved)}';

Future<void> _waitSaved(AisPage page, String step) async {
  if (await page.appears(_saved, page.stepTimeout)) return;
  throw AisException(
    'AIS.chat hat die Änderung nicht gespeichert (Schritt „$step“).',
  );
}

/// Runs [act], which AIS.chat saves at once. A quick save may not be seen:
/// the values are read back at the end.
Future<void> _saving(
  AisPage page,
  String step,
  Future<void> Function() act,
) async {
  await act();
  await page.appears('!($_saved)', const Duration(milliseconds: 1500));
  await _waitSaved(page, step);
}

/// Text is saved when the field is left, and only once React has seen it.
Future<void> _typeAndSave(
  AisPage page,
  TestId id,
  String text,
  String step,
) async {
  await page.type(element(id), text, step: step, missing: id.id);
  await page.waitFor(
    '$_saved ? null : true',
    step: step,
    missing: TestId.autosaveSaved.id,
  );
  await page.blur();
  await _waitSaved(page, step);
}

Future<void> _switch(
  AisPage page,
  String target,
  bool on,
  String missing,
  String step,
) => _saving(page, step, () async {
  await page.clickOnce(target, step: step, missing: missing);
  await page.waitFor(
    "($target)?.getAttribute('aria-checked') === '$on' ? true : null",
    step: step,
    missing: missing,
  );
});

/// A sharing checkbox. AIS.chat saves it apart from the autosave (the school
/// with an action of its own) and takes the check back if that fails.
Future<void> _share(
  AisPage page,
  String target,
  bool on,
  String missing,
  String step,
) async {
  await _switch(page, target, on, missing, step);
  await page.waitFor(
    "document.querySelector('$shareSettings')?.getAttribute('aria-busy') "
    "=== 'false' ? true : null",
    step: step,
    missing: shareSettings,
  );
  await _waitSaved(page, step);
  final kept = await page.read("($target)?.getAttribute('aria-checked')");
  if (kept != '$on') {
    throw AisException(
      'AIS.chat hat die Änderung nicht gespeichert (Schritt „$step“).',
    );
  }
}

Future<void> _choose(AisPage page, TestId id, String value, String step) async {
  await _openSelect(page, id, step);
  final options =
      (await page.read('[...$_options].map((o) => o.textContent.trim())'))!
          as List;
  final option = _offered(value, options.cast<String>(), 'Auswahl');
  await _saving(
    page,
    step,
    () => page.clickOnce(
      '$_options[${options.indexOf(option)}]',
      step: step,
      missing: id.id,
    ),
  );
}

/// An empty list means the whole web.
Future<void> _sites(AisPage page, List<String> wanted, String step) async {
  final scope = wanted.isEmpty ? 'all-web' : 'included-domains';
  final radio = 'document.querySelector(\'[role="radio"][value="$scope"]\')';
  final chosen = await page.waitFor(
    '((el) => el ? el.getAttribute("aria-checked") : null)($radio)',
    step: step,
    missing: scope,
  );
  if (chosen != 'true') {
    await _saving(
      page,
      step,
      () => page.clickOnce(radio, step: step, missing: scope),
    );
  }
  if (wanted.isEmpty) return;
  final state = await readEditor(page, step);
  final now = (state.fields['websucheSeiten']! as List).cast<String>();
  for (final site in now.where((s) => !wanted.contains(s))) {
    final label = Label.removeWebsite.text.replaceFirst('{website}', site);
    await _saving(
      page,
      step,
      () => page.clickOnce(
        'byLabel(${jsonEncode(label)})',
        step: step,
        missing: label,
      ),
    );
  }
  for (final site in wanted.where((s) => !now.contains(s))) {
    await page.type(
      'byLabel(${jsonEncode(Label.websiteInput.text)})',
      site,
      step: step,
      missing: Label.websiteInput.text,
    );
    await _saving(page, step, page.pressEnter);
  }
}

/// The picture goes through the crop dialog, which starts with a centred
/// square.
Future<void> _upload(AisPage page, String path, String step) async {
  const image =
      "($pictureInput?.parentElement.parentElement.querySelector('img')"
      "?.getAttribute('src') ?? '')";
  final dialog =
      'document.querySelector(\'[role="dialog"]'
      '[aria-label="${Label.cropDialog.text}"]\')';
  final before = await page.read(image);
  await page.setFiles(
    pictureInput,
    [p.absolute(path)],
    step: step,
    missing: 'input[type=file]',
  );
  // The crop is set once the picture has loaded in the dialog.
  await page.waitFor(
    "((img) => img && img.complete ? true : null)($dialog?.querySelector('img')) "
    '?? ($dialog && !$dialog.querySelector("img") ? true : null)',
    step: step,
    missing: Label.cropDialog.text,
  );
  // Without a test hook for the crop selection: give React a moment.
  await Future<void>.delayed(const Duration(milliseconds: 500));
  await page.clickOnce(
    "[...$dialog.querySelectorAll('button')].at(-1)",
    step: step,
    missing: Label.cropDialog.text,
  );
  await page.waitFor(
    '$dialog ? null : true',
    step: step,
    missing: Label.cropDialog.text,
  );
  // The dialog also closes when the upload failed.
  final changed = await page.appears(
    '$image !== ${jsonEncode('$before')} && $image !== ""',
    page.stepTimeout,
  );
  if (!changed) {
    throw AisException('AIS.chat hat das Bild nicht übernommen.');
  }
}

/// Reads the editor again and compares it with what was wanted.
Future<List<String>> verify(
  AisPage page,
  String id,
  Map<String, Object> values,
  String step,
) async {
  await openEditor(page, id, step);
  final editor = await readEditor(page, step);
  final fields = {...editor.fields};
  for (final MapEntry(key: field, value: testId) in filterFields.entries) {
    if (values.containsKey(field)) {
      fields[field] = (await readMenu(page, testId, step)).selected;
    }
  }
  return [
    for (final MapEntry(key: field, value: value) in values.entries)
      if (!_same(fields[field], value)) fieldLabels[field]!,
  ];
}

/// Duplicates the scenario whose editor is open and returns the copy's id.
Future<String> duplicate(
  AisPage page,
  String template,
  WriteRecord record,
  String step,
) async {
  await page.clickUntil(
    TestId.duplicate,
    '!!${element(TestId.duplicateConfirm)}',
    step: step,
  );
  record.started = true;
  await page.clickOnce(
    element(TestId.duplicateConfirm),
    step: step,
    missing: TestId.duplicateConfirm.id,
  );
  final copy =
      '((id) => id && id !== ${jsonEncode(template)} ? id : null)'
      r'(location.pathname.match(/^\/learning-scenarios\/editor\/([^\/]+)$/)?.[1])';
  if (!await page.appears('!!$copy', page.stepTimeout)) {
    throw const AisException(
      'Unklar, ob AIS.chat die Kopie angelegt hat. Bitte mit '
      'ais_lernszenarien nachsehen, nicht erneut duplizieren.',
    );
  }
  return (await page.read(copy))! as String;
}
