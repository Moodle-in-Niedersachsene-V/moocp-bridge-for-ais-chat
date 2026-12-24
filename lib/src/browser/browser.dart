// An installed Edge, Chrome or Chromium with a throwaway profile, driven over
// the CDP pipe. Its one page has an in-memory context, so cookies stay off the
// disk. The sign-in uses it with a window; later the page control uses
// it headless.
//
// Search order and switches follow moocp (lib/plattform/browser_art.dart and
// browser_suche.dart), AGPLv3.
import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../errors.dart';
import 'cdp_pipe.dart';
import 'process.dart';
import 'unix.dart';
import 'windows.dart';

/// A script on the page threw, or the page changed under it.
class ScriptFailed extends AisException {
  const ScriptFailed()
    : super('Die Seite von AIS.chat konnte nicht gelesen werden.');
}

/// Paths of the installed browsers, the preferred one first.
Iterable<String> findBrowsers() sync* {
  final environment = Platform.environment;
  if (Platform.isWindows) {
    for (final relative in [
      r'Microsoft\Edge\Application\msedge.exe',
      r'Google\Chrome\Application\chrome.exe',
    ]) {
      for (final variable in [
        'ProgramFiles(x86)',
        'ProgramFiles',
        'LOCALAPPDATA',
      ]) {
        final root = environment[variable];
        if (root == null) continue;
        final path = p.join(root, relative);
        if (File(path).existsSync()) yield path;
      }
    }
    return;
  }
  if (Platform.isMacOS) {
    for (final name in ['Microsoft Edge', 'Google Chrome', 'Chromium']) {
      for (final folder in [
        '/Applications',
        p.join(environment['HOME'] ?? '', 'Applications'),
      ]) {
        final path = p.join(folder, '$name.app', 'Contents', 'MacOS', name);
        if (File(path).existsSync()) yield path;
      }
    }
    return;
  }
  final folders = [
    ...(environment['PATH'] ?? '').split(':').where((d) => d.isNotEmpty),
    '/usr/bin',
    '/opt/google/chrome',
    '/opt/microsoft/msedge',
  ];
  // Snap and Flatpak Chromium cannot read the profile and are left out.
  for (final name in [
    'microsoft-edge',
    'microsoft-edge-stable',
    'google-chrome',
    'google-chrome-stable',
    'chromium',
    'chromium-browser',
  ]) {
    for (final folder in folders) {
      final path = p.join(folder, name);
      if (File(path).existsSync()) yield path;
    }
  }
}

/// A running browser with one page.
class Browser {
  Browser._(this._profile);

  /// Set once at the start of the plugin ([Config.exitTimeout]).
  static Duration exitTimeout = const Duration(seconds: 1);

  final Directory _profile;
  BrowserProcess? _process;
  CdpPipe? _pipe;
  late final String _target;
  late final String _session;
  final _closed = Completer<void>();
  final _navigations = StreamController<Uri>();
  Future<void>? _closing;

  /// Every navigation of the top frame. Buffers until someone listens.
  Stream<Uri> get navigations => _navigations.stream;

  /// Completes when the page or the browser is gone.
  Future<void> get closed => _closed.future;

  /// Starts a browser with an empty page. One that does not start (a broken
  /// installation, a forbidding policy) is passed over for the next. On failure
  /// nothing is left over.
  static Future<Browser> launch({required bool headless}) async {
    (Object, StackTrace)? failure;
    // A set: several folders of PATH may name the same program.
    for (final program in findBrowsers().toSet()) {
      final browser = Browser._(
        await Directory.systemTemp.createTemp('ais-profile-'),
      );
      try {
        await browser._start(program, headless);
        return browser;
      } catch (error, stack) {
        await browser.close();
        failure = (error, stack);
      }
    }
    if (failure != null) Error.throwWithStackTrace(failure.$1, failure.$2);
    throw const AisException(
      'Kein passender Browser gefunden. Bitte Microsoft Edge, Google Chrome '
      'oder Chromium installieren.',
    );
  }

  Future<void> _start(String program, bool headless) async {
    final arguments = [
      if (headless) '--headless=new',
      '--remote-debugging-pipe',
      '--user-data-dir=${_profile.path}',
      '--no-first-run',
      '--no-default-browser-check',
      '--disable-extensions',
      '--disable-sync',
      '--disable-default-apps',
      '--disable-component-update',
      '--password-store=basic',
      if (Platform.isMacOS) '--use-mock-keychain',
      '--window-size=1000,900',
      'about:blank',
    ];
    final process = _process = Platform.isWindows
        ? await startWindowsBrowser(program, arguments)
        : await startUnixBrowser(program, arguments, _profile);
    final pipe = _pipe = CdpPipe(process.input, process.send);
    unawaited(pipe.ended.then((_) => _gone()));

    // The page lives in a browser context of its own, which keeps cookies and
    // all other storage in memory: nothing of it reaches the profile on disk.
    final context = await pipe.send('Target.createBrowserContext');
    _target =
        '${(await pipe.send('Target.createTarget', {'url': 'about:blank', 'browserContextId': context['browserContextId'], 'newWindow': true}))['targetId']}';
    await _closeFirstPage(pipe);
    final attached = await pipe.send('Target.attachToTarget', {
      'targetId': _target,
      'flatten': true,
    });
    _session = '${attached['sessionId']}';

    pipe.events.listen((event) {
      final params = event['params'] as Map?;
      if (event['method'] == 'Target.targetDestroyed' &&
          params?['targetId'] == _target) {
        _gone();
      } else if (event['method'] == 'Page.frameNavigated' &&
          event['sessionId'] == _session) {
        final frame = params?['frame'] as Map?;
        if (frame == null || frame['parentId'] != null) return;
        final url = Uri.tryParse('${frame['url']}');
        if (url != null && !_navigations.isClosed) _navigations.add(url);
      }
    });
    await pipe.send('Target.setDiscoverTargets', {'discover': true});
    await _send('Page.enable');
  }

