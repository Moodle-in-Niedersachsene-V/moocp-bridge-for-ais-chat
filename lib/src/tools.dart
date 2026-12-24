// The tools the AI sees. Every one of them gets its session from [Account] and
// runs on a page of its own ([Pages]).
import 'dart:convert';
import 'dart:io';

import 'package:mcp_dart/mcp_dart.dart';

import 'account.dart';
import 'app.dart';
import 'errors.dart';
import 'learning_scenarios.dart';
import 'page.dart';
import 'problem.dart';

/// Seconds moocp waits for a tool: the sign-in alone may take four minutes.
const _timeLimit = 420;

void registerTools(McpServer server, App app, Account account, Pages pages) {
  void tool(
    String name, {
    required String title,
    required String description,
    Map<String, JsonSchema> properties = const {},
    List<String> required = const [],
    required Future<Object?> Function(
      Map<String, dynamic> arguments,
      _Call call,
    )
    run,
  }) {
    server.registerTool(
      name,
      description: description,
      inputSchema: JsonSchema.object(
        properties: properties,
        required: required,
      ),
      annotations: ToolAnnotations(
        title: title,
        readOnlyHint: true,
        destructiveHint: false,
        openWorldHint: true,
      ),
      meta: const {'moocp/zeitgrenze': _timeLimit},
      callback: (arguments, extra) async {
        final token = extra.meta?['moocp/aufruf'];
        final call = _Call(
          app,
          account,
          pages,
          token is String ? token : null,
          extra.signal.onAbort.first,
        );
        try {
          final answer = await run(arguments, call);
          return _result(const JsonEncoder.withIndent('  ').convert(answer));
        } on PageChanged catch (change) {
          await app.state('problem', problemState(change));
          return _result(problemAnswer(change), isError: true);
        } on SessionExpired catch (error) {
          await account.signOut(app);
          return _result(error.message, isError: true);
        } on AisException catch (error) {
          return _result(error.message, isError: true);
        } on Object catch (error) {
          // Only the type: a message could carry data of the page.
          stderr.writeln('ais: $name failed: ${error.runtimeType}');
          return _result('Unerwarteter Fehler im Plugin.', isError: true);
        }
      },
    );
  }

  tool(
    'ais_lernszenarien',
    title: 'Lernszenarien auflisten',
    description:
        'Listet die eigenen Lernszenarien der Lehrkraft in AIS.chat mit Name, '
        'Kennung und Teilen-Status, das zuletzt geänderte zuerst.',
    run: (arguments, call) => call.onPage(
      (page) async => {
        'lernszenarien': [
          for (final s in await listScenarios(page))
            {'name': s.name, 'kennung': s.id, 'teilen': shareStatus(s.share)},
        ],
      },
    ),
  );

  tool(
    'ais_lernszenario_lesen',
    title: 'Lernszenario lesen',
    description:
        'Liest ein eigenes Lernszenario vollständig: alle Felder, Material, '
        'Teilen-Status, Schüler-Link und Link zum Editor.',
    properties: {
      'szenario': JsonSchema.string(
        description:
            'Kennung, Name (auch ein Teil davon) oder „letztes“ für das '
            'zuletzt geänderte Lernszenario.',
      ),
    },
    required: const ['szenario'],
    run: (arguments, call) => call.onPage((page) async {
      final scenario = await call.choose(
        await listScenarios(page),
        '${arguments['szenario'] ?? ''}'.trim(),
      );
      return readScenario(page, scenario.id);
    }),
  );
}

CallToolResult _result(String text, {bool isError = false}) => CallToolResult(
  content: [TextContent(text: text)],
  isError: isError,
);

/// One tool call of moocp.
class _Call {
  _Call(this.app, this.account, this.pages, this.token, this.cancelled);

  final App app;
  final Account account;
  final Pages pages;
  final String? token;
  final Future<void> cancelled;

  Future<T> onPage<T>(Future<T> Function(AisPage page) use) async => pages.run(
    await account.session(app, call: token, cancelled: cancelled),
    use,
    cancelled: cancelled,
  );

  /// The scenario [wanted] names: an id, "letztes" or a name. With several
  /// matches the teacher chooses.
  Future<ScenarioSummary> choose(
    List<ScenarioSummary> own,
    String wanted,
  ) async {
    final lower = wanted.toLowerCase();
    if (lower.isEmpty) throw const AisException('Welches Lernszenario?');
    if (own.isEmpty) {
      throw const AisException('Sie haben noch kein eigenes Lernszenario.');
    }
    // The list is sorted by the last change.
    if (lower == 'letztes') return own.first;
    var matches = own.where((s) => s.id.toLowerCase() == lower).toList();
    if (matches.isEmpty) {
      matches = own.where((s) => s.name.toLowerCase() == lower).toList();
    }
    if (matches.isEmpty) {
      matches = own.where((s) => s.name.toLowerCase().contains(lower)).toList();
    }
    if (matches.isEmpty) {
      throw AisException(
        'Kein eigenes Lernszenario passt zu „$wanted“. ais_lernszenarien '
        'nennt alle.',
      );
    }
    if (matches.length == 1) return matches.single;
    // moocp takes at most 500 entries of 200 characters.
    if (matches.length > 500) matches = matches.sublist(0, 500);
    final picked = await app.choose(
      call: token,
      title: 'Welches Lernszenario?',
      text: 'Mehrere Lernszenarien passen zu „$wanted“.',
      entries: [
        for (final s in matches)
          '${s.name} (${shareStatus(s.share)}, Kennung ${s.id})',
      ],
      cancelled: cancelled,
    );
    if (picked == null || picked < 0 || picked >= matches.length) {
      throw const AisException('Kein Lernszenario ausgewählt.');
    }
    return matches[picked];
  }
}
