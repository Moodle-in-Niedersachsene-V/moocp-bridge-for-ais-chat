// Sharing a learning scenario with learners (ais_teilen): start and as many
// extensions as the wanted duration needs, under one approval; stopping it
// (ais_teilen_beenden). Every step is clicked once and confirmed by what
// AIS.chat shows afterwards; a failed one is never repeated.
import 'ais_limits.dart';
import 'app.dart';
import 'editing.dart';
import 'errors.dart';
import 'learning_scenarios.dart';
import 'page.dart';
import 'testids.dart';
import 'writing.dart';

const _day = 24 * 60;
const _nothingChanged = 'Es wurde nichts geändert.';

/// What the AI asks for.
class ShareWish {
  ShareWish._(this.minutes, this.tokenLimit);

  /// How long to share, or how much longer if already shared.
  final int minutes;

  /// Percent; null takes AIS.chat's default for a new share.
  final num? tokenLimit;

  factory ShareWish.parse(Map<String, dynamic> arguments) {
    int? count(String name) => switch (arguments[name]) {
      null => null,
      final num n when n > 0 && n == n.roundToDouble() => n.toInt(),
      _ => throw AisException('„$name“ ist eine ganze Zahl größer 0.'),
    };
    final days = count('tage');
    final minutes = count('minuten');
    if ((days == null) == (minutes == null)) {
      throw const AisException(
        'Wie lange? Bitte entweder „tage“ oder „minuten“ angeben.',
      );
    }
    final token = arguments['tokenLimit'];
    if (token != null && (token is! num || token <= 0 || token > 100)) {
      throw const AisException(
        '„tokenLimit“ ist ein Prozentwert bis höchstens 100.',
      );
    }
    final total = minutes ?? days! * _day;
    if (total > maxShareMinutes) {
      throw const AisException(
        'AIS.chat teilt ein Lernszenario höchstens '
        '${maxShareMinutes ~/ _day} Tage lang. $_nothingChanged',
      );
    }
    return ShareWish._(total, token as num?);
  }
}

/// "1 Tag 2 Stunden 5 Minuten".
String _span(int minutes) {
  String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
  return [
    if (minutes >= _day) count(minutes ~/ _day, 'Tag', 'Tage'),
    if (minutes % _day >= 60) count(minutes % _day ~/ 60, 'Stunde', 'Stunden'),
    if (minutes % 60 > 0) count(minutes % 60, 'Minute', 'Minuten'),
  ].join(' ');
}

/// The steps that make up a duration.
class _Steps {
  _Steps(this.start, this.extensions);

  /// Null: the scenario is shared already.
  final int? start;

  /// Shortest first, so that AIS.chat still offers the last one.
  final List<int> extensions;

  int get total => extensions.fold(start ?? 0, (sum, step) => sum + step);

  /// Start and extensions adding up to [minutes], or to the next duration
  /// AIS.chat's values can reach.
  static _Steps of(int minutes, {required bool shared}) {
    int? start;
    var rest = minutes;
    if (!shared) {
      start = shareStartMinutes.lastWhere(
        (value) => value <= minutes,
        orElse: () => shareStartMinutes.first,
      );
      rest = minutes > start ? minutes - start : 0;
    }
    final shortest = shareExtendMinutes.first;
    rest = (rest + shortest - 1) ~/ shortest * shortest;
    final extensions = <int>[];
    for (final step in shareExtendMinutes.reversed) {
      while (rest >= step) {
        extensions.insert(0, step);
        rest -= step;
      }
    }
    return _Steps(start, extensions);
  }

  /// AIS.chat extends only below [extendableBelowMinutes] left, and never
  /// beyond [maxShareMinutes].
  bool fits(int left) =>
      extensions.isEmpty ||
      (left + total <= maxShareMinutes &&
          left + total - extensions.last < extendableBelowMinutes);

  String get description {
    String repeated(String word, List<int> steps) =>
        [for (final step in steps) '$word ${_span(step)}'].join(', ');
    return [
      if (start != null) 'Start ${_span(start!)}',
      if (extensions.isNotEmpty) repeated('Verlängerung', extensions),
    ].join(', ');
  }
}

