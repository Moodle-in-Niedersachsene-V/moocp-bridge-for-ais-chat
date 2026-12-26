import 'package:test/test.dart';

import 'support/harness.dart';

void main() {
  /// The teacher picks the entry starting with [name] in the portal dialog.
  Future<Map<String, dynamic>> choose(Plugin plugin, String name) async {
    plugin.app.picks = null;
    await plugin.action('portal');
    final entries = (plugin.app.choices.last['eintraege'] as List)
        .cast<String>();
    plugin.app.picks = entries.indexWhere((e) => e.startsWith(name));
    return plugin.action('portal');
  }

  test(
    'a chosen portal is stored and the sign-in goes straight to it',
    () async {
      final plugin = await Plugin.connected();

      final chosen = await choose(plugin, 'Niedersachsen');
      final result = await plugin.action('anmelden');

      expect(chosen['text'], contains('Niedersachsen (Moin.Schule)'));
      expect(plugin.app.settings, {'portal': 'moin-schule-o'});
      expect(result['text'], startsWith('Angemeldet'));
      // No login page of AIS.chat in between.
      expect(plugin.ais.portalHints, ['moin-schule-o']);
      expect(plugin.app.hints.single['text'], contains('Moin.Schule'));
      await plugin.expectNoBrowserLeft();
    },
  );

  test('Sachsen-Anhalt has its own portal', () async {
    final plugin = await Plugin.connected();

    await choose(plugin, 'Sachsen-Anhalt');
    await plugin.action('anmelden');

    expect(plugin.ais.portalHints, ['sachsen-anhalt-o']);
  });

  test('without a choice the sign-in is as before', () async {
    final plugin = await Plugin.connected();

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    expect(plugin.ais.portalHints, [null]);
    expect(plugin.ais.requests, isNot(contains('GET /api/auth/vidis-signin')));
    expect(plugin.app.hints.single['text'], contains('Anmeldeportal wählen'));
  });

  test('the choice can be taken back', () async {
    final plugin = await Plugin.connected();
    await choose(plugin, 'Niedersachsen');

    await choose(plugin, 'Keine Vorauswahl');
    await plugin.action('anmelden');

    expect(plugin.app.settings, isEmpty);
    expect(plugin.ais.portalHints, [null]);
  });

  test('closing the dialog changes nothing', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {'portal': 'moin-schule-o'};
    plugin.app.picks = null;

    final result = await plugin.action('portal');

    expect(result['isError'], isNot(true));
    expect(plugin.app.settings, {'portal': 'moin-schule-o'});
    expect(plugin.app.choices.single['text'], contains('Niedersachsen'));
  });

  test('an unknown stored portal is ignored', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {'portal': 'x&callbackUrl=https://example.org'};

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    expect(plugin.ais.portalHints, [null]);
  });

  test('unreadable settings do not block the sign-in', () async {
    final plugin = await Plugin.connected();
    plugin.app.broken.add('/v1/einstellungen/lesen');

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    expect(plugin.ais.portalHints, [null]);
  });
}
