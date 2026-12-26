// Starts the plugin program the way moocp does (port on the command line, key
// in the environment), with the played app and the played AIS.chat behind it,
// and speaks MCP to it over Streamable HTTP. Every plugin gets its own TMPDIR,
// so a test can see that browser and profile are gone.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'fake_ais.dart';
import 'fake_app.dart';

export 'fake_ais.dart';
export 'fake_app.dart';

const testKey = 'testschluessel-0123456789';

/// The plugin compiled once per test file: starting from source would compile
/// it again for every test.
Future<String> compiledPlugin() => _compiled ??= () async {
  final target = 'build/test/ais-$pid-${identityHashCode(Object())}.dill';
  await Directory('build/test').create(recursive: true);
  final result = await Process.run(Platform.resolvedExecutable, [
    'compile',
    'kernel',
    'bin/ais.dart',
    '-o',
    target,
  ]);
  if (result.exitCode != 0) fail('compile failed: ${result.stderr}');
  return File(target).absolute.path;
}();
Future<String>? _compiled;

class Plugin {
  Plugin._(this.process, this._port, this.tmp, this.app, this.ais);

  final Process process;
  final int _port;

  /// The plugin's temporary directory: browser profiles appear here.
  final Directory tmp;
  final FakeApp app;
  final FakeAis ais;

  final errorOutput = StringBuffer();
  bool _ownsDoubles = true;
  String? _session;
  int _id = 0;

  /// Starts the plugin and registers its cleanup. [loginTimeout] shortens the
  /// four minutes the teacher has.
  static Future<Plugin> start({
    Duration? loginTimeout,
    Duration? stepTimeout,
    Duration? keepAlive,
    Map<String, String> environment = const {},
    Plugin? after,
  }) async {
    final ais = after?.ais ?? await FakeAis.start();
    final app = after?.app ?? await FakeApp.start(testKey);
    // Short path: Chrome puts a socket below TMPDIR (107 characters at most).
    final tmp = await Directory.systemTemp.createTemp('ais-');
    final port = await _freePort();
    final built = Platform.environment['AIS_PROGRAM'];
    final process = await Process.start(
      built ?? Platform.resolvedExecutable,
      [if (built == null) await compiledPlugin(), '--port', '$port'],
      environment: {
        'MOOCP_PLUGIN_SCHLUESSEL': testKey,
        // Never the real AIS.chat.
        'AIS_TEST_URL': '${ais.address}',
        'AIS_TEST_HEADLESS': '1',
        if (loginTimeout != null)
          'AIS_TEST_LOGIN_TIMEOUT_MS': '${loginTimeout.inMilliseconds}',
        if (stepTimeout != null)
          'AIS_TEST_STEP_TIMEOUT_MS': '${stepTimeout.inMilliseconds}',
        if (keepAlive != null)
          'AIS_TEST_KEEPALIVE_MS': '${keepAlive.inMilliseconds}',
        'TMPDIR': tmp.path,
        ...environment,
      },
    );
    final plugin = Plugin._(process, port, tmp, app, ais)
      .._ownsDoubles = after == null;
    process.stdout.drain<void>();
    process.stderr.transform(utf8.decoder).listen(plugin.errorOutput.write);
    addTearDown(plugin._dispose);
    return plugin;
  }

  /// [start] plus `initialize`.
  static Future<Plugin> connected({
    Duration? loginTimeout,
    Duration? stepTimeout,
    Duration? keepAlive,
    Map<String, String> environment = const {},
  }) async {
    final plugin = await start(
      loginTimeout: loginTimeout,
      stepTimeout: stepTimeout,
      keepAlive: keepAlive,
      environment: environment,
    );
    await plugin.initialize();
    return plugin;
  }

  /// moocp ends and starts again: the same app and AIS.chat, a new plugin.
  Future<Plugin> restarted({Duration? stepTimeout}) async {
    await process.stdin.close();
    expect(await process.exitCode, 0);
    final next = await start(after: this, stepTimeout: stepTimeout);
    await next.initialize();
    return next;
  }

  Future<Map<String, dynamic>> initialize() async {
    final result = await rpc('initialize', {
      'protocolVersion': '2025-06-18',
      'capabilities': {
        'experimental': {
          'moocp': {'schnittstelle': 3, 'adresse': '${app.address}'},
        },
      },
      'clientInfo': {'name': 'test', 'version': '1'},
    });
    await rpc('notifications/initialized', null);
    return result;
  }

  /// Triggers a named action, as the teacher's click or the AI does.
  Future<Map<String, dynamic>> action(String id) => rpc('moocp/aktion', {
    'kennung': id,
    '_meta': {'moocp/aufruf': testCallToken, 'moocp/profil': 'moodle'},
  });

