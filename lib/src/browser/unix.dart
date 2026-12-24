// Linux and macOS: the browser gets its pipe as file descriptors 3 (it reads)
// and 4 (it writes). Dart cannot pass those to a child, so a shell starts the
// browser with the redirections and replaces itself (`exec`). The paths of the
// two FIFOs are in the environment, never in the shell text.
//
// Adapted from moocp (lib/plattform/browser_unix.dart), AGPLv3,
// https://github.com/Moodle-in-Niedersachsene-V/moocp
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../errors.dart';
import 'process.dart';

/// [profile] is private (created with mode 700); the FIFOs live in it.
Future<BrowserProcess> startUnixBrowser(
  String program,
  List<String> arguments,
  Directory profile,
) async {
  final input = p.join(profile.path, 'cdp-in');
  final output = p.join(profile.path, 'cdp-out');
  final fifo = await Process.run('mkfifo', ['-m', '600', '--', input, output]);
  if (fifo.exitCode != 0) {
    throw const AisException('Die Pipe zum Browser ließ sich nicht anlegen.');
  }
  final process = await Process.start(
    '/bin/sh',
    [
      '-c',
      r'exec "$0" "$@" 3<"$AIS_CDP_IN" 4>"$AIS_CDP_OUT"',
      program,
      ...arguments,
    ],
    environment: {
      ...browserEnvironment(),
      'AIS_CDP_IN': input,
      'AIS_CDP_OUT': output,
    },
    includeParentEnvironment: false,
  );
  unawaited(process.stdout.drain<void>());
  unawaited(process.stderr.drain<void>());

  // Opening a FIFO waits for the other side.
  try {
    final open = await Future.wait([
      File(input).open(mode: FileMode.writeOnly),
      File(output).open(),
    ]).timeout(const Duration(seconds: 15));
    return _UnixProcess(process, open[0], open[1]);
  } on TimeoutException {
    process.kill(ProcessSignal.sigkill);
    await _unblock(input, output);
    throw const AisException(
      'Der Browser lässt sich nicht fernsteuern. Möglicherweise verbietet eine '
      'Richtlinie oder der Virenschutz die Fernsteuerung.',
    );
  }
}

/// Opens the other ends so that a pending open returns.
Future<void> _unblock(String input, String output) async {
  for (final (path, mode) in [
    (input, FileMode.read),
    (output, FileMode.writeOnly),
  ]) {
    try {
      final file = await File(path)
          .open(mode: mode)
          .timeout(const Duration(seconds: 2));
      await file.close();
    } on Object {
      // Nothing was waiting any more.
    }
  }
}

class _UnixProcess implements BrowserProcess {
  _UnixProcess(this._process, this._write, this._read) {
    _reading = _readLoop();
  }

  final Process _process;
  final RandomAccessFile _write;
  final RandomAccessFile _read;
  final _input = StreamController<List<int>>();
  late final Future<void> _reading;
  Future<void> _writing = Future.value();
  bool _closed = false;

  @override
  Stream<List<int>> get input => _input.stream;

  @override
  Future<int> get exited => _process.exitCode;

  Future<void> _readLoop() async {
    try {
      while (!_closed) {
        final chunk = await _read.read(64 * 1024);
        if (chunk.isEmpty) break;
        _input.add(chunk);
      }
    } on FileSystemException {
      // Same as end of file.
    }
    unawaited(_input.close());
  }

  @override
  void send(List<int> bytes) {
    if (_closed) return;
    final data = Uint8List.fromList(bytes);
    _writing = _writing.then((_) async {
      if (_closed) return;
      try {
        await _write.writeFrom(data);
      } on FileSystemException {
        // The browser no longer reads.
      }
    });
  }

  @override
  Future<void> kill() async {
    _closed = true;
    _process.kill(ProcessSignal.sigkill);
    // The pending read ends with the process.
    await _reading.timeout(const Duration(seconds: 2), onTimeout: () {});
    for (final file in [_write, _read]) {
      try {
        await file.close();
      } on FileSystemException {
        // Already closed, or a read is still pending.
      }
    }
  }
}
