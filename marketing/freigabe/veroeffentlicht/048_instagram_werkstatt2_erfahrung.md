---
id: 048
titel: Einzelbild – Werkstatt #2: Schneller zur ersten Klasse (XP-Kurve V2)
kanal: instagram
format: post
geplant_fuer: Di 22.12.2026, 17:35 (Serie Werkstatt)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/048_werkstatt2_erfahrung.jpg
bild_url:
veroeffentlicht_am: 2026-12-22T16:36:37Z (17:36 Berlin)
link: https://www.instagram.com/p/DhQfzldjRsY/ (instagram:18140754856820328)
---

## Ziel
Bindung und Kommentare: zweite Folge der Serie „Werkstatt“ (`13_beitragsmix_serien.md`, Abschnitt 2). Ehrliches Entwickler-Update zu einer echten, live angekommenen Änderung (XP-Kurve V2). CTA: Frage A/B, passend zur Story 049.

## Faktenprüfung
- Klassenwahl auf Level 5 → `CLASS_LV` (Meldung „Du kannst jetzt eine Klasse wählen“ in `lvMsg`) → live
- Bedarf Level 1–4 jetzt 30/50/70/90, zusammen 240 Erfahrung bis Level 5; vorher `40·L` = 40+80+120+160 = 400 → `XP_NEED_LOW=[30,30,50,70,90]`, `xpNeed` in `index.html` auf `origin/main`; `docs/balancing/XP_KURVE.md` (Tabelle „Summe bis Level 5: 400 → 240“), Commit `c261d49` (Entscheidung Pascal 14.12.2026) → live
- Ab Level 8 braucht jedes Level mehr als vorher (Level 5–7 gleich: 200/240/280, Level 8: 352 statt 320) → Formel `40·L + 4·L·max(0, L−7)`, `XP_KURVE.md` → live
- Live: Merge `5297f29` (PR #26) in `main`, Workflow „Deploy Ruin Walk to Pages“ für `5297f29` am 15.12.2026 erfolgreich (`gh api …/actions/runs?branch=main`, abgefragt 21.12.2026)
- Level 50 = Höchststufe → `LV_CAP` → live (keine Aussage zur dritten Stufe)
- Grafik: Vorlage `screenshot`, echter Screenshot des Charakter-Bildschirms aus dem `main`-Stand (`git archive origin/main`), Testmodus ohne Kartenkacheln, Ausschnitt ohne HUD und ohne Anzeige „Testmodus“, Spielstand Wanderer Level 4 mit 62 Erfahrung („Erfahrung 62 / 90“). Keine Entwickler-Vorschau, keine verborgene Klasse, kein Ort. Datei `marketing/grafiken/screenshots/werkstatt2_erfahrung_level4.png`, Motivdatei `marketing/grafiken/werkstatt2-motive.json`, angesehen 21.12.2026.
- Ruin Walk insgesamt → in Entwicklung (`config.json` `spiel_oeffentlich: false`)
- Nicht erwähnt: Levelbremse für Quests (Q5, Server), Spielzeit-Schätzungen (nicht gemessen), Ohnmacht-Verlust, Termine, Links.

## Caption Instagram
Werkstatt, Folge 2: Bis zur ersten Klasse geht es jetzt schneller.

Auf Level 5 wählst du deine Klasse. Bisher brauchtest du bis dahin 400 Erfahrung, jetzt sind es 240. Die ersten vier Level vergehen damit spürbar zügiger.

Dafür wird der Weg nach oben länger: Ab Level 8 braucht jedes Level mehr Erfahrung als vorher.

Ruin Walk ist noch in Entwicklung. Wie levelst du am liebsten? A schnell aufsteigen, B lange auf etwas hinarbeiten.

#ruinwalk #devlogde #indiedevde #indiegamedev #gpsrpg

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #devlogde #indiedevde #indiegamedev #gpsrpg
(Pool Indie/Entwicklung nach `09_hashtags_keywords.md`, rotiert gegenüber Werkstatt #1: #gpsrpg statt #pixelrpg.)

## Alt-Text
Grafik vor einem dunklen, gemalten Wald mit Ruinen. Oben: „Werkstatt #2. Schneller zur ersten Klasse. Bis Level 5 brauchst du jetzt 240 statt 400 Erfahrung.“ Darunter ein Handy-Ausschnitt aus dem Spiel: der Charakter-Bildschirm mit „Wanderer, Erfahrung 62 / 90“, Level 4, Leben 100 von 130, Angriff 18, Verteidigung 0, und die Pixel-Art-Figur des Wanderers mit Kapuze und Schleuder zwischen leeren Ausrüstungsplätzen. Unten „Echter Ausschnitt aus dem Charakter-Bildschirm“ und der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Für Dienstag 22.12. vorbereitet (Status `entwurf`, Prüfung bestanden). Die Änderung ist seit 15.12. live.
- Satz „Level 50 soll man sich erarbeiten“ (eigene Deutung) am 22.12.2026 vor dem Veröffentlichen entfernt, da noch ohne Antwort von Pascal (Auftrag Lauf 22.12.). Grafik enthielt den Satz nicht, daher nicht neu gerendert.