  /// Calls a tool the way moocp passes the AI's call on.
  Future<Map<String, dynamic>> tool(
    String name, [
    Map<String, Object?> arguments = const {},
  ]) => rpc('tools/call', {
    'name': name,
    'arguments': arguments,
    '_meta': {'moocp/aufruf': testCallToken, 'moocp/profil': 'moodle'},
  });

  /// The JSON a successful tool call answered with.
  Future<Map<String, dynamic>> answer(
    String name, [
    Map<String, Object?> arguments = const {},
  ]) async {
    final result = await tool(name, arguments);
    expect(result['isError'], isNot(true), reason: '$result $errorOutput');
    return jsonDecode(textOf(result)) as Map<String, dynamic>;
  }

  static String textOf(Map<String, dynamic> result) =>
      ((result['content'] as List).single as Map)['text'] as String;

  /// The id of the request sent last.
  int get lastId => _id;

  /// Cancels a request, as moocp does when the AI gives up.
  Future<void> cancel(int id) =>
      rpc('notifications/cancelled', {'requestId': id});

  Future<void> cancelLast() => cancel(_id);

  /// Sends a JSON-RPC message and returns its result.
  Future<Map<String, dynamic>> rpc(
    String method,
    Map<String, Object?>? params, {
    String key = testKey,
  }) async {
    final notification = method.startsWith('notifications/');
    final body = {
      'jsonrpc': '2.0',
      'method': method,
      'params': ?params,
      if (!notification) 'id': ++_id,
    };
    final client = HttpClient();
    try {
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      HttpClientResponse response;
      while (true) {
        try {
          final request = await client.postUrl(
            Uri.parse('http://127.0.0.1:$_port/mcp'),
          );
          request.headers
            ..contentType = ContentType.json
            ..set('accept', 'application/json, text/event-stream')
            ..set('authorization', 'Bearer $key');
          if (_session != null) {
            request.headers.set('mcp-session-id', _session!);
          }
          request.add(utf8.encode(jsonEncode(body)));
          response = await request.close();
          break;
        } on SocketException {
          if (DateTime.now().isAfter(deadline)) {
            fail('the plugin does not listen: $errorOutput');
          }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
      _session = response.headers.value('mcp-session-id') ?? _session;
      final text = await utf8.decoder.bind(response).join();
      if (response.statusCode != HttpStatus.ok || text.isEmpty) {
        return {'_status': response.statusCode};
      }
      final json = jsonDecode(text) as Map<String, dynamic>;
      if (json['error'] != null) return {'_error': json['error']};
      return (json['result'] as Map).cast<String, dynamic>();
    } finally {
      client.close(force: true);
    }
  }

  /// The browser processes working in this plugin's TMPDIR (Linux).
  List<int> browserProcesses() => [
    for (final entry in Directory('/proc').listSync())
      if (int.tryParse(p.basename(entry.path)) case final pid?)
        if (pid != process.pid && _commandLine(pid).contains('${tmp.path}/'))
          pid,
  ];

  static String _commandLine(int pid) {
    try {
      return utf8.decode(
        File('/proc/$pid/cmdline').readAsBytesSync(),
        allowMalformed: true,
      );
    } on FileSystemException {
      return '';
    }
  }

  /// The teacher closes the sign-in browser: ends the one browser process of
  /// this test that is not a helper (`--type=`).
  void closeBrowserWindow() {
    for (final pid in browserProcesses()) {
      if (!_commandLine(pid).contains('--type=') &&
          _commandLine(pid).contains('--remote-debugging-pipe')) {
        Process.killPid(pid);
      }
    }
  }

  /// Browser and throwaway profile must disappear.
  Future<void> expectNoBrowserLeft() async {
    await until(
      () => browserProcesses().isEmpty && _profiles().isEmpty,
      'browser or profile left: ${browserProcesses()} ${_profiles()}',
    );
  }

  List<String> _profiles() => [
    for (final e in tmp.listSync())
      if (p.basename(e.path).startsWith('ais-profile-')) e.path,
  ];

  Future<void> _dispose() async {
    process.kill();
    await process.exitCode.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        process.kill(ProcessSignal.sigkill);
        return -1;
      },
    );
    try {
      await until(() => browserProcesses().isEmpty, 'browser left behind');
    } finally {
      if (_ownsDoubles) {
        await app.close();
        await ais.close();
      }
      if (tmp.existsSync()) await tmp.delete(recursive: true);
    }
  }

  static Future<int> _freePort() async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    return port;
  }
}

/// Waits until [condition] holds, failing with [reason] after a minute.
/// Generous: a browser start takes long on a loaded machine.
Future<void> until(bool Function() condition, String reason) async {
  final deadline = DateTime.now().add(const Duration(seconds: 60));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail(reason);
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}
