// Checks an unpacked plugin folder the way a teacher's computer runs it, with
// no Dart source around: the content of the folder, the start as moocp starts
// it (port, key), the tools, a sign-in in a headless browser and one page of
// AIS.chat, and a clean end. AIS.chat and the moocp app are played here; the
// real AIS.chat is never contacted. Pattern: tool/smoke.dart of the context
// plugin of moocp.
//
//   dart run tool/smoke.dart <plugin folder>
//
// Nothing is written into the folder. The release workflow runs it on every
// system after unpacking the archive; it needs Edge, Chrome or Chromium.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _key = 'smoke-schluessel-0123456789';

const _tools = [
  'ais_lernszenarien',
  'ais_lernszenario_aendern',
  'ais_lernszenario_duplizieren',
  'ais_lernszenario_lesen',
  'ais_material_entfernen',
  'ais_material_hinzufuegen',
  'ais_teilen',
  'ais_teilen_beenden',
];

class _Failed implements Exception {
  _Failed(this.reason);
  final String reason;
}

Never _fail(String reason) => throw _Failed(reason);

void _check(bool condition, String reason) {
  if (!condition) _fail(reason);
}

void _ok(String text) => stdout.writeln('ok: $text');

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln('Call: dart run tool/smoke.dart <plugin folder>');
    exit(2);
  }
  try {
    await _smoke(Directory(arguments.single).absolute.path);
    stdout.writeln('SMOKE TEST PASSED');
    exit(0);
  } on _Failed catch (failed) {
    stderr.writeln('SMOKE TEST FAILED: ${failed.reason}');
    exit(1);
  }
}

Future<void> _smoke(String folder) async {
  File file(String path) => File('$folder/$path');

  // 1. Content.
  _check(file('plugin.json').existsSync(), 'plugin.json is missing in $folder');
  final json = jsonDecode(
    file('plugin.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  _check(
    json['apiVersion'] == 3 && json['tools'] == true,
    'plugin.json must declare interface 3 and tools',
  );
  _check(file('LICENSE').existsSync(), 'LICENSE is missing');
  final program = file(json['program'] as String);
  _check(program.existsSync(), 'program ${json['program']} is missing');
  if (!Platform.isWindows) {
    _check(program.statSync().mode & 0x49 != 0, 'program is not executable');
  }
  final skills = (json['skills'] as List).cast<String>();
  _check(skills.isNotEmpty, 'plugin.json names no skill');
  for (final skill in skills) {
    final content = file('skills/$skill/SKILL.md');
    _check(content.existsSync(), 'skill $skill is missing');
    _check(
      RegExp(
        '^name:\\s*$skill\\s*\$',
        multiLine: true,
      ).hasMatch(content.readAsStringSync()),
      'SKILL.md of $skill does not name it',
    );
  }
  _ok('plugin.json, program, skill and licence are there');

  // 2. Start as moocp does, with AIS.chat and moocp played here.
  final temp = await Directory.systemTemp.createTemp('ais-smoke-');
  final ais = await _playAisChat();
  final app = await _playApp();
  Process? plugin;
  try {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    plugin = await Process.start(
      program.path,
      ['--port', '$port'],
      environment: {
        'MOOCP_PLUGIN_SCHLUESSEL': _key,
        // Never the real AIS.chat.
        'AIS_TEST_URL': 'http://127.0.0.1:${ais.port}',
        'AIS_TEST_HEADLESS': '1',
        'TMPDIR': temp.path,
        'TMP': temp.path,
        'TEMP': temp.path,
      },
    );
    plugin.stdout.drain<void>();
    plugin.stderr.transform(utf8.decoder).listen(stderr.write);

    final mcp = _Mcp(port);
    await mcp.start(app.port);
    final listed = await mcp.request('tools/list', {});
    final names = [
      for (final tool in listed['tools'] as List) '${(tool as Map)['name']}',
    ]..sort();
    _check(names.join(',') == _tools.join(','), 'unexpected tools: $names');
    _ok('the plugin starts and offers its ${names.length} tools');

    // 3. Sign in and read a page: browser, pipe and cookies of this system.
    final signedIn = await mcp.request('moocp/aktion', {
      'kennung': 'anmelden',
      '_meta': {'moocp/aufruf': 'smoke-call'},
    });
    _check(signedIn['isError'] != true, 'sign-in failed: ${signedIn['text']}');
    final answer = await mcp.request('tools/call', {
      'name': 'ais_lernszenarien',
      'arguments': <String, Object?>{},
      '_meta': {'moocp/aufruf': 'smoke-call'},
    });
    final text = ((answer['content'] as List).single as Map)['text'] as String;
    _check(
      answer['isError'] != true && text.contains('"lernszenarien": []'),
      'reading the list failed: $text',
    );
    _ok('signed in and read the list in a headless browser');

    // 4. moocp ends the plugin; no browser profile stays behind.
    await mcp.request('notifications/moocp/ende', null);
    await plugin.exitCode.timeout(
      const Duration(seconds: 3),
      onTimeout: () => _fail('the plugin did not end within 3 seconds'),
    );
    final profiles = temp
        .listSync()
        .where((e) => e.path.contains('ais-profile-'))
        .toList();
    _check(profiles.isEmpty, 'browser profiles left: $profiles');
    _ok('the plugin ends and leaves no profile');
  } finally {
    plugin?.kill();
    await ais.close(force: true);
    await app.close(force: true);
    try {
      await temp.delete(recursive: true);
    } on FileSystemException {
      // Windows may hold a file of a browser that just ended.
    }
  }
}

/// The few pages of AIS.chat the check needs: signed in at once, and a list of
/// learning scenarios that is empty.
Future<HttpServer> _playAisChat() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final response = request.response;
    final signedIn = request.cookies.any((c) => c.name == 'smoke');
    switch (request.uri.path) {
      case '/login':
        response
          ..statusCode = HttpStatus.found
          ..headers.set(HttpHeaders.locationHeader, '/')
          ..cookies.add(Cookie('smoke', '1')..path = '/');
      case '/api/auth/session':
        response
          ..headers.contentType = ContentType.json
          ..write(signedIn ? '{"user":{"id":"smoke"}}' : 'null');
      case '/learning-scenarios' when signedIn:
        response
          ..headers.contentType = ContentType.html
          ..write(
            '<!doctype html><button data-testid="filter-tab-mine" '
            'aria-pressed="true">Meine</button>'
            '<div data-testid="entity-list" aria-busy="false"></div>',
          );
      default:
        response.headers.contentType = ContentType.html;
        response.write('<!doctype html><p>Smoke</p>');
    }
    await response.close();
  });
  return server;
}

