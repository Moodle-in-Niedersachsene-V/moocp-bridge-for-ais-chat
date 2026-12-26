// The played moocp app: the address for plugins (/v1/…). It records every
// request and answers dialogs as the test says. Later tickets add the other
// functions (freigabe, protokoll, arbeitsordner) as further cases in [_handle].
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The call token the harness puts into `_meta`, as moocp does.
const testCallToken = 'aufruf-testtoken';

class FakeApp {
  FakeApp._(this._server, this._key);

  final HttpServer _server;
  final String _key;

  /// Every request as "METHOD path".
  final requests = <String>[];

  /// The hint dialogs the plugin asked for.
  final hints = <Map<String, dynamic>>[];

  /// Whether the teacher confirms a hint dialog with "OK".
  bool confirmsHints = true;

  /// The choice dialogs the plugin asked for.
  final choices = <Map<String, dynamic>>[];

  /// Which entry (from 0) the teacher picks; null closes the dialog.
  int? picks = 0;

  /// The plugin's stored settings. By default the teacher has already said
  /// that no portal is preselected, so no sign-in asks for one.
  Map<String, dynamic> settings = {
    'portal': 'keine',
    'angemeldetBleiben': false,
  };

  /// moocp's secret store: name to value.
  final secrets = <String, String>{};

  /// The keyring cannot be used: every write, read and deletion fails.
  bool keyringLocked = false;

  /// The approvals the plugin asked for.
  final approvals = <Map<String, dynamic>>[];

  /// The teacher's answer to them.
  String approval = 'freigegeben';

  /// Runs while the teacher looks at an approval.
  void Function()? whileApproving;

  /// The lines written to the protocol.
  final log = <String>[];

  /// The plugin's folder in moocp's work folder; set by [start].
  late final Directory workFolder;

  /// The states reported to /v1/zustand, oldest first.
  final states = <Map<String, dynamic>>[];

  Uri get address => Uri.parse('http://127.0.0.1:${_server.port}');

  static Future<FakeApp> start(String key) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final app = FakeApp._(server, key)
      ..workFolder = await Directory.systemTemp.createTemp('ais-work-');
    server.listen(app._handle);
    return app;
  }

  Future<void> close() async {
    await _server.close(force: true);
    if (workFolder.existsSync()) await workFolder.delete(recursive: true);
  }

  /// Paths the app answers with broken JSON.
  final broken = <String>{};

  Future<void> _handle(HttpRequest request) async {
    final body = await utf8.decoder.bind(request).join();
    final path = request.uri.path;
    requests.add('${request.method} $path');
    Future<void> answer(Object? json, [int status = HttpStatus.ok]) async {
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(json));
      await request.response.close();
    }

    if (request.headers.value(HttpHeaders.authorizationHeader) !=
        'Bearer $_key') {
      return answer({'fehler': 'key'}, HttpStatus.unauthorized);
    }
    if (broken.contains(path)) {
      request.response.write('<html>');
      return request.response.close();
    }
    final data = (jsonDecode(body) as Map).cast<String, dynamic>();
    switch (path) {
      case '/v1/zustand':
        states.add(data);
        return answer({});
      case '/v1/dialog/hinweis':
        if (request.headers.value('Moocp-Aufruf') != testCallToken) {
          return answer({'fehler': 'token'}, HttpStatus.forbidden);
        }
        hints.add(data);
        return answer(confirmsHints ? {} : {'abgebrochen': true});
      case '/v1/dialog/auswahl':
        if (request.headers.value('Moocp-Aufruf') != testCallToken) {
          return answer({'fehler': 'token'}, HttpStatus.forbidden);
        }
        choices.add(data);
        return answer(
          picks == null
              ? {'abgebrochen': true}
              : {
                  'abgebrochen': false,
                  'gewaehlt': [picks],
                },
        );
      case '/v1/einstellungen/lesen':
        return answer({'werte': settings});
      case '/v1/einstellungen/setzen':
        settings = (data['werte'] as Map).cast<String, dynamic>();
        return answer({});
      case '/v1/geheimnis/setzen' ||
          '/v1/geheimnis/lesen' ||
          '/v1/geheimnis/loeschen':
        if (keyringLocked) {
          return answer({'fehler': 'keyring'}, HttpStatus.serviceUnavailable);
        }
        final name = data['name'] as String;
        if (path.endsWith('setzen')) {
          secrets[name] = data['wert'] as String;
          return answer({});
        }
        final value = path.endsWith('lesen')
            ? secrets[name]
            : secrets.remove(name);
        if (value == null) {
          return answer({'fehler': 'none'}, HttpStatus.notFound);
        }
        return answer(path.endsWith('lesen') ? {'wert': value} : {});
      case '/v1/freigabe':
        if (request.headers.value('Moocp-Aufruf') != testCallToken) {
          return answer({'fehler': 'token'}, HttpStatus.forbidden);
        }
        approvals.add(data);
        whileApproving?.call();
        return answer({'ausgang': approval, 'ohneFrage': false});
      case '/v1/protokoll':
        log.add('${data['text']}');
        return answer({});
      case '/v1/arbeitsordner':
        return answer({'pfad': workFolder.path});
      default:
        return answer({'fehler': 'unknown'}, HttpStatus.notFound);
    }
  }
}
