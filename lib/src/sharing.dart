// Sharing a learning scenario with learners (ais_teilen): start and as many
// extensions as the wanted duration needs, or a higher token limit for a
// running share, under one approval; stopping it (ais_teilen_beenden). Every step is clicked once and confirmed by what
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
const _howLong = 'Wie lange? Bitte entweder „tage“ oder „minuten“ angeben.';

/// What the AI asks for.
class ShareWish {
  ShareWish._(this.minutes, this.tokenLimit);

  /// How long to share, or how much longer if already shared. Null: only the
  /// token limit of a running share changes.
  final int? minutes;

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
    final token = arguments['tokenLimit'];
    if (token != null && (token is! num || token <= 0 || token > 100)) {
      throw const AisException(
        '„tokenLimit“ ist ein Prozentwert bis höchstens 100.',
      );
    }
    if (days != null && minutes != null || (days ?? minutes ?? token) == null) {
      throw const AisException(_howLong);
    }
    final total = minutes ?? (days == null ? null : days * _day);
    if (total != null && total > maxShareMinutes) {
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

/// The value of AIS.chat a new share of [minutes] starts with.
int _startFor(int minutes) => shareStartMinutes.lastWhere(
  (value) => value <= minutes,
  orElse: () => shareStartMinutes.first,
);

/// The extensions adding up to [minutes], or to the next duration AIS.chat's
/// values can reach. Shortest first, so that AIS.chat still offers the last.
List<int> _extensionsFor(int minutes) {
  if (minutes <= 0) return const [];
  final shortest = shareExtendMinutes.first;
  var rest = (minutes + shortest - 1) ~/ shortest * shortest;
  final extensions = <int>[];
  for (final step in shareExtendMinutes.reversed) {
    while (rest >= step) {
      extensions.insert(0, step);
      rest -= step;
    }
  }
  return extensions;
}

/// Refuses [extensions] of a share with [left] to run that AIS.chat would not
/// take: it never runs longer than [maxShareMinutes] from now, and it is
/// extended only while less than [extendableBelowMinutes] are left. (A new
/// share always fits: before its last extension, time has already passed.)
void _checkExtensions(Share share, List<int> extensions) {
  if (extensions.isEmpty) return;
  // The countdown drops the seconds, AIS.chat counts a started minute.
  final left = share.left.inMinutes;
  final total = extensions.fold(0, (sum, step) => sum + step);
  if (left >= extendableBelowMinutes) {
    throw AisException(
      'AIS.chat verlängert erst wieder, wenn weniger als '
      '${extendableBelowMinutes ~/ _day} Tage übrig sind; jetzt sind es noch '
      '${share.remaining}. $_nothingChanged',
    );
  }
  if (left + 1 + total > maxShareMinutes ||
      left + total - extensions.last >= extendableBelowMinutes) {
    throw AisException(
      'So lange geht es nicht: AIS.chat teilt höchstens '
      '${maxShareMinutes ~/ _day} Tage ab jetzt, und jetzt sind noch '
      '${share.remaining} übrig. Möglich sind höchstens '
      '${(maxShareMinutes - left - 1) ~/ _day} Tage mehr. $_nothingChanged',
    );
  }
}

/// A choice the token select offers.
class _TokenLimit {
  const _TokenLimit(this.testId, this.label);
  final String testId;

  /// As the menu shows it, e.g. "25 %" or "30 % (Maximum)".
  final String label;

  num get percent => _percentOf(label);
}

num _percentOf(String label) =>
    num.parse(RegExp(r'\d+').firstMatch(label)?.group(0) ?? '0');

/// What to say if [token] is not the [asked] percentage.
String? _tokenHint(num asked, _TokenLimit token, {required bool wished}) {
  if (token.percent == asked) return null;
  final start =
      'Token-Limit: ${wished ? 'gewünscht' : 'Standard'} ${_number(asked)} %';
  return token.percent > asked
      ? '$start, gewählt ${token.label}.'
      : '$start, so viel Guthaben ist nicht mehr frei; '
            'gewählt: ${token.label}.';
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

/// The smallest value the select [trigger] offers of at least [wanted]
/// percent, else the rest of the budget ("Maximum").
Future<_TokenLimit> _tokenLimit(
  AisPage page,
  String trigger,
  num wanted,
  String step,
) async {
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

/// The dialog that raises the token limit of a running share.
final _tokenDialog =
    '[...document.querySelectorAll(\'$openDialog\')].find((dialog) => '
    'dialog.querySelector(\'[data-testid="${TestId.tokenPointsSelect.id}"]\'))';

/// The limit the running share shows.
Future<String> _currentTokenLimit(AisPage page, String step) async =>
    (await page.waitFor(
          '${element(TestId.tokenPointsSelect)}?.textContent.trim() || null',
          step: step,
          missing: TestId.tokenPointsSelect.id,
        ))!
        as String;

Future<void> _openTokenDialog(AisPage page, String step) async {
  const button = TestId.adjustTokenLimit;
  await page.clickOnce(element(button), step: step, missing: button.id);
  await page.waitFor(
    '!!($_tokenDialog)',
    step: step,
    missing: TestId.tokenPointsSelect.id,
  );
}

/// The higher limit to set for a running share, or null if it has [wanted]
/// percent already. Writes nothing.
Future<_TokenLimit?> _higherTokenLimit(
  AisPage page,
  num wanted,
  String current,
  String step,
) async {
  final now = _percentOf(current);
  if (wanted == now) return null;
  if (wanted < now) {
    throw AisException(
      'Das Token-Limit eines laufenden Teilens lässt AIS.chat nur erhöhen '
      '(jetzt: $current). $_nothingChanged',
    );
  }
  final offered = await page.read(
    '!${element(TestId.adjustTokenLimit)}.disabled',
  );
  if (offered != true) {
    throw AisException(
      'AIS.chat bietet hier kein höheres Token-Limit an (jetzt: $current). '
      '$_nothingChanged',
    );
  }
  await _openTokenDialog(page, step);
  return _tokenLimit(
    page,
    _within(_tokenDialog, TestId.tokenPointsSelect),
    wanted,
    step,
  );
}

/// One write of a share. [label] names it, [run] does it and returns what
/// AIS.chat then shows of the share's time.
typedef _Write = ({String label, Future<Share> Function(Share? now) run});

/// Shares [scenario], extends its share or raises its token limit, after one
/// approval.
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
  final minutes = wish.minutes;

  var title = step;
  final int? start;
  final List<int> extensions;
  _TokenLimit? token;
  String? current;
  if (share == null) {
    if (minutes == null) throw const AisException(_howLong);
    start = _startFor(minutes);
    extensions = _extensionsFor(minutes - start);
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
      element(TestId.tokenPointsSelect),
      wish.tokenLimit ?? defaultTokenLimitPercentage,
      step,
    );
  } else {
    title = step = minutes == null
        ? 'Token-Limit erhöhen'
        : 'Teilen verlängern';
    start = null;
    extensions = _extensionsFor(minutes ?? 0);
    _checkExtensions(share, extensions);
    if (wish.tokenLimit case final wanted?) {
      current = await _currentTokenLimit(page, step);
      token = await _higherTokenLimit(page, wanted, current, step);
      if (token == null && minutes == null) {
        throw AisException(
          'Das Token-Limit steht schon auf $current. $_nothingChanged',
        );
      }
    }
  }
  final total = extensions.fold(start ?? 0, (sum, step) => sum + step);
  final asked = wish.tokenLimit ?? defaultTokenLimitPercentage;
  final rounded = token == null
      ? null
      : _tokenHint(asked, token, wished: wish.tokenLimit != null);
  final longer = minutes != null && total != minutes
      ? 'Die Dauer ${_span(minutes)} bietet AIS.chat nicht genau an; '
            'gewählt: ${_span(total)}.'
      : null;
  final description = [
    if (start != null) 'Start ${_span(start)}',
    for (final extension in extensions) 'Verlängerung ${_span(extension)}',
  ].join(', ');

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
      if (share == null)
        'Teilen-Dauer: ${_span(total)} ($description)'
      else if (minutes != null)
        'Verlängern um: ${_span(total)} ($description), danach noch etwa '
            '${_span(share.left.inMinutes + total)}',
      if (token == null)
        'Token-Limit: unverändert'
      else if (current != null)
        'Token-Limit (neu): ${token.label} (bisher $current)'
      else
        'Token-Limit: ${token.label}',
      ?rounded,
      ?longer,
    ],
    aiSummary: aiSummary,
    cancelled: cancelled,
  );

