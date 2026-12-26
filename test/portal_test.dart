import 'package:test/test.dart';

import 'support/harness.dart';

/// The dialog of a sign-in, as opposed to the one of the action "portal".
bool _asksAtSignIn(Map<String, dynamic> dialog) =>
    (dialog['eintraege'] as List).last == 'Keine Vorauswahl, nicht mehr fragen';

void main() {
  /// A teacher who has not decided about the portal yet, and picks the entry
  /// starting with [name] when the sign-in asks.
  Future<Plugin> undecided(String name) async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {'angemeldetBleiben': false};
    plugin.app.picks = null;
    await plugin.action('portal');
    final entries = (plugin.app.choices.single['eintraege'] as List)
        .cast<String>();
    // The sign-in lists the portals first and "do not ask" last.
    final ofSignIn = [
      ...entries.skip(1),
      'Keine Vorauswahl, nicht mehr fragen',
    ];
    plugin.app.picks = ofSignIn.indexWhere((e) => e.startsWith(name));
    plugin.app.choices.clear();
    return plugin;
  }

  test('the first sign-in asks for the portal and goes there', () async {
    final plugin = await undecided('Niedersachsen');

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    final dialog = plugin.app.choices.single;
    expect(dialog['titel'], 'Anmeldeportal wählen');
    expect(dialog['eintraege'], hasLength(17));
    expect((dialog['eintraege'] as List).last, endsWith('nicht mehr fragen'));
    expect(dialog['text'], contains('„Anmeldeportal wählen …“'));
    // The choice is the confirmation.
    expect(plugin.app.hints, isEmpty);
    expect(plugin.app.settings['portal'], 'moin-schule-o');
    expect(plugin.ais.portalHints, ['moin-schule-o']);
  });

  test('a tool of the AI asks for the portal, too', () async {
    final plugin = await undecided('Sachsen-Anhalt');

    await plugin.answer('ais_lernszenarien');

    expect(plugin.app.choices.where(_asksAtSignIn), hasLength(1));
    expect(plugin.ais.portalHints, ['sachsen-anhalt-o']);
  });

  test('"do not ask again" is remembered', () async {
    final plugin = await undecided('Keine Vorauswahl');

    await plugin.action('anmelden');
    await plugin.action('abmelden');
    await plugin.action('anmelden');

    expect(plugin.app.settings['portal'], 'keine');
    expect(plugin.app.choices, hasLength(1));
    // Only the second sign-in confirms with "OK".
    expect(plugin.app.hints, hasLength(1));
    expect(plugin.ais.portalHints, [null, null]);
  });

  test('cancelling the question cancels the sign-in', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {'angemeldetBleiben': false};
    plugin.app.picks = null;

    final result = await plugin.action('anmelden');

    expect(result['isError'], true);
    expect(result['text'], 'Nicht angemeldet: Anmeldung abgebrochen.');
    expect(plugin.app.settings, isNot(contains('portal')));
    expect(plugin.app.hints, isEmpty);
    expect(plugin.ais.requests, isEmpty);

    await plugin.action('anmelden');
    expect(plugin.app.choices, hasLength(2));
  });

  test('a choice that cannot be stored still signs in', () async {
    final plugin = await undecided('Niedersachsen');
    plugin.app.broken.add('/v1/einstellungen/setzen');

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    expect(plugin.ais.portalHints, ['moin-schule-o']);
  });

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
      expect(plugin.app.settings['portal'], 'moin-schule-o');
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
    expect(plugin.app.choices, isEmpty);
    expect(plugin.ais.portalHints, [null]);
    expect(plugin.ais.requests, isNot(contains('GET /api/auth/vidis-signin')));
    expect(plugin.app.hints.single['text'], contains('Anmeldeportal wählen'));
  });

  test('the choice can be taken back', () async {
    final plugin = await Plugin.connected();
    await choose(plugin, 'Niedersachsen');

    await choose(plugin, 'Keine Vorauswahl');
    await plugin.action('anmelden');

    expect(plugin.app.settings['portal'], 'keine');
    expect(plugin.ais.portalHints, [null]);
    expect(plugin.app.choices.where(_asksAtSignIn), isEmpty);
  });

  test('closing the dialog changes nothing', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {
      'portal': 'moin-schule-o',
      'angemeldetBleiben': false,
    };
    plugin.app.picks = null;

    final result = await plugin.action('portal');

    expect(result['isError'], isNot(true));
    expect(plugin.app.settings['portal'], 'moin-schule-o');
    expect(plugin.app.choices.single['text'], contains('Niedersachsen'));
  });

  test('an unknown stored portal is asked for again', () async {
    final plugin = await Plugin.connected();
    plugin.app.settings = {
      'portal': 'x&callbackUrl=https://example.org',
      'angemeldetBleiben': false,
    };
    plugin.app.picks = null;

    final result = await plugin.action('anmelden');

    expect(result['text'], 'Nicht angemeldet: Anmeldung abgebrochen.');
    expect(plugin.app.choices.where(_asksAtSignIn), hasLength(1));
    expect(plugin.ais.requests, isEmpty);
  });

  test('unreadable settings do not block the sign-in', () async {
    final plugin = await Plugin.connected();
    plugin.app.broken.add('/v1/einstellungen/lesen');

    final result = await plugin.action('anmelden');

    expect(result['text'], startsWith('Angemeldet'));
    expect(plugin.ais.portalHints, [null]);
  });
}
