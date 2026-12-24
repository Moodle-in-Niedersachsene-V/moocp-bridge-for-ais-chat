import 'dart:io';

/// A started browser with its pipe.
abstract interface class BrowserProcess {
  /// Bytes from the browser; ends when the browser closes the pipe.
  Stream<List<int>> get input;

  /// Bytes to the browser. Never throws.
  void send(List<int> bytes);

  /// Completes when the started process ends.
  Future<int> get exited;

  /// Kills the process hard and closes the pipe.
  Future<void> kill();
}

/// The browser's environment: ours without the plugin's key, and without
/// `__COMPAT_LAYER`, which makes Edge quit before it serves the pipe.
Map<String, String> browserEnvironment() => {
  for (final MapEntry(:key, :value) in Platform.environment.entries)
    if (!const {
      'MOOCP_PLUGIN_SCHLUESSEL',
      '__COMPAT_LAYER',
    }.contains(key.toUpperCase()))
      key: value,
};
