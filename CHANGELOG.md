# Änderungen

## 0.1.3 (2026-12-28)

Grundsatz: Ein Fenster, das die Freigabestufe übergeht, nur bei unwiederbringlichem Verlust (#19).

- Teilen, Verlängern, Token-Limit sowie das Einschalten von „mit der Schule teilen“ oder Link-Zugang folgen jetzt Ihrer Freigabestufe: Auf „keine“ kommt kein Fenster mehr.
- Neu auf jeder Stufe: Dateien aus dem Material entfernen und ein vorhandenes Bild ersetzen, weil AIS.chat die alte Datei löscht. „Teilen beenden“ fragt weiter auf jeder Stufe.
- Das Hinweisfenster mit „OK“ vor dem Anmeldefenster entfällt.
- Die KI holt vor jedem Schreiben Ihre Zustimmung im Chat ein; `ais_lernszenario_aendern` nennt die alten Werte unter „vorher“.

## 0.1.2 (2026-12-26)

- Beim ersten Anmelden fragt das Plugin nach dem Anmeldeportal; „Keine Vorauswahl, nicht mehr fragen“ stellt die Frage ab. Nach der Wahl entfällt der Hinweis mit „OK“.
- Die Anmeldung bleibt erhalten, solange moocp läuft: Das Plugin übernimmt das verlängerte Sitzungs-Cookie von AIS.chat, statt nach 8 Stunden eine neue Anmeldung zu verlangen.
- „Anmeldung aufrechterhalten“ (auf Wunsch, Vorgabe aus): Die Anmeldung übersteht auch einen Neustart von moocp. Gespeichert wird nur das Sitzungs-Cookie im Geheimnisspeicher von moocp; „Von AIS.chat abmelden“ löscht es.

## 0.1.1 (2026-12-26)

- „Anmeldeportal wählen …“: Das Anmeldefenster öffnet auf Wunsch gleich das Landesportal (etwa Moin.Schule), ohne Anmeldeseite von AIS.chat und Bundesland-Suche bei VIDIS.

## 0.1.0 (2026-12-25)

Erste Version der Brücke für AIS.chat. Inoffizielles Plugin, nicht von der FWU.

- Anmelden bei AIS.chat im sichtbaren Browser; die Sitzung liegt nur im Arbeitsspeicher.
- Lernszenarien auflisten und lesen, samt Schüler-Link.
- Lernszenarien duplizieren und in den Feldern des Editors ändern.
- Material (Dokumente und Links) hinzufügen und entfernen.
- Teilen bis 130 Tage mit einer Freigabe, verlängern, Token-Limit erhöhen und beenden.
- Jedes Schreiben über die Freigabe von moocp und mit Protokollzeile; Teilen fragt auf jeder Stufe.
- Meldung mit fertigem Issue-Text, wenn sich AIS.chat geändert hat; tägliche Frühwarnung.
- Skript-Vorlage `ais/chat`: Chat auf einer Aktivitätsseite über `skript_einbauen` von moocp.
- Skill `ais`.
