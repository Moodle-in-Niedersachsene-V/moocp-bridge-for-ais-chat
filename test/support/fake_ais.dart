// The played AIS.chat on http://localhost and the played sign-in provider on
// http://127.0.0.1, a different host name as VIDIS is. The login page plays
// the teacher ([teacher]), because the plugin never clicks. The pages of the
// learning scenarios are in fake_pages.dart; later tickets add to them.
import 'dart:convert';
import 'dart:io';

part 'fake_material.dart';
part 'fake_pages.dart';
part 'fake_share.dart';

/// What the teacher does in the sign-in window.
enum Teacher { signsIn, waits }

/// What the sign-in provider answers once the teacher signs in.
enum Provider { accepts, fails, missingProfile }

const sessionCookie = '__Secure-ais-chat-app.authjs.session-token';

class FakeAis {
  FakeAis._(this._aisServer, this._providerServer);

  final HttpServer _aisServer;
  final HttpServer _providerServer;

  Teacher teacher = Teacher.signsIn;
  Provider provider = Provider.accepts;

  /// The VIDIS clearance (is_ai_chat_eligible) of the account.
  bool eligible = true;

  /// The session tokens AIS.chat currently accepts.
  final sessions = <String>{};

  /// Every request to AIS.chat as "METHOD path".
  final requests = <String>[];

  /// The learning scenarios of all teachers.
  final scenarios = <Scenario>[];

  /// The overview tab the browser remembered; a fresh profile shows "Meine".
  String rememberedTab = 'mine';

  /// data-testids AIS.chat has renamed: the pages no longer carry them.
  final renamedTestIds = <String>{};

  /// AIS.chat ends the session (backchannel logout) when an editor is opened.
  bool logsOutInEditor = false;

  /// The `vidis_idp_hint` of every sign-in that reached the provider.
  final portalHints = <String?>[];

  /// What was written, in order: `<id> <field>` or `duplicate <id>`.
  final writes = <String>[];

  /// Fields whose saving fails.
  final failingFields = <String>{};

  /// Of the account's token budget, how much is used up.
  int usedBudgetPercent = 0;

  /// AIS.chat does not let this scenario be shared.
  bool sharingLocked = false;

  /// After so many extensions of a share the next one fails.
  int? extensionsBeforeFailure;

  bool webSearchAvailable = true;
  bool speechAvailable = true;
  int _copies = 0;

  /// The cookie names of the last session check.
  List<String> checkedCookies = [];

  int _issued = 0;

  Uri get address => Uri.parse('http://localhost:${_aisServer.port}');
  Uri get _providerAddress =>
      Uri.parse('http://127.0.0.1:${_providerServer.port}');

  /// How often the sign-in page was opened.
  int get loginPageVisits => requests.where((r) => r == 'GET /login').length;

  static Future<FakeAis> start() async {
    final ais = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final provider = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = FakeAis._(ais, provider);
    ais.listen(fake._ais);
    provider.listen(fake._provider);
    return fake;
  }

  Future<void> close() async {
    await _aisServer.close(force: true);
    await _providerServer.close(force: true);
  }

  Future<void> _ais(HttpRequest request) async {
    final path = request.uri.path;
    requests.add('${request.method} $path');
    final response = request.response;
    switch (path) {
      case '/login' when request.uri.queryParameters['vidis_idp_hint'] != null:
        // As AIS.chat's proxy does: on to VIDIS without the login page.
        _redirect(response, '/api/auth/vidis-signin?${request.uri.query}');
      case '/api/auth/vidis-signin':
        _redirect(response, '$_providerAddress/authorize?${request.uri.query}');
      case '/login':
        final target = '$_providerAddress/authorize';
        _html(response, '''
<button data-testid="vidis-login-button"
        onclick="location.href='$target'">Mit VIDIS einloggen</button>
<script>
${switch (teacher) {
          // Only on the start page: after a failure the teacher reads it.
          Teacher.signsIn => request.uri.hasQuery ? '' : "setTimeout(() => document.querySelector('button').click(), 100);",
          Teacher.waits => '',
        }}
</script>''');
      case '/login/error':
        _html(response, 'Anmeldung nicht möglich');
      case '/api/auth/callback/vidis':
        final token = 'geheimes-testtoken-${++_issued}-${'x' * 40}';
        sessions.add(token);
        // Auth.js splits large tokens into numbered chunks.
        final half = token.length ~/ 2;
        for (final (i, part) in [
          token.substring(0, half),
          token.substring(half),
        ].indexed) {
          response.headers.add(
            HttpHeaders.setCookieHeader,
            '$sessionCookie.$i=$part; Path=/; Max-Age=28800; Secure; '
            'HttpOnly; SameSite=Lax',
          );
        }
        _redirect(response, '/');
      case '/api/auth/session':
        checkedCookies = [for (final c in request.cookies) c.name];
        final chunks = {for (final c in request.cookies) c.name: c.value};
        final token =
            '${chunks['$sessionCookie.0']}${chunks['$sessionCookie.1']}';
        response.headers.contentType = ContentType.json;
        response.write(
          jsonEncode(
            sessions.contains(token)
                ? {
                    'user': {
                      'id': 'erika-mustermann',
                      'federalState': {'mandatoryCertificationTeacher': true},
                    },
                    'hasCompletedTraining': eligible,
                  }
                : null,
          ),
        );
      case '/':
        _html(response, 'AIS.chat');
      default:
        if (path.startsWith('/fake/') && _signedIn(request)) {
          return _api(request);
        }
        _page(request);
    }
    await response.close();
  }

  Future<void> _provider(HttpRequest request) async {
    final response = request.response;
    response.headers.add(
      HttpHeaders.setCookieHeader,
      'anbieter-sitzung=nur-fuer-den-anbieter; Path=/',
    );
    portalHints.add(request.uri.queryParameters['vidis_idp_hint']);
    _redirect(response, switch (provider) {
      Provider.accepts => '$address/api/auth/callback/vidis?code=1',
      Provider.fails => '$address/login?error=OAuthCallbackError',
      Provider.missingProfile => '$address/login/error?profile_error=rolle',
    });
    await response.close();
  }

  void _html(HttpResponse response, String body) {
    for (final id in renamedTestIds) {
      body = body.replaceAll('data-testid="$id"', 'data-testid="$id-neu"');
    }
    response.headers.contentType = ContentType.html;
    response.write('<!doctype html><meta charset="utf-8">$body');
  }

  bool _signedIn(HttpRequest request) {
    final chunks = {for (final c in request.cookies) c.name: c.value};
    return sessions.contains(
      '${chunks['$sessionCookie.0']}${chunks['$sessionCookie.1']}',
    );
  }

  static void _redirect(HttpResponse response, String location) {
    response
      ..statusCode = HttpStatus.found
      ..headers.set(HttpHeaders.locationHeader, location);
  }
}
