// Windows: the browser gets its pipe as the C runtime's file descriptors 3 (it
// reads) and 4 (it writes). Process.start cannot do that, so this calls
// CreatePipe and CreateProcessW through dart:ffi and passes the pipe ends in
// `lpReserved2` of STARTUPINFO, as libuv and Puppeteer do. Reading and writing
// block, so each runs in its own isolate.
//
// Taken from moocp (lib/plattform/browser_windows.dart), AGPLv3,
// https://github.com/Moodle-in-Niedersachsene-V/moocp
// Changed: English names and messages, no UAC environment handling of its own,
// the process tree is ended with taskkill.
import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../errors.dart';
import 'process.dart';

final class _SecurityAttributes extends Struct {
  @Uint32()
  external int nLength;
  external Pointer<Void> lpSecurityDescriptor;
  @Int32()
  external int bInheritHandle;
}

final class _StartupInfoEx extends Struct {
  @Uint32()
  external int cb;
  external Pointer<Utf16> lpReserved;
  external Pointer<Utf16> lpDesktop;
  external Pointer<Utf16> lpTitle;
  @Uint32()
  external int dwX;
  @Uint32()
  external int dwY;
  @Uint32()
  external int dwXSize;
  @Uint32()
  external int dwYSize;
  @Uint32()
  external int dwXCountChars;
  @Uint32()
  external int dwYCountChars;
  @Uint32()
  external int dwFillAttribute;
  @Uint32()
  external int dwFlags;
  @Uint16()
  external int wShowWindow;
  @Uint16()
  external int cbReserved2;
  external Pointer<Uint8> lpReserved2;
  external Pointer<Void> hStdInput;
  external Pointer<Void> hStdOutput;
  external Pointer<Void> hStdError;
  external Pointer<Void> lpAttributeList;
}

final class _ProcessInformation extends Struct {
  external Pointer<Void> hProcess;
  external Pointer<Void> hThread;
  @Uint32()
  external int dwProcessId;
  @Uint32()
  external int dwThreadId;
}

const _startfUseStdHandles = 0x100;
const _extendedStartupInfoPresent = 0x80000;
const _createUnicodeEnvironment = 0x400;
const _createNoWindow = 0x08000000;
const _procThreadAttributeHandleList = 0x00020002;
const _handleFlagInherit = 1;
const _genericReadWrite = 0xC0000000;
const _fileShareReadWrite = 3;
const _openExisting = 3;
const _stillActive = 259;

const _fOpen = 0x01, _fPipe = 0x08, _fDev = 0x40;

typedef _CreatePipeN = Int32 Function(
  Pointer<Pointer<Void>>,
  Pointer<Pointer<Void>>,
  Pointer<_SecurityAttributes>,
  Uint32,
);
typedef _CreatePipeD = int Function(
  Pointer<Pointer<Void>>,
  Pointer<Pointer<Void>>,
  Pointer<_SecurityAttributes>,
  int,
);
typedef _SetHandleInformationN = Int32 Function(Pointer<Void>, Uint32, Uint32);
typedef _SetHandleInformationD = int Function(Pointer<Void>, int, int);
typedef _CreateFileWN = Pointer<Void> Function(
  Pointer<Utf16>,
  Uint32,
  Uint32,
  Pointer<_SecurityAttributes>,
  Uint32,
  Uint32,
  Pointer<Void>,
);
typedef _CreateFileWD = Pointer<Void> Function(
  Pointer<Utf16>,
  int,
  int,
  Pointer<_SecurityAttributes>,
  int,
  int,
  Pointer<Void>,
);
typedef _CreateProcessWN = Int32 Function(
  Pointer<Utf16>,
  Pointer<Utf16>,
  Pointer<Void>,
  Pointer<Void>,
  Int32,
  Uint32,
  Pointer<Void>,
  Pointer<Utf16>,
  Pointer<_StartupInfoEx>,
  Pointer<_ProcessInformation>,
);
typedef _CreateProcessWD = int Function(
  Pointer<Utf16>,
  Pointer<Utf16>,
  Pointer<Void>,
  Pointer<Void>,
  int,
  int,
  Pointer<Void>,
  Pointer<Utf16>,
  Pointer<_StartupInfoEx>,
  Pointer<_ProcessInformation>,
);
typedef _InitAttrListN = Int32 Function(
  Pointer<Void>,
  Uint32,
  Uint32,
  Pointer<IntPtr>,
);
typedef _InitAttrListD = int Function(Pointer<Void>, int, int, Pointer<IntPtr>);
typedef _UpdateAttrN = Int32 Function(
  Pointer<Void>,
  Uint32,
  IntPtr,
  Pointer<Void>,
  IntPtr,
  Pointer<Void>,
  Pointer<IntPtr>,
);
typedef _UpdateAttrD = int Function(
  Pointer<Void>,
  int,
  int,
  Pointer<Void>,
  int,
  Pointer<Void>,
  Pointer<IntPtr>,
);
typedef _DeleteAttrListN = Void Function(Pointer<Void>);
typedef _DeleteAttrListD = void Function(Pointer<Void>);
typedef _CloseHandleN = Int32 Function(Pointer<Void>);
typedef _CloseHandleD = int Function(Pointer<Void>);
typedef _GetExitCodeN = Int32 Function(Pointer<Void>, Pointer<Uint32>);
typedef _GetExitCodeD = int Function(Pointer<Void>, Pointer<Uint32>);
typedef _TerminateN = Int32 Function(Pointer<Void>, Uint32);
typedef _TerminateD = int Function(Pointer<Void>, int);
typedef _ReadFileN = Int32 Function(
  Pointer<Void>,
  Pointer<Uint8>,
  Uint32,
  Pointer<Uint32>,
  Pointer<Void>,
);
typedef _ReadFileD = int Function(
  Pointer<Void>,
  Pointer<Uint8>,
  int,
  Pointer<Uint32>,
  Pointer<Void>,
);
typedef _WriteFileN = Int32 Function(
  Pointer<Void>,
  Pointer<Uint8>,
  Uint32,
  Pointer<Uint32>,
  Pointer<Void>,
);
typedef _WriteFileD = int Function(
  Pointer<Void>,
  Pointer<Uint8>,
  int,
  Pointer<Uint32>,
  Pointer<Void>,
);

