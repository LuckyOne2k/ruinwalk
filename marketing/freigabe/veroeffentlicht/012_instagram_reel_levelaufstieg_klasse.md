---
id: 012
titel: Reel – Levelaufstieg #1: Level 5, Klassenwahl (Bogenschütze)
kanal: instagram
format: reel
geplant_fuer: Sa 12.12.2026, 17:35 (Reel-Tag Sa)
status: autonom
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/012_reel_levelaufstieg_klasse.mp4
video_url:
vorschau_ms: 6500
bild: marketing/grafiken/entwuerfe/012_reel_levelaufstieg_klasse_vorschau.jpg
veroeffentlicht_am: 2026-12-12T16:37:33Z (17:37 MEZ), instagram-reel:18119360582274634
link: https://www.instagram.com/reel/Dg2v6X2hhHQ/
---

## Ziel
Reichweite, Serie „Levelaufstieg“ (der Moment, in dem sich etwas ändert). Bewegung ab Bild 1: Schleuderschüsse auf einen Rohling, der Sieg bringt Level 5. CTA: Folgen („Folge für Teil 2 – Level 15: die erste Pfadstufe“), Frage in der Caption.

## Skript (13,4 s, 1080×1920, 30 fps, stille AAC-Spur; neu aufgenommen 10.12.2026 mit Hook-Tafel)
| Zeit | Bild (echtes Spiel, Testmodus, Kartengrund ohne Kacheln) | Text |
|---|---|---|
| 0,0–1,5 s | Hook-Tafel oben: Wanderer-Figur groß (`figs/wanderer.png`), Kicker „Levelaufstieg #1“, Hook „Ein Sieg bis zur Klassenwahl.“ (5 Wörter); darunter schießt der Wanderer (Level 4) ab Bild 1 auf einen Rohling, Schadenszahl | Hook-Tafel |
| 1,5–4,0 s | Rohling besiegt („Rohling besiegt! +2 Fell“), Level 5 im HUD | Level 5: Zeit für eine Klasse. |
| 4,0–5,3 s | Charakter-Bildschirm (Level 5) | Vier Grundklassen stehen zur Wahl. |
| 5,3–8,6 s | „Klasse wählen“ mit Krieger, Bogenschütze, Elementarmagier, Heiler; Bogenschütze wird ausgewählt und bestätigt (Ebene ausgeblendet, Knopf frei) | Vier Grundklassen stehen zur Wahl. / – |
| 8,6–11,0 s | Karte: Figur ist jetzt Bogenschütze, Meldung „Du bist jetzt Bogenschütze! Neue Fähigkeit: Zielschuss“ | Bogenschütze. Neue Waffe, neuer Weg. |
| 11,0–13,4 s | Schlusskarte: „Levelaufstieg #1 · Folge für Teil 2 · Level 15: die erste Pfadstufe.“ | – |

Herstellung: `node marketing/grafiken/reels_aufnahme.js level` (committeter Stand, Testmodus Augsburg ohne Kartenkacheln, Zoom 19, Anzeige „Testmodus“ ausgeblendet, keine Entwickler-Vorschau, Spielstand Level 4 ohne Pfadstufe). Der Hinweistext im Fenster „Klasse wählen“ („… Upgrades und Klassenwechsel kommen später“, `index.html` `openSheet` class) wird beim Öffnen sofort aus dem Bild gescrollt – im ersten Neuschnitt war er sichtbar, deshalb korrigiert; keine Ankündigung. Einzelbilder (Bild 0, 20, 40, 190–260 und Kontaktbogen alle 20 Bilder) angesehen 10.12.2026.

## Faktenprüfung
- Start als Wanderer ohne Klasse, Klassenwahl ab Level 5 → `CLASSES.wanderer` („Noch keine Klasse.“), `CLASS_LV=5`, `addXP` („Du kannst jetzt eine Klasse wählen“) → live
- Level 4 → 5 braucht 160 Erfahrung (`S.lv*40`), Spielstand 155; ein Rohling bringt `xp:8` → Hook „Ein Sieg bis zur Klassenwahl.“ stimmt → live
- Hook-Figur Wanderer → `figs/wanderer.png`, `CLASSES.wanderer` (`w:'Schleuder'`) → live
- Rohling besiegen bringt Erfahrung → `MOBS.rohling` (`xp:8`), `strike()` → `addXP` → live
- Vier Grundklassen → `PICK=['krieger','bogen','magier','heiler']`, Fenster `openSheet('class')` → live
- Bogenschütze mit Bogen, größere Reichweite → `CLASSES.bogen` (`w:'Bogen'`, `range:60`) → live; erste Fähigkeit wird im Spiel gemeldet (Text aus `C0().sk`)
- Level 15 = erste Pfadstufe → `UP_LV=[15,30,50]` → live (Schlusskarte nennt nur Stufe 1, nichts zur dritten Stufe)
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich)

## Caption Instagram
Level 5. Der Moment, in dem aus dem Wanderer jemand wird.

Du startest ohne Klasse, nur mit einer Schleuder. Jeder Sieg bringt Erfahrung. Mit Level 5 wählst du eine von vier Grundklassen: Krieger, Bogenschütze, Elementarmagier oder Heiler.

Hier wird es der Bogenschütze. Neue Waffe, neue Fähigkeit, neuer Weg. Mit Level 15 wartet die erste Pfadstufe.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Welche Klasse hättest du gewählt?

#ruinwalk #rpgklassen #pixelrpg #gpsrpg #pixelartgame

## Hashtags
#ruinwalk #rpgklassen #pixelrpg #gpsrpg #pixelartgame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit der Wanderer-Figur und dem Satz „Ein Sieg bis zur Klassenwahl.“, darunter schießt eine Pixel-Art-Figur mit Kapuze mit der Schleuder auf ein graues Tier, die Levelanzeige springt von 4 auf 5. Danach öffnet sich der Charakter-Bildschirm und das Fenster „Klasse wählen“ mit vier Klassen und ihren Figuren; der Bogenschütze wird ausgewählt. Zurück auf der Karte trägt die Figur jetzt Bogen und grüne Kleidung, eine Meldung nennt die neue Fähigkeit. Zum Schluss das Logo und „Folge für Teil 2“.

## Notizen für Pascal
- Keine Freigabe nötig (Reel-Sperre erledigt). Ohne Musik.
- Name „Elementarmagier“ steht so im Spiel (Klassenwahl); öffentlich so freigegeben (Pascal, 10.12.2026).
