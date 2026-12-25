// Page control: one headless browser with a fresh profile and the session's
// cookies per tool call. Elements are addressed by data-testid (testids.dart);
// a small wait-and-retry help replaces auto-wait, because AIS.chat is only
// usable after React has hydrated the page.
import 'dart:async';
import 'dart:convert';

import 'browser/browser.dart';
import 'errors.dart';
import 'session.dart';
import 'testids.dart';

/// An expected element of AIS.chat is not there: the call ends at once.
class PageChanged extends AisException {
  PageChanged(this.step, this.missing)
    : super(
        'AIS.chat hat sich geändert, Plugin-Update nötig (Schritt „$step“).',
      );

  final String step;

  /// The testid (or other anchor) that was not found.
  final String missing;
}

/// AIS.chat sent the browser to /login in the middle of a call.
class SessionExpired extends AisException {
  const SessionExpired()
    : super(
        'Die Sitzung bei AIS.chat ist abgelaufen. Beim nächsten Aufruf können '
        'Sie sich neu anmelden.',
      );
}

/// Opens pages and closes every browser that is left when the plugin ends.
class Pages {
  Pages({
    required this.base,
    required this.headless,
    required this.stepTimeout,
  });

  final Uri base;
  final bool headless;

  /// How long an element may take to appear or react.
  final Duration stepTimeout;

  final _open = <Browser>{};
  var _closed = false;

  /// Runs [use] on a new browser signed in with [session]. The browser and its
  /// profile are gone afterwards, also if [cancelled] completes.
  Future<T> run<T>(
    Session session,
    Future<T> Function(AisPage page) use, {
    Future<void>? cancelled,
  }) async {
    final browser = await Browser.launch(headless: headless);
    _open.add(browser);
    var done = false;
    unawaited(
      cancelled?.then((_) {
        if (!done) return browser.close();
      }),
    );
    try {
      if (_closed) throw const AisException('Das Plugin wird beendet.');
      await browser.setCookies(session.cookies, base);
      return await use(AisPage._(browser, this));
    } finally {
      done = true;
      await browser.close();
      _open.remove(browser);
    }
  }

  Future<void> close() async {
    _closed = true;
    await Future.wait([for (final browser in _open.toList()) browser.close()]);
  }
}

/// The page of one call. Scripts see `byId(testid)`, `allById(testid)` and
/// `byLabel(label)`.
class AisPage {
  AisPage._(this._browser, this._pages);

  final Browser _browser;
  final Pages _pages;

  Uri get base => _pages.base;

  /// How long an element may take to appear or react.
  Duration get stepTimeout => _pages.stepTimeout;

  Future<void> open(String path) async {
    // Marks the old document, so that nothing of it is taken for the new one.
    await _browser.evaluate('window.__aisOld = true');
    await _browser.navigate(base.resolve(path));
  }

  /// The value of the JavaScript [expression] on the current page.
  Future<Object?> read(String expression) => _evaluate(expression);

  Future<Object?> _evaluate(String expression) =>
      _browser.evaluate(_script(expression));

  String _script(String expression) =>
      '''
(() => {
  const byId = (id) => document.querySelector('[data-testid="' + id + '"]');
  const allById = (id, root = document) =>
    [...root.querySelectorAll('[data-testid="' + id + '"]')];
  const byLabel = (label) =>
    document.querySelector('[aria-label="' + label + '"]');
  return ($expression);
})()''';

  /// Waits until [expression] is truthy and returns its value. Otherwise the
  /// page has changed: [missing] names what was expected.
  Future<Object?> waitFor(
    String expression, {
    required String step,
    required String missing,
  }) async {
    final value = await _poll(expression, _pages.stepTimeout);
    if (value != null) return value;
    final status = await _evaluate(
      "performance.getEntriesByType('navigation')[0]?.responseStatus ?? 0",
    );
    if (status is int && status >= 400) {
      throw AisException(
        'AIS.chat antwortet mit HTTP $status (Schritt „$step“).',
      );
    }
    throw PageChanged(step, missing);
  }

