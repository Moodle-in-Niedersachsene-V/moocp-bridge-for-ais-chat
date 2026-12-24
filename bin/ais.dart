// moocp plugin "ais" (Brücke für AIS.chat). Unofficial, not by FWU.
//
// Call: ais --port <n> [--entwicklung]
// The key comes from MOOCP_PLUGIN_SCHLUESSEL, never from the command line.
// --entwicklung keeps the plugin running when stdin ends (development).
import 'dart:async';
import 'dart:io';

import 'package:ais_bridge/src/account.dart';
import 'package:ais_bridge/src/browser/browser.dart';
import 'package:ais_bridge/src/config.dart';
import 'package:ais_bridge/src/page.dart';
import 'package:ais_bridge/src/server.dart';

Future<void> main(List<String> arguments) async {
  final index = arguments.indexOf('--port');
  final port = index < 0 || index + 1 >= arguments.length
      ? null
      : int.tryParse(arguments[index + 1]);
  final key = Platform.environment['MOOCP_PLUGIN_SCHLUESSEL'] ?? '';
  if (port == null || port <= 0 || port > 65535 || key.isEmpty) {
    stderr.writeln('ais: needs --port <n> and MOOCP_PLUGIN_SCHLUESSEL.');
    exit(2);
  }
  final Config config;
  try {
    config = Config.fromEnvironment(Platform.environment);
  } on FormatException catch (error) {
    stderr.writeln('ais: ${error.message}');
    exit(2);
  }
  Browser.exitTimeout = config.exitTimeout;
  final account = Account(config);
  final pages = Pages(
    base: config.base,
    headless: !config.showPages,
    stepTimeout: config.stepTimeout,
  );

  var ending = false;
  Future<void> end() async {
    if (ending) return;
    ending = true;
    try {
      // Closes running browsers and deletes their profiles.
      await Future.wait([account.shutdown(), pages.close()])
          .timeout(const Duration(seconds: 2));
    } finally {
      exit(0);
    }
  }

  final server = aisServer(
    port: port,
    key: key,
    account: account,
    pages: pages,
    end: end,
  );
  await server.start();

  // [end] exits the program in any case; nothing waits for it.
  ProcessSignal.sigint.watch().listen((_) => unawaited(end()));
  if (!Platform.isWindows) {
    ProcessSignal.sigterm.watch().listen((_) => unawaited(end()));
  }
  if (arguments.contains('--entwicklung')) return;
  // The end of stdin means moocp is gone.
  stdin.listen((_) {}, onDone: () => unawaited(end()));
}
