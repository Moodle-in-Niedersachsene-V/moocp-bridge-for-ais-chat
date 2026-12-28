# Brücke für AIS.chat (moocp-Plugin `ais`)

**Inoffizielles Plugin, nicht von der FWU, nicht mit ihr verbunden. AIS.chat ist eine Marke der FWU.**

Mit diesem Plugin arbeitet die KI in [moocp](https://github.com/Moodle-in-Niedersachsene-V/moocp) mit Ihren Lernszenarien in AIS.chat (`app.ais-chat.schule`): auflisten, lesen, duplizieren, ändern, mit Material versehen und für Lernende teilen. Jedes Schreiben läuft über die Freigabe von moocp; ein Fenster kommt je nach Ihrer Freigabestufe, unter [Werkzeuge](#werkzeuge) steht wann. Den Schüler-Link baut die KI mit den Werkzeugen von moocp in Ihren Kurs ein, als URL-Aktivität oder als [Chat auf einer Aktivitätsseite](#chat-auf-einer-aktivitätsseite).

AIS.chat hat dafür keine Schnittstelle; das Plugin bedient die Seiten in einem Browser. Ändert AIS.chat diese Seiten, sagt das Plugin „AIS.chat hat sich geändert, Plugin-Update nötig“ und gibt einen fertigen Text für ein Issue aus.

## Voraussetzungen

- moocp mit der Plugin-Schnittstelle Version 3
- Microsoft Edge, Google Chrome oder Chromium (unter Linux nicht als Snap oder Flatpak)
- Linux x64, Windows x64 oder macOS arm64
- ein Zugang zu AIS.chat über VIDIS

## Installieren

1. Aus dem [Release](https://github.com/Moodle-in-Niedersachsene-V/moocp-bridge-for-ais-chat/releases) das Archiv für Ihr System und die Prüfsummendatei daneben in denselben Ordner laden:
   - Linux: `ais_linux_x64_<Version>.moocp`
   - Windows: `ais_windows_x64_<Version>.moocp`
   - macOS: `ais_macos_arm64_<Version>.moocp`
   - jeweils dazu `<Dateiname>.sha256`
2. In moocp: Einstellungen (Zahnrad) → „Plugins“ → Menü ⋮ → „Plugin aus Datei installieren …“ und die `.moocp`-Datei wählen.
3. moocp fragt vor dem ersten Start nach Ihrer Zustimmung. Danach bietet es an, den Skill `ais` in Ihren KI-Werkzeugen einzurichten.

Einen eigenen Installer gibt es nicht.

## Anmelden

Sie melden sich selbst an, in einem sichtbaren Browserfenster. Es öffnet sich ohne Rückfrage (nur beim ersten Mal wählen Sie vorher Ihr [Anmeldeportal](#direkt-beim-landesportal-anmelden) und entscheiden über [Anmeldung aufrechterhalten](#anmeldung-aufrechterhalten)) und schließt nach der Anmeldung von selbst. Zum Abbrechen schließen Sie es; nach 4 Minuten gibt das Plugin auf.

Ausgelöst wird die Anmeldung

- von jedem Werkzeug, das keine Sitzung vorfindet,
- von der KI mit `ais_anmelden` (etwa am Anfang der Arbeit),
- von Ihnen auf der Seite „Plugins“ mit „Bei AIS.chat anmelden“; dort melden Sie sich auch ab und sehen, bis wann Sie angemeldet sind.

Solange moocp läuft, verlängert das Plugin die Sitzung selbst, wie ein offener Tab von AIS.chat (alle 15 Minuten und bei jedem Werkzeug). Sie endet mit „Von AIS.chat abmelden“, wenn AIS.chat sie beendet, wenn der Rechner etwa 8 Stunden schläft, und ohne „Anmeldung aufrechterhalten“ mit moocp.

### Anmeldung aufrechterhalten

Beim ersten Anmelden fragt das Plugin, ob die Anmeldung auch einen Neustart von moocp überstehen soll; Vorgabe ist „Nur solange moocp läuft“. Ändern: „Plugins“ → „Anmeldung aufrechterhalten …“. Es arbeitet wie der gleichnamige Haken der SSO-Anmeldung von moocp:

- Gespeichert werden nur die Sitzungs-Cookies von AIS.chat samt Adresse und Ablauf, im Geheimnisspeicher von moocp (Windows: DPAPI, macOS: Schlüsselbund, Linux: Secret Service), nie Benutzername, Passwort oder etwas vom Anmeldeanbieter.
- Nach einem Neustart prüft das Plugin die Sitzung mit einer Anfrage. Gilt sie nicht mehr, wird sie gelöscht; ist AIS.chat nicht erreichbar, bleibt sie liegen.
- Gelöscht wird sie auch mit „Von AIS.chat abmelden“ und beim Ausschalten. Ist der Schlüsselbund nicht nutzbar, wird nichts gespeichert, und der Status sagt es.
- Sie gilt nur etwa 8 Stunden ab der letzten Verlängerung: Am nächsten Morgen ist in der Regel eine neue Anmeldung nötig.
- Unter Windows schützt der Speicher vor anderen Benutzerkonten, nicht vor Programmen unter Ihrem eigenen Konto.

### Direkt beim Landesportal anmelden

Beim ersten Anmelden fragt das Plugin nach Ihrem Portal. Mit einem Portal öffnet das Fenster gleich dieses, etwa Moin.Schule, und die Anmeldung dort genügt. Mit „Keine Vorauswahl, nicht mehr fragen“ (etwa bei Zugängen in zwei Ländern) öffnet es die Anmeldeseite von AIS.chat; dort klicken Sie auf „Mit VIDIS einloggen“ und suchen Ihr Bundesland. Brechen Sie die Frage ab, wird nicht angemeldet und nichts gespeichert. Ändern können Sie die Wahl jederzeit unter „Plugins“ → „Anmeldeportal wählen …“.

Zur Wahl stehen die Portale, zu denen VIDIS aus AIS.chat weiterleitet (geprüft am 26.12.2026 bis zur Anmeldeseite des Portals, ohne Anmeldung): Niedersachsen, Sachsen-Anhalt, AIS Nutzerverwaltung, Baden-Württemberg, Bayern, Berlin, Brandenburg, Bremen, Bremerhaven, Hamburg, Hessen, Nordrhein-Westfalen, Saarland (nur bis zur Weiterleitung von VIDIS), Sachsen, Schleswig-Holstein und Thüringen. Gespeichert wird nur die Kennung des Portals (oder „keine“), in den Einstellungen des Plugins in moocp.

Zeigt das Fenster eine Fehlerseite, wählen Sie „Keine Vorauswahl“.

## Werkzeuge

| Werkzeug | Was es tut | Fenster in moocp |
|---|---|---|
| `ais_anmelden` | Anmeldung anstoßen | – (Browserfenster zum Anmelden) |
| `ais_lernszenarien` | eigene Lernszenarien auflisten | – |
| `ais_lernszenario_lesen` | alle Felder, Material, Teilen-Status, Schüler-Link | – |
| `ais_lernszenario_duplizieren` | Kopie anlegen und gleich anpassen | ab „mittel“ |
| `ais_lernszenario_aendern` | einzelne Felder ändern | ab „mittel“; ein vorhandenes Bild ersetzen: immer |
| `ais_material_hinzufuegen` | Dateien und Links anhängen | ab „mittel“ |
| `ais_material_entfernen` | Dateien und Links entfernen | Links ab „mittel“; Dateien immer |
| `ais_teilen` | für Lernende teilen, verlängern, Token-Limit erhöhen | ab „mittel“ |
| `ais_teilen_beenden` | Teilen beenden | immer |

Der Grundsatz: Ein Fenster, das auch auf der Stufe „keine“ kommt, gibt es nur, wenn etwas unwiederbringlich verloren geht (Schüler-Link und Teilnahme-Code beim Beenden; eine Datei oder ein Bild, das AIS.chat löscht). „ab mittel“ heißt: Auf „keine“ fragt moocp **nicht**, auch nicht beim Teilen und beim Einschalten von „mit der Schule teilen“ oder Link. Die KI holt deshalb vor jedem Schreiben Ihre Zustimmung im Chat ein (Werkzeugbeschreibung und Skill verlangen das; erzwingen kann das Plugin es nicht). In der Freigabe stehen die wichtigen Angaben, die das Plugin selbst ermittelt, und auf Wunsch eine Zusammenfassung „von der KI“.

**Grenzen**

- Teilen höchstens 130 Tage ab jetzt; verlängern nur, solange weniger als 100 Tage übrig sind. Über 30 Tage verlängert das Plugin selbst.
- Token-Limit nur 1, 5, 10, 25, 50 oder 100 %; andere Wünsche werden aufgerundet. Ist so viel Guthaben nicht mehr frei, gilt der Rest („Maximum“). Bei einem laufenden Teilen lässt es sich nur erhöhen.
- Material: csv, docx, htm, html, md, odp, ods, odt, pdf, pptx, tex, txt, xlsx; höchstens 20 MB je Datei, 5 Dateien und 5 Links je Szenario. **Bilder nimmt AIS.chat nicht als Material**, nur als Avatarbild (jpeg, png, webp).
- Dateien liest das Plugin nur aus seinem Ordner `plugin-ais` im Arbeitsordner von moocp.
- Nicht möglich: als Community-Vorlage einreichen, Chats der Lernenden lesen, Charaktere bearbeiten.

## Chat auf einer Aktivitätsseite

Das Plugin bringt eine feste Skript-Vorlage mit (`ais/chat`). Die KI setzt sie mit dem Werkzeug `skript_einbauen` von moocp in eine Aktivität, etwa eine Textseite oder Aufgabe; dafür liefert sie nur den Titel, den Schüler-Link und wahlweise ein Avatarbild aus dem Arbeitsordner. Auf der Seite dieser Aktivität (nicht auf der Kurshauptseite) erscheint unten rechts ein Symbol, das den Chat in einem Fenster öffnet. AIS.chat wird erst beim ersten Öffnen geladen.

Dem Skript stimmen Sie einmal beim Zulassen des Plugins zu; dort sehen Sie den Programmcode und den Server. Beim Einbau zeigt moocp einen Hinweis statt einer Codewarnung. In Moodle muss dafür niemand etwas einstellen. Zum Entfernen im Editor die Quellcode-Ansicht öffnen und alles zwischen `<!-- moocp-skript ais/chat -->` und `<!-- /moocp-skript ais/chat -->` löschen (oder die KI darum bitten).

## Datenschutz

- **Zugangsdaten** geben Sie nur im Browserfenster ein. Die KI bekommt weder sie noch Cookies.
- **Cookies** von AIS.chat hält das Plugin im Arbeitsspeicher; nur mit [Anmeldung aufrechterhalten](#anmeldung-aufrechterhalten) zusätzlich im Geheimnisspeicher von moocp. Auch der Browser schreibt sie nicht in sein Profil. Der Browser arbeitet für die Anmeldung und für jeden Aufruf mit einem frischen Wegwerf-Profil im Temp-Ordner, das danach gelöscht wird; Ihr eigenes Browserprofil bleibt unberührt. Bei einem harten Abbruch des Rechners kann ein solches Profil liegen bleiben.
- **An die KI** (und damit an deren Anbieter) gehen die Inhalte Ihrer Lernszenarien, die sie liest: Namen, Texte, Autor, Namen der Dateien, Links, Editor-Link und der Schüler-Link samt Teilnahme-Code. Schreiben Sie keine personenbezogenen Daten von Lernenden in Lernszenarien.
- **Protokoll von moocp:** je Schreibvorgang eine Zeile mit Werkzeug, Kennung, Geändertem (auch Namen von Dateien und Links), höchstens 200 Zeichen des Prompts und dem Ende des Teilens. Nie Cookies oder Teilnahme-Codes.
- **Verbindungen:** Das Plugin selbst spricht nur mit AIS.chat und moocp. Der Browser lädt die Seiten von AIS.chat mit allem, was diese nachladen, und bei der Anmeldung die Seiten von VIDIS und Ihrem Anmeldeanbieter.

## Entwickeln

Ein Dart-Projekt; die Regeln stehen in [CLAUDE.md](CLAUDE.md).

```sh
dart pub get
dart format . && dart analyze && dart test -j 2   # Tests brauchen Chrome/Chromium, unter Linux
```

Die Tests sprechen nie mit dem echten AIS.chat, sondern mit einem gespielten auf diesem Rechner (`AIS_TEST_URL` nimmt nur solche Adressen). `AIS_BROWSER_SICHTBAR=1` zeigt den Browser, der die Seiten bedient.

**An die installierte moocp hängen** (läuft moocp schon, vorher beenden), alles in derselben Shell im Projektordner, damit Plugin und moocp denselben Schlüssel erben:

```sh
export MOOCP_PLUGIN_SCHLUESSEL="$(head -c 32 /dev/urandom | base64 | tr -d '\n=' | tr '+/' '-_')"
dart run bin/ais.dart --port 47920 --entwicklung &   # oder im Debugger mit derselben Variable
moocp --plugin-entwicklung "$PWD"
```

moocp fragt dann im Dialog „Entwicklungs-Plugin anhängen“. Näheres: README von moocp, Abschnitt „Ein Plugin entwickeln“.

**Bauen und paketieren**

| | Linux, macOS | Windows (PowerShell 7) |
|---|---|---|
| Plugin-Ordner (`build/ais`) | `bash bauen.sh` | `pwsh -File bauen.ps1` |
| Release-Dateien (`release/`) | `bash paket.sh` | `pwsh -File paket.ps1` |

Einen entpackten Plugin-Ordner prüft `dart run tool/smoke.dart <Ordner>` (Start, Werkzeuge, Anmeldung und Lesen gegen ein gespieltes AIS.chat).

**Release:** Version in `plugin.json`, `pubspec.yaml`, `lib/src/version.dart` und `CHANGELOG.md` setzen, die Checkliste unten abarbeiten, dann den Tag `v<Version>` pushen. Der Workflow baut und prüft auf allen drei Systemen und veröffentlicht erst, wenn alle bestanden haben. Ein Lauf von Hand (`workflow_dispatch`) baut und prüft, ohne zu veröffentlichen.

Eine tägliche Frühwarnung (`.github/workflows/early-warning.yml`) prüft den Quelltext von AIS.chat auf alles, worauf sich das Plugin verlässt, und legt bei Abweichungen ein Issue an.

## Checkliste vor jedem Release (echtes AIS.chat, eigenes Konto)

Mit dem gebauten Archiv in moocp installiert, nur mit erfundenen Inhalten:

- [ ] Installation: Zustimmungsdialog nennt „inoffiziell“, Skill `ais` wird angeboten, Status „Nicht bei AIS.chat angemeldet“.
- [ ] Erstes Anmelden auf der Seite „Plugins“: Die Portalwahl erscheint, „Abbrechen“ meldet nicht an; nach der Wahl öffnet das Fenster, schließt nach der Anmeldung, Status nennt die Uhrzeit. Beim nächsten Anmelden öffnet es sich sofort.
- [ ] „Anmeldeportal wählen“ → Niedersachsen: Das Fenster öffnet gleich Moin.Schule, nach der Anmeldung dort schließt es und der Status nennt die Uhrzeit. Danach „Keine Vorauswahl“: wieder die Anmeldeseite von AIS.chat.
- [ ] „Anmeldung aufrechterhalten“ einschalten, moocp neu starten: weiter angemeldet, ohne Dialog. „Von AIS.chat abmelden“, neu starten: nicht angemeldet.
- [ ] moocp mehr als 8 Stunden laufen lassen (Rechner wach): weiter angemeldet, die Uhrzeit im Status ist weitergerückt.
- [ ] Anmeldung durch Schließen des Fensters abbrechen: klare Meldung.
- [ ] Lernszenarien auflisten und eines vollständig lesen; mit dem Editor in AIS.chat vergleichen.
- [ ] Eine Vorlage duplizieren und dabei Name, Prompt (aus Datei), Schülerauftrag und Modell setzen; Freigabe prüfen; Ergebnis im Editor ansehen.
- [ ] Ändern: Filter, Bundesland, Avatarbild, „mit Schule teilen“ ein und aus.
- [ ] Material: eine Datei und einen Link hinzufügen und wieder entfernen.
- [ ] Freigabe einmal ablehnen: In AIS.chat ändert sich nichts.
- [ ] Teilen mit 60 Tagen: eine Freigabe, Restzeit in AIS.chat etwa 60 Tage.
- [ ] Auf Stufe „keine“ verlängern: kein Fenster. Teilen beenden und eine Datei entfernen: Fenster.
- [ ] Schüler-Link in einem privaten Fenster öffnen: Der Chat startet.
- [ ] Schüler-Link als URL-Aktivität in einen Testkurs einbauen lassen.
- [ ] Skript-Vorlage: Der Zustimmungsdialog zeigt sie mit Code und Server. Im Testkurs auf eine Textseite einbauen lassen: Hinweis statt Codewarnung, Chat öffnet auch in der Ansicht der Lernenden, erneuter Einbau ersetzt den Block.
- [ ] Token-Limit des laufenden Teilens erhöhen: AIS.chat zeigt den neuen Wert.
- [ ] Teilen beenden: Der Link gilt nicht mehr.
- [ ] Protokoll von moocp ansehen: keine Cookies, keine Teilnahme-Codes.
- [ ] Abmelden: Das nächste Werkzeug fragt wieder nach der Anmeldung.
- [ ] Aufräumen: die Testkopie in AIS.chat und die Testaktivität löschen.

## Lizenz

[AGPLv3](LICENSE). Anmelde-Browser und CDP-Pipe folgen dem Muster von moocp.