/// A choice the token select offers.
class _TokenLimit {
  const _TokenLimit(this.testId, this.label);
  final String testId;

  /// As the menu shows it, e.g. "25 %".
  final String label;
}

/// An expression for the element [id] below the expression [root].
String _within(String root, TestId id) =>
    '($root)?.querySelector(\'[data-testid="${id.id}"]\')';

/// The open dialog with the button [id].
String _dialogWith(TestId id) => '${element(id)}?.closest(\'[role="dialog"]\')';

String _byTestId(String id) => 'byId(\'$id\')';

final _tokenOptions =
    'document.querySelectorAll(\'[data-testid^="'
    '${TestIdPrefix.tokenPointsOption.prefix}"]\')';

/// Opens the select [trigger] of a hydrated page; [option] then exists.
Future<void> _open(
  AisPage page,
  String trigger,
  String option,
  String step,
  TestId id,
) async {
  await page.clickOnce(trigger, step: step, missing: id.id);
  await page.waitFor('!!($option)', step: step, missing: id.id);
}

/// Opens the dialog of the button [trigger] on a hydrated page; writes
/// nothing.
Future<void> _openDialog(
  AisPage page,
  TestId trigger,
  TestId confirm,
  String step,
) async {
  await page.clickOnce(element(trigger), step: step, missing: trigger.id);
  await page.waitForId(confirm, step: step);
}

/// Chooses [option] in the select [trigger]. Nothing is saved by this.
Future<void> _select(
  AisPage page,
  String trigger,
  String testId,
  String step,
  TestId id,
) async {
  final option = _byTestId(testId);
  await _open(page, trigger, option, step, id);
  await page.clickOnce(option, step: step, missing: testId);
  await page.waitFor('$option ? null : true', step: step, missing: testId);
}

/// The smallest offered value of at least [wanted] percent.
Future<_TokenLimit> _tokenLimit(AisPage page, num wanted, String step) async {
  final trigger = element(TestId.tokenPointsSelect);
  await _open(
    page,
    trigger,
    '$_tokenOptions[0]',
    step,
    TestId.tokenPointsSelect,
  );
  final options =
      (await page.read(
            '[...$_tokenOptions].map((o) => '
            '[o.getAttribute("data-testid"), o.textContent.trim()])',
          ))!
          as List;
  await page.pressEscape();
  await page.waitFor(
    '$_tokenOptions.length === 0 ? true : null',
    step: step,
    missing: TestId.tokenPointsSelect.id,
  );
  final offered = {
    for (final [testId, label] in options.cast<List>())
      testId as String: label as String,
  };
  for (final value in tokenLimitPercentages) {
    final testId = '${TestIdPrefix.tokenPointsOption.prefix}$value';
    if (value >= wanted && offered.containsKey(testId)) {
      return _TokenLimit(testId, offered[testId]!);
    }
  }
  final max = TestId.tokenPointsMax.id;
  if (offered[max] case final String label) return _TokenLimit(max, label);
  throw PageChanged(step, max);
}

