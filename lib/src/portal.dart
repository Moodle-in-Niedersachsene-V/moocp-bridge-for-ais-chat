// The login portal of the teacher's state. With one stored, the sign-in skips
// AIS.chat's login page and VIDIS's search: AIS.chat passes `vidis_idp_hint`
// from /login on to VIDIS. Only the portal's id is stored, nothing personal.
import 'app.dart';
import 'errors.dart';

/// A login portal behind VIDIS. [id] is VIDIS's name for it, as listed in
/// https://repo.vidis.schule/repository/vidis-cdn/data/idps.json.
class Portal {
  const Portal(this.id, this.name);
  final String id;
  final String name;
}

/// The portals VIDIS forwards AIS.chat to (checked 2026-12-26). Sachsen-Anhalt
/// is not in VIDIS's list; its education server links to AIS.chat with this id.
const portals = [
  Portal('moin-schule-o', 'Niedersachsen (Moin.Schule)'),
  Portal('sachsen-anhalt-o', 'Sachsen-Anhalt (Bildungsserver)'),
  Portal('telli-idp', 'AIS Nutzerverwaltung (Zugang direkt von AIS.chat)'),
  Portal('bw-schule-o', 'Baden-Württemberg (SCHULE@BW)'),
  Portal('bycs-o', 'Bayern (BayernCloud Schule)'),
  Portal('berlin-o', 'Berlin (Berliner Schulportal)'),
  Portal('schulportal-brandenburg-o', 'Brandenburg (Schulportal)'),
  Portal('subiti-bremen-o', 'Bremen (SuBITI)'),
  Portal('bremerhaven-o', 'Bremerhaven (Schulportal)'),
  Portal('schuldock-hamburg-o', 'Hamburg (Schuldock)'),
  Portal('schulportal-hessen-o', 'Hessen (Schulportal)'),
  Portal('fwu-idp-nrw', 'Nordrhein-Westfalen (NRW AIS.chat Login)'),
  Portal('sl-schulesaarland-s', 'Saarland (Online-Schule Saarland)'),
  Portal('schullogin-sachsen-o', 'Sachsen (Schullogin)'),
  Portal('spsh-o', 'Schleswig-Holstein (Schulportal)'),
  Portal('schulportal-thueringen-o', 'Thüringen (Schulportal)'),
];

const _setting = 'portal';
const _none = 'Keine Vorauswahl (Anmeldeseite von AIS.chat)';

/// The stored portal, or null. Never fails: without it the sign-in still works.
Future<Portal?> storedPortal(App app) async {
  try {
    final id = (await app.settings())[_setting];
    return portals.where((p) => p.id == id).firstOrNull;
  } on AisException {
    return null;
  }
}

/// Lets the teacher choose the portal in a dialog of moocp. Returns what to
/// tell them.
Future<String> choosePortal(
  App app, {
  required String? call,
  Future<void>? cancelled,
}) async {
  final current = await storedPortal(app);
  final chosen = await app.choose(
    call: call,
    title: 'Anmeldeportal wählen',
    text:
        'Womit melden Sie sich bei AIS.chat an? Das Anmeldefenster öffnet '
        'dann gleich Ihr Portal. Zurzeit: ${current?.name ?? _none}.',
    entries: [_none, for (final portal in portals) portal.name],
    cancelled: cancelled,
  );
  if (chosen == null || chosen < 0 || chosen > portals.length) {
    return 'Nichts geändert.';
  }
  final portal = chosen == 0 ? null : portals[chosen - 1];
  await app.saveSettings({_setting: ?portal?.id});
  return portal == null
      ? 'Die Anmeldung beginnt wieder auf der Anmeldeseite von AIS.chat.'
      : 'Die Anmeldung öffnet jetzt gleich ${portal.name}.';
}