class _Kernel32 {
  _Kernel32() : _l = DynamicLibrary.open('kernel32.dll');
  final DynamicLibrary _l;
  late final createPipe = _l.lookupFunction<_CreatePipeN, _CreatePipeD>(
    'CreatePipe',
  );
  late final setHandleInformation = _l
      .lookupFunction<_SetHandleInformationN, _SetHandleInformationD>(
        'SetHandleInformation',
      );
  late final createFile = _l.lookupFunction<_CreateFileWN, _CreateFileWD>(
    'CreateFileW',
  );
  late final createProcess = _l
      .lookupFunction<_CreateProcessWN, _CreateProcessWD>('CreateProcessW');
  late final initAttrList = _l.lookupFunction<_InitAttrListN, _InitAttrListD>(
    'InitializeProcThreadAttributeList',
  );
  late final updateAttr = _l.lookupFunction<_UpdateAttrN, _UpdateAttrD>(
    'UpdateProcThreadAttribute',
  );
  late final deleteAttrList = _l
      .lookupFunction<_DeleteAttrListN, _DeleteAttrListD>(
        'DeleteProcThreadAttributeList',
      );
  late final closeHandle = _l.lookupFunction<_CloseHandleN, _CloseHandleD>(
    'CloseHandle',
  );
  late final getExitCode = _l.lookupFunction<_GetExitCodeN, _GetExitCodeD>(
    'GetExitCodeProcess',
  );
  late final terminate = _l.lookupFunction<_TerminateN, _TerminateD>(
    'TerminateProcess',
  );
  late final readFile = _l.lookupFunction<_ReadFileN, _ReadFileD>('ReadFile');
  late final writeFile = _l.lookupFunction<_WriteFileN, _WriteFileD>(
    'WriteFile',
  );
}

String _quote(String a) {
  if (a.isNotEmpty && !RegExp(r'[\s"]').hasMatch(a)) return a;
  final b = StringBuffer('"');
  var slashes = 0;
  for (final z in a.runes) {
    if (z == 0x5C) {
      slashes++;
      continue;
    }
    if (z == 0x22) {
      b
        ..write('\\' * (slashes * 2 + 1))
        ..write('"');
    } else {
      b
        ..write('\\' * slashes)
        ..writeCharCode(z);
    }
    slashes = 0;
  }
  b
    ..write('\\' * (slashes * 2))
    ..write('"');
  return b.toString();
}

List<int> _environmentBlock(Map<String, String> environment) {
  final names = environment.keys.toList()
    ..sort((a, b) => a.toUpperCase().compareTo(b.toUpperCase()));
  final u = <int>[];
  for (final n in names) {
    u
      ..addAll('$n=${environment[n]}'.codeUnits)
      ..add(0);
  }
  u
    ..add(0)
    ..add(0);
  return u;
}