/// Shares [scenario], or extends its share, after one approval.
Future<Map<String, Object?>> shareScenario(
  AisPage page,
  ScenarioSummary scenario,
  ShareWish wish, {
  required App app,
  required String? call,
  required Future<void> cancelled,
  String? aiSummary,
}) async {
  var step = 'Lernszenario teilen';
  final id = scenario.id;
  await openEditor(page, id, step);
  final editor = await readEditor(page, step);
  final share = editor.share;
  final shared = share != null;
  if (shared) step = 'Teilen verlängern';
  final left = share?.left.inMinutes ?? 0;
  final steps = _Steps.of(wish.minutes, shared: shared);

  if (shared && wish.tokenLimit != null) {
    throw const AisException(
      'Das Szenario ist schon geteilt; das Token-Limit ändert das Plugin '
      'dabei nicht. Zum Verlängern ohne „tokenLimit“ aufrufen. '
      '$_nothingChanged',
    );
  }
  if (!steps.fits(left)) {
    throw AisException(
      'So lange lässt AIS.chat nicht zu: höchstens '
      '${maxShareMinutes ~/ _day} Tage, und verlängern nur, solange weniger '
      'als ${extendableBelowMinutes ~/ _day} Tage übrig sind'
      '${shared ? ' (jetzt: ${share.remaining})' : ''}. $_nothingChanged',
    );
  }

  _TokenLimit? token;
  if (!shared) {
    final locked = await page.read(
      '${element(TestId.startShare)}.disabled || '
      '!!${element(TestId.tokenPointsSelect)}?.disabled',
    );
    if (locked == true) {
      throw const AisException(
        'AIS.chat lässt das Teilen hier gerade nicht zu (zum Beispiel, weil '
        'das Token-Guthaben aufgebraucht ist). $_nothingChanged',
      );
    }
    token = await _tokenLimit(
      page,
      wish.tokenLimit ?? defaultTokenLimitPercentage,
      step,
    );
  }
  final asked = wish.tokenLimit ?? defaultTokenLimitPercentage;
  final rounded = token != null && token.label != '${_number(asked)} %'
      ? 'Token-Limit: gewünscht ${_number(asked)} %, gewählt ${token.label}.'
      : null;
  final longer = steps.total != wish.minutes
      ? 'Die Dauer ${_span(wish.minutes)} bietet AIS.chat nicht genau an; '
            'gewählt: ${_span(steps.total)}.'
      : null;

  final title = shared ? 'Teilen verlängern' : 'Lernszenario teilen';
  await requireApproval(
    app,
    call: call,
    title: title,
    facts: [
      ...facts(
        action: title,
        scenario: 'Szenario: ${scenario.name} (Kennung $id)',
        before: Before(editor, editor.fields),
        values: const {},
      ),
      if (shared)
        'Verlängern um: ${_span(steps.total)} (${steps.description}), '
            'danach noch etwa ${_span(left + steps.total)}'
      else
        'Teilen-Dauer: ${_span(steps.total)} (${steps.description})',
      'Token-Limit: ${token?.label ?? 'unverändert'}',
      ?longer,
    ],
    aiSummary: aiSummary,
    publishes: true,
    cancelled: cancelled,
  );

  final record = WriteRecord('ais_teilen')..scenarioId = id;
  final open = [
    if (steps.start != null) 'Start ${_span(steps.start!)}',
    for (final extension in steps.extensions)
      'Verlängerung ${_span(extension)}',
  ];
  try {
    return await logged(app, call, record, () async {
      // The teacher may have taken a while.
      await openEditor(page, id, step);
      var now = (await readEditor(page, step)).share;
      if ((now != null) != shared) {
        throw const AisException(
          'Der Teilen-Status hat sich inzwischen geändert. $_nothingChanged',
        );
      }
      void confirmed(Share state) {
        now = state;
        record
          ..done.add(open.removeAt(0))
          ..shareEnd = 'bis ${state.until}';
      }

      if (steps.start case final int start) {
        await _start(page, start, token!, record, step);
        await openEditor(page, id, step);
        final state = (await readEditor(page, step)).share;
        if (state == null) _unclear(step);
        confirmed(state);
      }
      for (final extension in steps.extensions) {
        confirmed(await _extend(page, extension, now!, record, step));
      }
      final link = await studentLink(page, id, step);
      return {
        'kennung': id,
        'name': scenario.name,
        'schülerLink': link,
        'bis': now!.until,
        'dauer':
            '${shared ? 'verlängert um' : 'geteilt für'} ${_span(steps.total)}',
        'tokenLimit': token?.label ?? 'unverändert',
        if (rounded != null || longer != null)
          'hinweis': [?rounded, ?longer].join(' '),
        'editorLink': '${page.base.resolve('$editorPath/$id')}',
      };
    });
  } on WriteFailed catch (failed) {
    if (open.isEmpty) rethrow;
    final end = record.shareEnd;
    throw WriteFailed(
      failed.cause,
      '${failed.note}\n'
      '${end == null ? 'Ob geteilt ist, zeigt ais_lernszenario_lesen.' : 'Bestätigt geteilt $end.'} '
      'Es fehlen noch: ${open.join(', ')}.',
    );
  }
}

String _number(num value) =>
    value == value.roundToDouble() ? '${value.toInt()}' : '$value';

