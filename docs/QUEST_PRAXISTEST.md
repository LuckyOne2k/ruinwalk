# Quest-System: erster Praxistest (14.12.2026)

Auftrag Pascal (14.12.2026): Tages- und Wochenquests mit einem Cloud-Charakter im echten Spiel nachweisen, ohne Live-Daten zu verändern.

## Aufbau (sichere Testmöglichkeit)
- **Ziel:** Dev-Projekt `jlkqktmvqxibqdcobbhf` (echtes Supabase: Auth, PostgREST, Postgres). Vorher geprüft: Schema-Fingerabdruck = Produktion (474 Zeilen, md5 `c91151ba…`), 0 Konten.
- **Spiel:** unverändertes `index.html` aus `main` (`46c43a0`) in Chromium (Playwright), Testschnittstelle `__RW_TEST` nur zum Auslesen, kürzere Sync-/Quest-Takte wie in `tests/`.
- **Umleitung:** Jede Anfrage an die Live-Adresse wurde im Testskript abgefangen und nach Dev geschickt (Publishable Key getauscht). Alle anderen Hosts waren im Browser gesperrt (`--host-resolver-rules`); keine Anfrage erreichte die Produktion. Keine Änderung am Spielcode.
- **Netz:** Dafür wurde der Host `jlkqktmvqxibqdcobbhf.supabase.co` in der Cloud-Umgebung freigeschaltet (nur Dev).
- **Testkonto:** eigens angelegt auf Dev (`rw-praxistest@ruinwalk.invalid`, per SQL bestätigt, Anmeldung über die echte Auth-Schnittstelle). Danach vollständig gelöscht (Kaskade, alle Tabellen 0).
- Fortschritt wurde wie beim Spielen im Spielstand erhöht (Zähler in `S.stats`) und über das normale Speichern hochgeladen; der Server bestätigt nur im Ratentempo.

## Ergebnisse
| # | Prüfung | Ergebnis |
|---|---|---|
| 1 | Anmeldung, Cloud-Charakter anlegen (Platz 1), Spielen | bestanden |
| 2 | Vor dem ersten Speichern: keine Aktivierung (`level_unconfirmed`) | bestanden (gewollt) |
| 3 | Erstes Speichern → bestätigtes Level 1, Zähler-Startstand; automatische Aktivierung 3 Tages- + 3 Wochenquests, Stufe 1, Menge und Startstand festgeschrieben | bestanden |
| 4 | Ratenbremse: sofort nach Speichern nur anteilig bestätigt (z. B. Fell 1 statt 6), nach Wartezeit voll | bestanden |
| 5 | Fortschrittsanzeige im Questfenster (z. B. „Fell erbeuten 3/3“), Knopf „Abschließen: 10 XP · 10“ | bestanden |
| 6 | Abschluss Tagesquest per Knopf: +10 XP, +10 Kupfer, Meldung „Questbelohnung erhalten“, `qrid` ergänzt | bestanden |
| 7 | Item-Belohnung Tag (Holzschlag: +3 Kleiner Stein) und Woche (Kräuterkunde: +40 XP, +40 Kupfer, +6 Heilkraut, Levelaufstieg auf 2) | bestanden |
| 8 | Abgleich Server ⇄ Datenbank ⇄ Spielstand: Questzeilen `abgeschlossen`, Gutschriften `im_spielstand`, `characters.character_data` lv 2 / xp 20 / cu 60 / Items / 3 rids = Anzeige im Spiel | bestanden |
| 9 | Neuladen: Stand aus der Cloud, keine zweite Gutschrift | bestanden |
| 10 | Doppelabschluss im Spiel (2 Quests erneut) und direkt über die API (2×): gleiche Antwort, keine zweite Gutschrift | bestanden |
| 11 | API: unbekannte Quest, falscher Zeitraum, fremder Charakter → `not_found`; ohne Anmeldung → `permission denied` | bestanden |
| 12 | Manipulation (zweiter Testcharakter): Level 50, 999.999 Kills, Mio. Meter, 9.999 Rohstoffe sofort gespeichert → bestätigt Level 1, Kills 0, Walk 11; Abschluss → `quest_not_ready`; keine Gutschrift; 14 Protokolleinträge `bestaetigung_rueckstand`; gefälschte rid in `qrid` ohne Wirkung | bestanden |
| 13 | Browser: 0 JavaScript-Fehler; 59 Serveraufrufe des Spiels, alle HTTP 200 | bestanden |

Fehlgeschlagen: nichts im Spiel oder auf dem Server. Zwei Abbrüche betrafen nur das Testskript (Startbildschirm über dem Questfenster ohne GPS-Start; Wartebedingung nach schneller Speicherung) und wurden im Skript behoben.

## Beobachtung (kein Fehler, Entscheidung offen)
- Während jeder Hintergrund-Aktualisierung der Quests (`QS.busy`) zeigen alle abschlussbereiten Knöpfe kurz „⏳ Wird abgeschlossen …“ und sind gesperrt, auch wenn der Spieler nichts angetippt hat. Funktional harmlos, sprachlich irreführend. Mögliche Korrektur: den Text nur zeigen, wenn ein Abschluss läuft (eigener Merker statt `QS.busy`). Nicht umgesetzt (keine Codeänderung ohne Rückmeldung).

## Nicht geprüft
- Echtes GPS/Laufen und echte Kämpfe auf dem Handy (Zähler wurden im Spielstand gesetzt); Darstellung auf echten Mobilgeräten.
- Produktion selbst (bewusst keine Testdaten live).
- Periodenwechsel (09:00 Uhr) und Fristablauf von Gutschriften (14 Tage) im echten Betrieb; lokal/CI getestet.
- Gleichzeitiges Spielen auf zwei Geräten.
