// The DevTools protocol over the browser's pipe (--remote-debugging-pipe):
// every message is one JSON text terminated by a NUL byte. Never over a port,
// which every account on the machine could reach.
//
// Adapted from moocp (lib/moodle/cdp_pipe.dart), AGPLv3,
// https://github.com/Moodle-in-Niedersachsene-V/moocp
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../errors.dart';

/// A message larger than this is an error, not a page.
const _maxMessage = 64 * 1024 * 1024;

class CdpPipe {
  /// [input]: bytes from the browser (fd 4); [_output]: bytes to it (fd 3).
  CdpPipe(Stream<List<int>> input, this._output) {
    _subscription = input.listen(
      _bytes,
      onError: (Object _) => _end(),
      onDone: _end,
      cancelOnError: true,
    );
  }

  final void Function(List<int>) _output;
  late final StreamSubscription<List<int>> _subscription;
  final _buffer = BytesBuilder(copy: false);
  final _open = <int, Completer<Map<String, dynamic>>>{};
  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final _ended = Completer<void>();
  int _id = 0;

  /// Completes when the browser closes the pipe.
  Future<void> get ended => _ended.future;

  /// The events of the browser and all attached pages (`sessionId`).
  Stream<Map<String, dynamic>> get events => _events.stream;

  /// Sends a command to the browser, or with [session] to an attached page.
  Future<Map<String, dynamic>> send(
    String method, [
    Map<String, Object?> params = const {},
    String? session,
  ]) {
    if (_ended.isCompleted) return Future.error(_lost);
    final id = ++_id;
    final answer = Completer<Map<String, dynamic>>();
    _open[id] = answer;
    _output([
      ...utf8.encode(
        jsonEncode({
          'id': id,
          'method': method,
          'params': params,
          'sessionId': ?session,
        }),
      ),
      0,
    ]);
    return answer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        _open.remove(id);
        throw AisException('Der Browser antwortet nicht ($method).');
      },
    );
  }

  static const _lost = AisException('Die Verbindung zum Browser ist beendet.');

  void _bytes(List<int> input) {
    final chunk = input is Uint8List ? input : Uint8List.fromList(input);
    var start = 0;
    for (var i = 0; i < chunk.length; i++) {
      if (chunk[i] != 0) continue;
      _buffer.add(Uint8List.sublistView(chunk, start, i));
      start = i + 1;
      _message(_buffer.takeBytes());
    }
    _buffer.add(Uint8List.sublistView(chunk, start));
    if (_buffer.length > _maxMessage) {
      _buffer.clear();
      _end();
    }
  }

  void _message(Uint8List bytes) {
    final Object? message;
    try {
      message = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return;
    }
    if (message is! Map<String, dynamic>) return;
    final id = message['id'];
    if (id is int) {
      final answer = _open.remove(id);
      if (answer == null) return;
      final error = message['error'];
      if (error is Map) {
        answer.completeError(AisException('Browser: ${error['message']}'));
      } else {
        answer.complete(
          (message['result'] as Map?)?.cast<String, dynamic>() ?? const {},
        );
      }
    } else if (!_events.isClosed) {
      _events.add(message);
    }
  }

  void _end() {
    if (_ended.isCompleted) return;
    _ended.complete();
    for (final answer in _open.values) {
      answer.completeError(_lost);
    }
    _open.clear();
    unawaited(_events.close());
  }

  Future<void> close() async {
    _end();
    await _subscription.cancel();
  }
}