Never _unclear(String step) =>
    throw AisException('AIS.chat hat das nicht bestätigt (Schritt „$step“).');

Future<void> _start(
  AisPage page,
  int minutes,
  _TokenLimit token,
  WriteRecord record,
  String step,
) async {
  await _select(
    page,
    element(TestId.tokenPointsSelect),
    token.testId,
    step,
    TestId.tokenPointsSelect,
  );
  await _select(
    page,
    element(TestId.usageTimeSelect),
    '${TestIdPrefix.usageTimeOption.prefix}$minutes',
    step,
    TestId.usageTimeSelect,
  );
  record.started = true;
  await page.clickOnce(
    element(TestId.startShare),
    step: step,
    missing: TestId.startShare.id,
  );
  // AIS.chat goes on to the share page once the share exists.
  if (!await page.appears(
    'location.pathname.endsWith("/share") && !!${element(TestId.joinCode)}',
    page.stepTimeout,
  )) {
    _unclear(step);
  }
}

/// Extends the running share once and returns what the countdown then shows.
Future<Share> _extend(
  AisPage page,
  int minutes,
  Share before,
  WriteRecord record,
  String step,
) async {
  const confirm = TestId.addShareTimeConfirm;
  await _openDialog(page, TestId.addShareTime, confirm, step);
  await _select(
    page,
    _within(_dialogWith(confirm), TestId.usageTimeSelect),
    '${TestIdPrefix.usageTimeOption.prefix}$minutes',
    step,
    TestId.usageTimeSelect,
  );
  record.started = true;
  await page.clickOnce(element(confirm), step: step, missing: confirm.id);
  // The dialog stays open if AIS.chat refuses.
  if (!await page.appears('!${element(confirm)}', page.stepTimeout)) {
    _unclear(step);
  }
  // The countdown follows a moment later. It drops seconds (and counts down),
  // so a little less than the full step is enough.
  final expected = before.left + Duration(minutes: minutes - 2);
  final deadline = DateTime.now().add(page.stepTimeout);
  while (true) {
    final now = Share.parse(
      await page.read(
        '${element(TestId.countdownTimer)}?.getAttribute("aria-label")',
      ),
    );
    if (now != null && now.left >= expected) return now;
    if (DateTime.now().isAfter(deadline)) _unclear(step);
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

/// Stops the share of [scenario] after an approval.
Future<Map<String, Object?>> stopSharing(
  AisPage page,
  ScenarioSummary scenario, {
  required App app,
  required String? call,
  required Future<void> cancelled,
  String? aiSummary,
}) async {
  const step = 'Teilen beenden';
  final id = scenario.id;
  await openEditor(page, id, step);
  final share = (await readEditor(page, step)).share;
  if (share == null) {
    throw const AisException(
      'Dieses Lernszenario ist nicht geteilt. $_nothingChanged',
    );
  }
  await requireApproval(
    app,
    call: call,
    title: step,
    facts: [
      'Aktion: $step',
      'Szenario: ${scenario.name} (Kennung $id)',
      'Jetzt: ${shareStatus(share)}',
      'Der Schüler-Link gilt danach nicht mehr.',
    ],
    aiSummary: aiSummary,
    // It takes the chat away from the learners: asked on every level.
    publishes: true,
    cancelled: cancelled,
  );
  final record = WriteRecord('ais_teilen_beenden')..scenarioId = id;
  return logged(app, call, record, () async {
    await openEditor(page, id, step);
    const confirm = TestId.stopShareConfirm;
    await _openDialog(page, TestId.stopShare, confirm, step);
    record.started = true;
    await page.clickOnce(element(confirm), step: step, missing: confirm.id);
    if (!await page.appears(
      '!${element(confirm)} && !!${element(TestId.startShare)}',
      page.stepTimeout,
    )) {
      _unclear(step);
    }
    record
      ..done.add('Teilen beendet')
      ..shareEnd = 'beendet';
    return {
      'kennung': id,
      'name': scenario.name,
      'teilen': 'beendet',
      'editorLink': '${page.base.resolve('$editorPath/$id')}',
    };
  });
}