  final record = WriteRecord('ais_teilen')..scenarioId = id;
  final writes = <_Write>[
    if ((start, token) case (final int start, final _TokenLimit token))
      (
        label: 'Start ${_span(start)}',
        run: (_) async {
          await _start(page, start, token, record, step);
          await openEditor(page, id, step);
          return (await readEditor(page, step)).share ?? _unclear(step);
        },
      )
    else if (token case final higher?)
      (
        label: 'Token-Limit ${higher.label}',
        run: (_) => _raiseTokenLimit(page, id, higher, record, step),
      ),
    for (final extension in extensions)
      (
        label: 'Verlängerung ${_span(extension)}',
        run: (now) =>
            _extend(page, extension, now ?? _unclear(step), record, step),
      ),
  ];
  final open = [for (final write in writes) write.label];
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
      for (final write in writes) {
        final state = now = await write.run(now);
        open.removeAt(0);
        record
          ..done.add(write.label)
          ..shareEnd = 'bis ${state.until}';
      }
      final end = now ?? _unclear(step);
      final link = await studentLink(page, id, step);
      return {
        'kennung': id,
        'name': scenario.name,
        'schülerLink': link,
        'bis': end.until,
        if (minutes != null)
          'dauer':
              '${shared ? 'verlängert um' : 'geteilt für'} ${_span(total)}',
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

/// Raises the token limit of the running share and reads it back.
Future<Share> _raiseTokenLimit(
  AisPage page,
  String id,
  _TokenLimit token,
  WriteRecord record,
  String step,
) async {
  await openEditor(page, id, step);
  await _openTokenDialog(page, step);
  await _select(
    page,
    _within(_tokenDialog, TestId.tokenPointsSelect),
    token.testId,
    step,
    TestId.tokenPointsSelect,
  );
  record.started = true;
  await page.clickOnce(
    "[...$_tokenDialog.querySelectorAll('button')].at(-1)",
    step: step,
    missing: TestId.tokenPointsSelect.id,
  );
  // The dialog stays open if AIS.chat refuses.
  if (!await page.appears('!($_tokenDialog)', page.stepTimeout)) {
    _unclear(step);
  }
  await openEditor(page, id, step);
  final now = (await readEditor(page, step)).share;
  if (now == null ||
      _percentOf(await _currentTokenLimit(page, step)) != token.percent) {
    _unclear(step);
  }
  return now;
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
      'Schüler-Link und Teilnahme-Code gelten danach für immer nicht mehr; '
          'neues Teilen erzeugt neue.',
    ],
    aiSummary: aiSummary,
    // The link and its code cannot be brought back: asked on every level.
    destroys: true,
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