  /// Waits for the element of [id]; [condition] may look at it as `el`.
  Future<void> waitForId(
    TestId id, {
    required String step,
    String condition = 'true',
  }) => waitFor(
    '((el) => !!el && !!($condition))(byId(${jsonEncode(id.id)}))',
    step: step,
    missing: id.id,
  );

  /// Clicks the element of [id] until [done] (seeing it as `el`) holds: before
  /// hydration a click is lost. Only for clicks that change nothing in
  /// AIS.chat; a write is clicked once.
  Future<void> clickUntil(
    TestId id,
    String done, {
    required String step,
  }) async {
    final check = '((el) => !!el && !!($done))(byId(${jsonEncode(id.id)}))';
    final deadline = DateTime.now().add(_pages.stepTimeout);
    while (await _poll(check, Duration.zero) == null) {
      if (DateTime.now().isAfter(deadline)) throw PageChanged(step, id.id);
      await clickOnce('byId(${jsonEncode(id.id)})', step: step, missing: id.id);
      await _poll(check, const Duration(seconds: 1));
    }
  }

  /// One real click on [element] (a JavaScript expression), as soon as it can
  /// be clicked. For writes: never repeated. The page must be hydrated.
  Future<void> clickOnce(
    String element, {
    required String step,
    required String missing,
  }) async {
    // The middle of the element, once nothing covers it.
    final point = await waitFor(
      '''
((el) => {
  if (!el || el.disabled || el.closest('[inert]')) return null;
  el.scrollIntoView({block: 'center', inline: 'center'});
  const box = el.getBoundingClientRect();
  if (!box.width || !box.height) return null;
  const x = box.x + box.width / 2, y = box.y + box.height / 2;
  return el.contains(document.elementFromPoint(x, y)) ? [x, y] : null;
})($element)''',
      step: step,
      missing: missing,
    );
    final [x, y] = point! as List;
    await _browser.click(x as num, y as num);
  }

  /// Replaces the content of the text field [element] by [text]. The field
  /// keeps the focus; [blur] leaves it, which saves in the editor.
  Future<void> type(
    String element,
    String text, {
    required String step,
    required String missing,
  }) async {
    await waitFor(
      '((el) => !!el && !el.disabled && (el.focus(), el.select(), true))'
      '($element)',
      step: step,
      missing: missing,
    );
    if (text.isEmpty) {
      await _browser.pressBackspace();
    } else {
      await _browser.insertText(text);
    }
  }

  Future<void> blur() => _evaluate('document.activeElement?.blur()');

  Future<void> pressEnter() => _browser.pressEnter();

  /// Chooses local files in the file input [element].
  Future<void> setFiles(
    String element,
    List<String> paths, {
    required String step,
    required String missing,
  }) async {
    await waitFor('!!($element)', step: step, missing: missing);
    await _browser.setFiles(_script(element), paths);
  }

  /// Whether [expression] becomes truthy within [timeout].
  Future<bool> appears(String expression, Duration timeout) async =>
      await _poll('!!($expression)', timeout) != null;

  Future<void> pressEscape() => _browser.pressEscape();

  /// The value of [expression] once it is truthy, or null after [timeout].
  Future<Object?> _poll(String expression, Duration timeout) async {
    final deadline = DateTime.now().add(timeout);
    while (true) {
      try {
        final result = await _evaluate(
          'window.__aisOld ? null : location.pathname.startsWith("/login") '
          '? {aisLogin: true} : ($expression)',
        );
        if (result is Map && result['aisLogin'] == true) {
          throw const SessionExpired();
        }
        if (result != null && result != false) return result;
      } on ScriptFailed {
        // The page is just changing.
      }
      if (!DateTime.now().isBefore(deadline)) return null;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}
