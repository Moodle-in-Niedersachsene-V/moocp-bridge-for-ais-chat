/// Where AIS.chat is and how the plugin behaves. The target is fixed in the
/// code; only tests may replace it, and only with an address on this machine.
class Config {
  const Config({
    required this.base,
    this.headless = false,
    this.loginTimeout = const Duration(minutes: 4),
    this.showPages = false,
    this.stepTimeout = const Duration(seconds: 20),
    this.exitTimeout = const Duration(seconds: 1),
    this.keepAlive = const Duration(minutes: 15),
  });

  /// The AIS.chat instance. Its host also filters the cookies.
  final Uri base;

  /// Whether the sign-in browser runs without a window (tests).
  final bool headless;

  /// How long the teacher has to sign in.
  final Duration loginTimeout;

  /// Shows the browser that works on the pages, to look for errors
  /// (`AIS_BROWSER_SICHTBAR=1`).
  final bool showPages;

  /// How long an element of a page may take.
  final Duration stepTimeout;

  /// How long a browser may take to end before it is killed.
  final Duration exitTimeout;

  /// How often a session is prolonged while the plugin runs.
  final Duration keepAlive;

  static final _aisChat = Uri.parse('https://app.ais-chat.schule');

  /// Reads the test switches `AIS_TEST_*`. They count only together with a
  /// loopback `AIS_TEST_URL`; any other address throws, so that a test setup
  /// with a typo never falls back to the real AIS.chat.
  static Config fromEnvironment(Map<String, String> environment) {
    final test = environment['AIS_TEST_URL'];
    final showPages = environment['AIS_BROWSER_SICHTBAR'] == '1';
    if (test == null) return Config(base: _aisChat, showPages: showPages);
    final base = Uri.tryParse(test);
    if (base == null ||
        !const {'localhost', '127.0.0.1', '::1'}.contains(base.host)) {
      throw const FormatException('AIS_TEST_URL must point to this machine.');
    }
    final timeout = int.tryParse(
      environment['AIS_TEST_LOGIN_TIMEOUT_MS'] ?? '',
    );
    final step = int.tryParse(environment['AIS_TEST_STEP_TIMEOUT_MS'] ?? '');
    final exit = int.tryParse(environment['AIS_TEST_EXIT_TIMEOUT_MS'] ?? '');
    final keep = int.tryParse(environment['AIS_TEST_KEEPALIVE_MS'] ?? '');
    return Config(
      base: base,
      keepAlive: keep == null
          ? const Duration(minutes: 15)
          : Duration(milliseconds: keep),
      showPages: showPages,
      exitTimeout: exit == null
          ? const Duration(seconds: 1)
          : Duration(milliseconds: exit),
      stepTimeout: step == null
          ? const Duration(seconds: 20)
          : Duration(milliseconds: step),
      headless: environment['AIS_TEST_HEADLESS'] == '1',
      loginTimeout: timeout == null
          ? const Duration(minutes: 4)
          : Duration(milliseconds: timeout),
    );
  }
}
