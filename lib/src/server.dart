// The MCP server on 127.0.0.1 as moocp expects it: Streamable HTTP under /mcp,
// every request with the key, compared in constant time.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mcp_dart/mcp_dart.dart';

import 'account.dart';
import 'app.dart';
import 'errors.dart';
import 'page.dart';
import 'portal.dart';
import 'tools.dart';
import 'version.dart';

StreamableMcpServer aisServer({
  required int port,
  required String key,
  required Account account,
  required Pages pages,
  required Future<void> Function() end,
}) => StreamableMcpServer(
  serverFactory: (_) => _mcpServer(key, account, pages, end),
  host: '127.0.0.1',
  port: port,
  path: '/mcp',
  enableJsonResponse: true,
  allowedHosts: const {'127.0.0.1', 'localhost'},
  authenticator: (request) => _sameInConstantTime(
    request.headers.value(HttpHeaders.authorizationHeader),
    'Bearer $key',
  ),
);

bool _sameInConstantTime(String? header, String expected) {
  if (header == null) return false;
  final a = utf8.encode(header);
  final b = utf8.encode(expected);
  var difference = a.length ^ b.length;
  for (var i = 0; i < b.length; i++) {
    difference |= (i < a.length ? a[i] : 0) ^ b[i];
  }
  return difference == 0;
}

McpServer _mcpServer(
  String key,
  Account account,
  Pages pages,
  Future<void> Function() end,
) {
  final server = McpServer(
    const Implementation(name: 'ais', version: pluginVersion),
  );
  final app = App(address: () => _appAddress(server), key: key);
  // Reporting the state never fails; nothing waits for it.
  server.server.oninitialized = () => unawaited(account.start(app));
  // `tools: true` in plugin.json.
  registerTools(server, app, account, pages);

  server.server.setRequestHandler<JsonRpcRequest>(
    'moocp/aktion',
    (request, extra) async {
      final call = extra.meta?['moocp/aufruf'];
      try {
        switch (request.params?['kennung']) {
          case 'anmelden':
            final session = await account.session(
              app,
              call: call is String ? call : null,
              cancelled: extra.signal.onAbort.first,
            );
            return _ActionResult(
              'Angemeldet bei AIS.chat bis ${clockTime(session.until)} Uhr.',
            );
          case 'portal':
            return _ActionResult(
              await choosePortal(
                app,
                call: call is String ? call : null,
                cancelled: extra.signal.onAbort.first,
              ),
            );
          case 'aufrechterhalten':
            return _ActionResult(
              await account.chooseKeep(
                app,
                call: call is String ? call : null,
                cancelled: extra.signal.onAbort.first,
              ),
            );
          case 'abmelden':
            return _ActionResult(await account.signOut(app));
          default:
            return const _ActionResult('Unbekannte Aktion.', isError: true);
        }
      } on AisException catch (error) {
        return _ActionResult(error.message, isError: true);
      } on Object catch (error) {
        // Only the type: a message could carry data of the page.
        stderr.writeln('ais: action failed: ${error.runtimeType}');
        return const _ActionResult(
          'Unerwarteter Fehler im Plugin.',
          isError: true,
        );
      }
    },
    (id, params, meta) => JsonRpcRequest(
      id: id,
      method: 'moocp/aktion',
      params: params,
      meta: meta,
    ),
  );
  server.server.setNotificationHandler<JsonRpcNotification>(
    'notifications/moocp/ende',
    (_) => end(),
    (params, meta) => JsonRpcNotification(
      method: 'notifications/moocp/ende',
      params: params,
      meta: meta,
    ),
  );
  return server;
}

/// The app's address from `initialize`. Only this machine gets the key.
Uri? _appAddress(McpServer server) {
  final moocp = server.server.getClientCapabilities()?.experimental?['moocp'];
  final address = moocp is Map ? moocp['adresse'] : null;
  final uri = address is String ? Uri.tryParse(address) : null;
  if (uri == null ||
      !const {'127.0.0.1', 'localhost', '::1'}.contains(uri.host)) {
    return null;
  }
  return uri;
}

class _ActionResult implements BaseResultData {
  const _ActionResult(this.text, {this.isError = false});
  final String text;
  final bool isError;

  @override
  Map<String, dynamic>? get meta => null;

  @override
  Map<String, dynamic> toJson() => {'text': text, if (isError) 'isError': true};
}
