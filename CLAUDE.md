# CLAUDE.md – Brücke für AIS.chat (moocp-Plugin `ais`)

Inoffizielles Plugin für die Desktop-App moocp. Auftrag: Issue #1 (Nachtrag am Anfang gilt vor dem übrigen Text).

## Maßgeblich aus moocp: vor der Arbeit lesen, nie hierher kopieren

Repository `Moodle-in-Niedersachsene-V/moocp`, Stand `main` (Nachbar-Checkout `../moocp`: `git fetch`, dann `git show origin/main:<Datei>`). Verlinkt statt abgeschrieben, damit Begriffe und Regeln aktuell bleiben.

| Wofür | Datei in moocp |
|---|---|
| Fachsprache (Wörter verwenden, „Vermeiden“ beachten) | [GLOSSARY.md](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/GLOSSARY.md) |
| Plugin-Schnittstelle, `plugin.json` | [docs/plugins/schnittstelle-v2.md](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/docs/plugins/schnittstelle-v2.md), [plugin.schema.json](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/docs/plugins/plugin.schema.json) |
| Adresse der App (Anfragen, Antworten, Fehler) | [README, Teil 4, „Plugins“](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/README.md) |
| Vorlage | [example/example-plugin](https://github.com/Moodle-in-Niedersachsene-V/moocp/tree/main/example/example-plugin) |
| Regeln A1 (Datenschutz), A2 (Zugangsdaten), A3 (Schreiben), A8 (Inhalte), A11 | [CLAUDE.md](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/CLAUDE.md) |
| Testen | [docs/agents/testing.md](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/docs/agents/testing.md), [CLAUDE.md](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/CLAUDE.md) A10 |
| Code in Dart | [docs/agents/code.md](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/docs/agents/code.md) |
| Coding Standards | `Moodle-in-Niedersachsene-V/security-checks`, `coding-standards/CODING_STANDARDS.md` |
| Aufnahme in den Marketplace | [moocp-plugins](https://github.com/Moodle-in-Niedersachsene-V/moocp-plugins) |

## Regeln dieses Plugins

- Die KI sieht nie Zugangsdaten oder Cookies. Cookie und Invite-Code nie in Protokoll, Log oder Testdaten.
- Cookies liegen im Arbeitsspeicher. Gespeichert wird nur auf Wunsch der Lehrkraft („Anmeldung aufrechterhalten“, Vorgabe aus) und wie bei der SSO-Anmeldung von moocp ([ADR 0041](https://github.com/Moodle-in-Niedersachsene-V/moocp/blob/main/docs/adr/0041-sso-anmeldung-ueber-die-moodle-seite.md)): nur die Sitzungs-Cookies von AIS.chat, nur im Geheimnisspeicher von moocp, nie in Datei oder Einstellungen; gelöscht bei Abmelden, Ausschalten und ungültiger Sitzung. Nie Benutzername oder Passwort.
- Gesprochen wird nur mit AIS.chat (fester Host) und moocp.
- Jedes Schreiben in AIS.chat läuft über die Freigabe von moocp und wird nie automatisch wiederholt. Grundsatz „Fenster nur bei unwiederbringlichem Verlust“ (#19): Auf jeder Stufe fragen nur Teilen beenden, Dateien entfernen und ein vorhandenes Bild ersetzen, alles andere ab „mittel“. Wo kein Fenster kommt, verlangen Werkzeugbeschreibung und Skill die ausdrückliche Zustimmung im Chat. Neue Fenster nur nach diesem Grundsatz.
- Selektoren nur `data-testid`. Die Ausnahmen (Stellen, an denen AIS.chat keine Testid hat) stehen mit den Testids in `lib/src/testids.dart`, und `tool/early_warning.dart` prüft sie.
- Kein Logo, keine Farben von AIS.chat; „inoffiziell, nicht von der FWU“.
- Texte für Menschen auf Deutsch mit echten Umlauten, Code und Commits auf Englisch. Beispiele mit erfundenen Daten.

## Prüfen

`dart format .`, `dart analyze` ohne Befund, `dart test -j 2` grün. Tests prüfen nur von außen Sichtbares, am fertigen Plugin-Programm gegen gespielte App und gespieltes AIS.chat.