/// The moocp app: no portal preselected, nothing kept, confirms the hint before the sign-in
/// and takes the rest.
Future<HttpServer> _playApp() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    await request.drain<void>();
    request.response
      ..headers.contentType = ContentType.json
      ..write(
        request.uri.path == '/v1/einstellungen/lesen'
            ? '{"werte":{"portal":"keine","angemeldetBleiben":false}}'
            : '{}',
      );
    await request.response.close();
  });
  return server;
}

/// Just enough of an MCP client over Streamable HTTP.
class _Mcp {
  _Mcp(this.port);

  final int port;
  String? _session;
  int _id = 0;

  Future<void> start(int appPort) async {
    await request('initialize', {
      'protocolVersion': '2025-06-18',
      'capabilities': {
        'experimental': {
          'moocp': {'schnittstelle': 3, 'adresse': 'http://127.0.0.1:$appPort'},
        },
      },
      'clientInfo': {'name': 'smoke', 'version': '1.0.0'},
    });
    await request('notifications/initialized', null);
  }

  Future<Map<String, dynamic>> request(
    String method,
    Map<String, Object?>? params,
  ) async {
    final body = {
      'jsonrpc': '2.0',
      'method': method,
      'params': ?params,
      if (!method.startsWith('notifications/')) 'id': ++_id,
    };
    // The first request waits for the plugin to listen.
    final deadline = DateTime.now().add(const Duration(seconds: 60));
    while (true) {
      final client = HttpClient();
      try {
        final post = await client.postUrl(
          Uri.parse('http://127.0.0.1:$port/mcp'),
        );
        post.headers
          ..contentType = ContentType.json
          ..set(HttpHeaders.acceptHeader, 'application/json, text/event-stream')
          ..set(HttpHeaders.authorizationHeader, 'Bearer $_key');
        if (_session != null) post.headers.set('mcp-session-id', _session!);
        post.add(utf8.encode(jsonEncode(body)));
        final response = await post.close().timeout(
          const Duration(seconds: 90),
          onTimeout: () => _fail('no answer to $method'),
        );
        _session = response.headers.value('mcp-session-id') ?? _session;
        final text = await utf8.decoder.bind(response).join();
        _check(
          response.statusCode == 200 || response.statusCode == 202,
          '$method: HTTP ${response.statusCode} $text',
        );
        if (text.isEmpty) return {};
        final json = jsonDecode(text) as Map<String, dynamic>;
        _check(json['error'] == null, '$method: ${json['error']}');
        return (json['result'] as Map).cast<String, dynamic>();
      } on SocketException {
        if (_session != null || DateTime.now().isAfter(deadline)) {
          _fail('the plugin does not listen');
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      } finally {
        client.close(force: true);
      }
    }
  }
}
