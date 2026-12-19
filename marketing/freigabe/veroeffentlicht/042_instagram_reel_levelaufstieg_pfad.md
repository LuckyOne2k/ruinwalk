---
id: 042
titel: Reel – Levelaufstieg #2: Level 15, erste Pfadstufe (Bogenschütze → Jäger)
kanal: instagram
format: reel
geplant_fuer: Sa 19.12.2026, 17:35 (Reel-Tag Sa, Serie Levelaufstieg)
status: autonom
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/042_reel_levelaufstieg_pfad.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/042_reel_levelaufstieg_pfad_vorschau.jpg
veroeffentlicht_am: 2026-12-19T16:38:23Z (17:38 Berlin)
link: https://www.instagram.com/reel/DhIxlggBiBx/ (instagram-reel:18120094901122623)
---

## Ziel
Reichweite bei Nicht-Followern, Serie „Levelaufstieg“ (#2). Löst die Ankündigung der Schlusskarte von Reel 012 ein („Level 15: die erste Pfadstufe“) und bleibt beim Bogenschützen aus Folge 1. Hook in der ersten Sekunde: Bogenschützen-Figur groß + „Level 15: der erste Pfad.“ (5 Wörter), darunter läuft der Kampf ab Bild 1. CTA: Folgen (Schlusskarte „Folge für Teil 3 – Level 30: die zweite Pfadstufe“) und Frage in der Caption.

## Skript (14,7 s, 1080×1920, 30 fps, stille AAC-Spur; aufgenommen 15.12.2026)
| Zeit | Bild (echtes Spiel, Live-Stand `origin/main`, Testmodus, Kartengrund ohne Kacheln) | Text |
|---|---|---|
| 0,0–1,6 s | Hook-Tafel oben: Bogenschütze groß (`figs/bogen.png`), Kicker „Levelaufstieg #2“, Hook „Level 15: der erste Pfad.“; darunter Schüsse auf einen Rohling, Schadenszahl | Hook-Tafel |
| 1,6–3,6 s | Rohling besiegt, Level 15 im HUD, Meldung „Klassenentwicklung bereit! (Charakter)“ | Level 15: Zeit für einen Pfad. |
| 3,6–8,4 s | Fenster „Klassenentwicklung“: Stufe 15 ✅, „Prüfung der Wege“ erfüllt, „Wähle deinen Pfad“ mit Scharfschütze → Meisterschütze → ?, Jäger → Bestienmeister → ?, Fallensteller → Schattenjäger → ?; Jäger wird gewählt, „Aufsteigen“ | – (kein Untertitel, damit die Pfad-Karten frei bleiben) |
| 8,4–10,4 s | Karte: Figur ist jetzt Jäger, Meldung „Aufstieg: Jäger! Neue Fähigkeit: Wolf, fass! · [Selten] Jäger-Bogen“ | Jäger. Neue Fähigkeit: Wolf, fass! |
| 10,4–12,3 s | Kampfkarte Wildkeiler, im Fähigkeiten-Fächer das neue Wolf-Symbol | Ab jetzt im Kampf: Wolf, fass! |
| 12,3–14,7 s | Schlusskarte „Levelaufstieg #2 · Folge für Teil 3 · Level 30: die zweite Pfadstufe.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung: `RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js pfad` (neue Szene `pfad`; Stand `origin/main` = Live-Stand mit XP-Kurve V2, weil der Arbeitszweig bei `index.html` seit 14.12. zurückliegt). Testmodus Augsburg ohne Kartenkacheln, Anzeige „Testmodus“ ausgeblendet, keine Entwickler-Vorschau (`?dev=1`), Spielstand Stufe 0 → 1 (nie Stufe 3). Spielstand vorbelegt: Level 14 mit einem fehlenden Sieg bis Level 15, „Prüfung der Wege“ erfüllt (wie der Level-4-Spielstand in Reel 012). Der Charakter-Bildschirm mit der Erfahrungsanzeige wird übersprungen (Charakter und Klassenentwicklung im selben Schritt geöffnet) – **keine Erfahrungszahlen im Bild**. Einzelbilder bei 0,0 / 0,5 / 1,0 / 2,0 / 2,5 / 3,0 / 4,5–9,0 / 10,0–13,6 s angesehen 15.12.2026 (Hook ab Bild 1 sichtbar, Figur groß; keine verborgene Klasse, nur „?“).

## Faktenprüfung
- Erste Pfadstufe mit Level 15 → `UP_LV=[15,30,50]`, Fenster `openSheet('up')` („Klassenentwicklung“, „Wähle deinen Pfad“, „Die Entscheidung ist dauerhaft.“) → live (geprüft auf `origin/main`, 15.12.2026)
- Neben dem Level braucht der Aufstieg eine Klassenquest „Prüfung der Wege“ (Monster besiegen, seltene Monster besiegen, Meter laufen) → `UPQ[0]` → live. Zahlen nur im Video sichtbar (Stufe 1, nicht die dritte Stufe), in der Caption nicht genannt.
- Drei Pfade je Grundklasse, Bogenschütze: Scharfschütze, Jäger, Fallensteller → `PATHS.scharf/jaeger/falle` mit `b:'bogen'` → live
- Jäger: „Tiergefährte“, Fähigkeit „Wolf, fass!“ („Dein Wolf greift mit an“) → `PATHS.jaeger.t:'Tiergefährte'`, `PATHS.jaeger.st[0].sk` (`n:'Wolf, fass!'`, `d:'Dein Wolf greift mit an: …'`) → live
- Nächste Stufe Bestienmeister mit Level 30 → `PATHS.jaeger.st[1].n:'Bestienmeister'`, `UP_LV[1]=30` → live
- Dritte Stufe nur als „?“ bzw. „bleibt ein Geheimnis“; kein Name, keine Werte, keine Bedingung → Regel Pascal 20./21.11.2026. Level 50 wird in der Caption nicht genannt (erlaubt, aber nicht nötig).
- Belohnung beim Aufstieg (Meldung „[Selten] Jäger-Bogen“) → `upok`: `addGear('q|'+S.path+'|'+S.tier,0)` → live; in der Caption nicht erwähnt
- Rohling und Wildkeiler sind Monster im Spiel → `MOBS.rohling`, `MOBS.keiler` (`n:'Wildkeiler'`) → live
- Keine Zahlen zur XP-Kurve, keine Zeitangaben (Hinweis Hauptsitzung 15.12.2026)
- Ruin Walk insgesamt → in Entwicklung (Schlusskarte, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Level 15. Jetzt wählst du deinen Pfad.

Jede Grundklasse hat drei Pfade. Der Bogenschütze kann Scharfschütze, Jäger oder Fallensteller werden. Vorher wartet die Prüfung der Wege: Monster besiegen und Strecke laufen.

Hier wird es der Jäger. Mit ihm kommt ein Tiergefährte: Bei „Wolf, fass!“ greift dein Wolf mit an. Mit Level 30 folgt der Bestienmeister. Die dritte Stufe bleibt ein Geheimnis.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Welchen Pfad hättest du genommen?

#ruinwalk #rpgklassen #pixelrpg #gpsrpg #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #rpgklassen #pixelrpg #gpsrpg #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit der Bogenschützen-Figur in Grün und dem Satz „Level 15: der erste Pfad.“, darunter schießt die Figur auf ein Monster, die Levelanzeige zeigt 15. Dann öffnet sich das Fenster „Klassenentwicklung“ mit erfüllten Aufgaben und drei Pfaden: Scharfschütze, Jäger und Fallensteller, jeweils mit einem Fragezeichen für die dritte Stufe. Der Jäger wird gewählt. Zurück auf der Karte trägt die Figur jetzt braune Kleidung, eine Meldung nennt die neue Fähigkeit „Wolf, fass!“, im Kampf gegen einen Wildkeiler erscheint ein Wolf-Symbol. Zum Schluss das Logo und „Folge für Teil 3“.

## Notizen für Pascal
- Aufgenommen aus dem Live-Stand (`origin/main`), nicht aus dem Arbeitszweig. Keine Erfahrungszahlen im Bild.
- Musik nur, wenn du das Reel selbst in der App postest; per API ohne Musik (stille Spur).