Uint8List _reserved2({
  required int nul,
  required int read,
  required int write,
}) {
  const n = 5;
  final b = ByteData(4 + n + n * 8);
  b.setInt32(0, n, Endian.little);
  final flags = [
    _fOpen | _fDev,
    _fOpen | _fDev,
    _fOpen | _fDev,
    _fOpen | _fPipe,
    _fOpen | _fPipe,
  ];
  final handles = [nul, nul, nul, read, write];
  for (var i = 0; i < n; i++) {
    b.setUint8(4 + i, flags[i]);
    b.setInt64(4 + n + i * 8, handles[i], Endian.little);
  }
  return b.buffer.asUint8List();
}

Future<BrowserProcess> startWindowsBrowser(
  String program,
  List<String> arguments,
) async {
  final k = _Kernel32();
  final handles = <Pointer<Void>>[]; // Handles this call must close
  void close(Pointer<Void> h) {
    if (h.address != 0 && h.address != -1) k.closeHandle(h);
  }

  final sa = calloc<_SecurityAttributes>()
    ..ref.nLength = sizeOf<_SecurityAttributes>()
    ..ref.bInheritHandle = 1;
  final h = calloc<Pointer<Void>>(4);
  final inherited = calloc<Pointer<Void>>(3);
  final reserved = calloc<Uint8>(4 + 5 + 5 * 8);
  final info = calloc<_StartupInfoEx>();
  final pi = calloc<_ProcessInformation>();
  final nulName = 'NUL'.toNativeUtf16();
  Pointer<Void> attributes = nullptr;
  Pointer<Utf16> commandLine = nullptr;
  Pointer<Uint16> environment = nullptr;
  Pointer<Utf16> programPointer = nullptr;
  try {
    if (k.createPipe(h, h + 1, sa, 0) == 0) {
      throw AisException('Die Pipe zum Browser ließ sich nicht anlegen.');
    }
    final childRead = h[0], ourWrite = h[1];
    handles
      ..add(childRead)
      ..add(ourWrite);
    if (k.createPipe(h + 2, h + 3, sa, 0) == 0) {
      throw AisException('Die Pipe vom Browser ließ sich nicht anlegen.');
    }
    final ourRead = h[2], childWrite = h[3];
    handles
      ..add(ourRead)
      ..add(childWrite);
    k.setHandleInformation(ourWrite, _handleFlagInherit, 0);
    k.setHandleInformation(ourRead, _handleFlagInherit, 0);
    final nul = k.createFile(
      nulName,
      _genericReadWrite,
      _fileShareReadWrite,
      sa,
      _openExisting,
      0,
      nullptr,
    );
    if (nul.address == -1) {
      throw AisException('NUL ließ sich nicht öffnen.');
    }
    handles.add(nul);

    final r2 = _reserved2(
      nul: nul.address,
      read: childRead.address,
      write: childWrite.address,
    );
    reserved.asTypedList(r2.length).setAll(0, r2);

    inherited[0] = nul;
    inherited[1] = childRead;
    inherited[2] = childWrite;
    final size = calloc<IntPtr>();
    k.initAttrList(nullptr, 1, 0, size);
    attributes = calloc<Uint8>(size.value).cast();
    if (k.initAttrList(attributes, 1, 0, size) == 0 ||
        k.updateAttr(
              attributes,
              0,
              _procThreadAttributeHandleList,
              inherited.cast(),
              3 * sizeOf<IntPtr>(),
              nullptr,
              nullptr,
            ) ==
            0) {
      calloc.free(size);
      throw AisException(
        'Die Handles des Browsers ließen sich nicht festlegen.',
      );
    }
    calloc.free(size);

    info.ref
      ..cb = sizeOf<_StartupInfoEx>()
      ..dwFlags = _startfUseStdHandles
      ..cbReserved2 = r2.length
      ..lpReserved2 = reserved
      ..hStdInput = nul
      ..hStdOutput = nul
      ..hStdError = nul
      ..lpAttributeList = attributes;

    commandLine = [program, ...arguments].map(_quote).join(' ').toNativeUtf16();
    final block = _environmentBlock(browserEnvironment());
    environment = calloc<Uint16>(block.length);
    environment.asTypedList(block.length).setAll(0, block);
    programPointer = program.toNativeUtf16(allocator: calloc);
    final ok = k.createProcess(
      programPointer,
      commandLine,
      nullptr,
      nullptr,
      1,
      _extendedStartupInfoPresent | _createUnicodeEnvironment | _createNoWindow,
      environment.cast(),
      nullptr,
      info,
      pi,
    );
    if (ok == 0) {
      throw AisException(
        'Der Browser ließ sich nicht starten (CreateProcessW).',
      );
    }
    close(childRead);
    close(childWrite);
    close(nul);
    close(pi.ref.hThread);
    handles.clear();
    final handle = pi.ref.hProcess;
    var readerRuns = false;
    return await _cleanUpOnError(
      () => _WindowsProcess.start(
        k,
        handle,
        pi.ref.dwProcessId,
        ourWrite,
        ourRead,
        readerStarted: () => readerRuns = true,
      ),
      () {
        k.terminate(handle, 1);
        close(handle);
        close(ourWrite);
        if (!readerRuns) close(ourRead);
      },
    );
  } finally {
    for (final x in handles) {
      close(x);
    }
    if (attributes.address != 0) {
      k.deleteAttrList(attributes);
      calloc.free(attributes);
    }
    if (commandLine.address != 0) calloc.free(commandLine);
    if (environment.address != 0) calloc.free(environment);
    if (programPointer.address != 0) calloc.free(programPointer);
    calloc
      ..free(sa)
      ..free(h)
      ..free(inherited)
      ..free(reserved)
      ..free(info)
      ..free(pi)
      ..free(nulName);
  }
}