  /// Closes the page of the default context, which would store on disk. It
  /// appears shortly after the start.
  Future<void> _closeFirstPage(CdpPipe pipe) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (true) {
      final targets = await pipe.send('Target.getTargets');
      final first = (targets['targetInfos'] as List)
          .cast<Map<Object?, Object?>>()
          .where((t) => t['type'] == 'page' && t['targetId'] != _target)
          .firstOrNull;
      if (first != null) {
        await pipe.send('Target.closeTarget', {'targetId': first['targetId']});
        return;
      }
      if (DateTime.now().isAfter(deadline)) {
        throw const AisException('Der Browser zeigt keine Seite.');
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  void _gone() {
    if (!_closed.isCompleted) _closed.complete();
  }

  Future<Map<String, dynamic>> _send(
    String method, [
    Map<String, Object?> params = const {},
  ]) => _pipe!.send(method, params, _session);

  Future<void> navigate(Uri url) async {
    final result = await _send('Page.navigate', {'url': '$url'});
    if (result['errorText'] != null) {
      throw AisException(
        'Die Seite ${url.host} ist nicht erreichbar (${result['errorText']}).',
      );
    }
  }

  /// The cookies the browser would send to [url], as CDP describes them.
  Future<List<Map<String, dynamic>>> cookies(Uri url) async {
    final result = await _send('Network.getCookies', {
      'urls': ['$url'],
    });
    return (result['cookies'] as List).cast<Map<String, dynamic>>();
  }

  /// Puts the cookies of a session (as [cookies] returned them) into this
  /// browser, for [url].
  Future<void> setCookies(List<Map<String, dynamic>> cookies, Uri url) async {
    await _send('Network.setCookies', {
      'cookies': [
        for (final c in cookies)
          {
            'name': c['name'],
            'value': c['value'],
            'path': c['path'],
            // A host-only cookie has no leading dot and must be set by url:
            // naming the domain would widen it (and break `__Host-`).
            if ('${c['domain']}'.startsWith('.'))
              'domain': c['domain']
            else
              'url': '$url',
            'secure': c['secure'],
            'httpOnly': c['httpOnly'],
            'sameSite': ?c['sameSite'],
            // -1 marks a session cookie.
            if (c['expires'] case final num e when e > 0) 'expires': e,
          },
      ],
    });
  }

  /// The value of the JavaScript [expression] on the page, as JSON.
  Future<Object?> evaluate(String expression) async {
    final Map<String, dynamic> result;
    try {
      result = await _send('Runtime.evaluate', {
        'expression': expression,
        'returnByValue': true,
      });
    } on AisException catch (error) {
      // "Execution context was destroyed" and the like.
      if (error.message.startsWith('Browser: ')) throw const ScriptFailed();
      rethrow;
    }
    if (result['exceptionDetails'] != null) throw const ScriptFailed();
    return (result['result'] as Map?)?['value'];
  }

  /// A click of the left mouse button at [x], [y] of the viewport.
  Future<void> click(num x, num y) async {
    for (final type in ['mouseMoved', 'mousePressed', 'mouseReleased']) {
      await _send('Input.dispatchMouseEvent', {
        'type': type,
        'x': x,
        'y': y,
        if (type != 'mouseMoved') ...{'button': 'left', 'clickCount': 1},
      });
    }
  }

  Future<void> pressEscape() => _press('Escape', 27);

  Future<void> pressEnter() => _press('Enter', 13);

  Future<void> pressBackspace() => _press('Backspace', 8);

  Future<void> _press(String key, int code) async {
    for (final type in ['keyDown', 'keyUp']) {
      await _send('Input.dispatchKeyEvent', {
        'type': type,
        'key': key,
        'code': key,
        'windowsVirtualKeyCode': code,
        if (key == 'Enter' && type == 'keyDown') 'text': '\r',
      });
    }
  }

  /// Types [text] over the selection of the focused field.
  Future<void> insertText(String text) =>
      _send('Input.insertText', {'text': text});

  /// Chooses the files at [paths] in the file input [expression] points to.
  Future<void> setFiles(String expression, List<String> paths) async {
    final result = await _send('Runtime.evaluate', {'expression': expression});
    final object = (result['result'] as Map?)?['objectId'];
    if (object == null) throw const ScriptFailed();
    await _send('DOM.setFileInputFiles', {'files': paths, 'objectId': object});
  }

  /// Ends the browser and deletes its profile. May be called repeatedly. Fast:
  /// moocp kills the plugin three seconds after it asked it to end.
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    final pipe = _pipe;
    final process = _process;
    if (process != null) {
      try {
        await pipe?.send('Browser.close').timeout(const Duration(seconds: 1));
        await process.exited.timeout(exitTimeout);
      } on Object {
        // Then the hard way.
      }
      await process.kill();
    }
    await pipe?.close();
    _gone();
    // Not awaited: without a listener, close() never completes.
    unawaited(_navigations.close());
    // Child processes may still be writing for a moment.
    for (var attempt = 0; attempt < 20; attempt++) {
      try {
        if (!_profile.existsSync()) return;
        await _profile.delete(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  }
}