void _readPipe((SendPort, int) a) {
  final k = _Kernel32();
  final h = Pointer<Void>.fromAddress(a.$2);
  final buffer = calloc<Uint8>(65536);
  final n = calloc<Uint32>();
  try {
    while (k.readFile(h, buffer, 65536, n, nullptr) != 0 && n.value > 0) {
      a.$1.send(
        TransferableTypedData.fromList([
          Uint8List.fromList(buffer.asTypedList(n.value)),
        ]),
      );
    }
  } finally {
    calloc
      ..free(buffer)
      ..free(n);
    k.closeHandle(h);
    a.$1.send(null);
  }
}

void _writePipe((SendPort, int) a) {
  final k = _Kernel32();
  final h = Pointer<Void>.fromAddress(a.$2);
  final inbox = ReceivePort();
  a.$1.send(inbox.sendPort);
  final n = calloc<Uint32>();
  inbox.listen((m) {
    if (m is TransferableTypedData) {
      final b = m.materialize().asUint8List();
      final p = calloc<Uint8>(b.length);
      p.asTypedList(b.length).setAll(0, b);
      var written = 0;
      while (written < b.length &&
          k.writeFile(h, p + written, b.length - written, n, nullptr) != 0 &&
          n.value > 0) {
        written += n.value;
      }
      calloc.free(p);
    } else {
      calloc.free(n);
      k.closeHandle(h);
      inbox.close();
      Isolate.exit();
    }
  });
}

class _WindowsProcess implements BrowserProcess {
  _WindowsProcess._(
    this._k,
    this._handle,
    this.pid,
    this._toWriter,
    this._input,
  );

  static Future<_WindowsProcess> start(
    _Kernel32 k,
    Pointer<Void> handle,
    int pid,
    Pointer<Void> ourWrite,
    Pointer<Void> ourRead, {
    required void Function() readerStarted,
  }) async {
    final reads = ReceivePort(), writes = ReceivePort();
    final input = StreamController<List<int>>();
    await Isolate.spawn(_readPipe, (reads.sendPort, ourRead.address));
    readerStarted();
    await Isolate.spawn(_writePipe, (writes.sendPort, ourWrite.address));
    final writer = Completer<SendPort>();
    writes.listen((m) {
      if (m is SendPort && !writer.isCompleted) writer.complete(m);
    });
    reads.listen((m) {
      if (m is TransferableTypedData) {
        input.add(m.materialize().asUint8List());
      } else {
        reads.close();
        if (!input.isClosed) unawaited(input.close());
      }
    });
    final port = await writer.future.timeout(const Duration(seconds: 10));
    return _WindowsProcess._(k, handle, pid, port, input);
  }

  final _Kernel32 _k;
  final Pointer<Void> _handle;
  final SendPort _toWriter;
  final StreamController<List<int>> _input;
  var _killed = false;

  final int pid;

  @override
  Stream<List<int>> get input => _input.stream;

  @override
  void send(List<int> bytes) {
    if (_killed) return;
    _toWriter.send(
      TransferableTypedData.fromList([
        bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
      ]),
    );
  }

  @override
  late final Future<int> exited = _waitForExit();

  Future<int> _waitForExit() async {
    final code = calloc<Uint32>();
    try {
      while (!_killed) {
        if (_k.getExitCode(_handle, code) == 0) return -1;
        if (code.value != _stillActive) return code.value;
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
      return -1;
    } finally {
      calloc.free(code);
    }
  }

  @override
  Future<void> kill() async {
    if (_killed) return;
    _killed = true;
    await Process.run('taskkill', ['/T', '/F', '/PID', '$pid']);
    _k.terminate(_handle, 1);
    _toWriter.send(null);
    _k.closeHandle(_handle);
  }
}

Future<T> _cleanUpOnError<T>(
  Future<T> Function() build,
  void Function() cleanUp,
) async {
  try {
    return await build();
  } catch (_) {
    cleanUp();
    rethrow;
  }
}
