---
id: 052
titel: Reel – Levelaufstieg #3: Level 30, zweite Pfadstufe (Jäger → Bestienmeister)
kanal: instagram
format: reel
geplant_fuer: Sa 26.12.2026, 17:35 (Reel-Tag Sa, Serie Levelaufstieg)
status: autonom
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/052_reel_levelaufstieg_meister.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/052_reel_levelaufstieg_meister_vorschau.jpg
veroeffentlicht_am: 2026-12-26 17:37 MEZ (16:37:27 UTC, autonom, instagram-reel:18668485993017134)
link: https://www.instagram.com/reel/DhazCe_BKEI/
---

## Ziel
Reichweite bei Nicht-Followern, Serie „Levelaufstieg“ (#3). Löst die Schlusskarte von Reel 042 ein („Level 30: die zweite Pfadstufe“) und bleibt beim Jäger aus Folge 2. Umsetzung der Wochenauswertung 21.12.2026: **10,5 s** (statt 14,7 s), **Auflösung vor Sekunde 2** (Levelaufstieg bei ca. 1,0 s: Level 30 im HUD, Meldung „Klassenentwicklung bereit!“), **Hook 3 Wörter** („Level 30: Bestienmeister.“). CTA: Folgen (Schlusskarte) und Frage in der Caption.

## Skript (10,5 s, 1080×1920, 30 fps, stille AAC-Spur; aufgenommen 22.12.2026)
| Zeit | Bild (echtes Spiel, Live-Stand `origin/main`, Testmodus, Kartengrund ohne Kacheln) | Text |
|---|---|---|
| 0,0–1,0 s | Hook-Tafel oben: Bestienmeister-Figur groß (`figs/bestienmeister.png`), Kicker „Levelaufstieg #3“, Hook „Level 30: Bestienmeister.“; darunter Schuss auf einen Rohling, Schadenszahl | Hook-Tafel |
| 1,0–2,6 s | Rohling besiegt, Level 30 im HUD, Meldung „Klassenentwicklung bereit! (Charakter)“ | Level 30: die zweite Pfadstufe. |
| 2,6–4,6 s | Fenster „Klassenentwicklung“: Jäger · Stufe 1 von 3, Stufe 30 ✅, „Prüfung der Meister“ erfüllt, „Nächste Stufe: Bestienmeister – Neue Fähigkeit: Rudelangriff“, „Aufsteigen“ | – (Fenster frei) |
| 4,6–6,3 s | Karte: Figur ist jetzt Bestienmeister (mit Tiergefährte), Meldung „Aufstieg: Bestienmeister! Neue Fähigkeit: Rudelangriff · [Episch] Bestienmeister-Beil“ | Bestienmeister. Neu: Rudelangriff. |
| 6,3–8,5 s | Kampfkarte Waldtyrann (Boss, Leben 1400/1400, unverändert), Rudelangriff aus dem Fähigkeiten-Fächer: 380 Schaden, Leben 1020/1400, der Waldtyrann kommt heran | Rudelangriff: Dein Rudel greift mit an. |
| 8,1–10,5 s | Schlusskarte „Levelaufstieg #3 · Folge für Teil 4 · Nächster Pfad, neuer Aufstieg.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung: `RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js meister` (neue Szene `meister`). Testmodus Augsburg ohne Kartenkacheln, Anzeige „Testmodus“ ausgeblendet, keine Entwickler-Vorschau (`?dev=1`), Spielstand Stufe 1 → 2 (nie Stufe 3). Spielstand vorbelegt: Level 29 mit einem fehlenden Sieg bis Level 30, „Prüfung der Meister“ erfüllt (wie Reel 042). Leben des Waldtyrannen **nicht** verändert (erster Versuch mit erhöhtem Leben verworfen, weil die Anzeige „4000 / 50“ unecht wirkte). Charakter-Bildschirm mit Erfahrungsanzeige übersprungen – **keine Erfahrungszahlen im Bild**. Hook-Schrift in dieser Szene 24 px (langes Wort, sonst am Rahmen). Einzelbilder bei 0,05 / 1,0 / 1,4 / 2,0 / 3,0 / 3,6 / 4,4 / 5,2 / 6,0 / 7,0 / 8,0 / 9,6 s angesehen 22.12.2026.

## Faktenprüfung
- Zweite Pfadstufe mit Level 30 → `UP_LV=[15,30,50]` (`index.html` auf `origin/main`, geprüft 22.12.2026) → live
- Aufstieg braucht zusätzlich „Prüfung der Meister“ (Monster besiegen, Elite-Monster besiegen, Meter laufen) → `UPQ[1]` (`t:'Prüfung der Meister'`) → live. Zahlen nur im Video sichtbar (Stufe 2, nicht die dritte Stufe; nur `UPQ[2]` ist geheim), in der Caption nicht genannt.
- Fenster „Klassenentwicklung“ bei Stufe 1 zeigt „Nächste Stufe“ mit Name und neuer Fähigkeit, keinen Hinweis auf die dritte Stufe außer „Stufe 1 von 3“ → `openSheet('up')`, Zweig `S.tier===1` → live
- Jäger → Bestienmeister, Fähigkeit „Rudelangriff“ („Dein Rudel greift an: …“) → `PATHS.jaeger.st[1]` (`n:'Bestienmeister'`, `sk.n:'Rudelangriff'`, `hits:4`) → live. Trefferzahl und Faktor in der Caption nicht genannt.
- Jäger-Pfad „Tiergefährte“, Jäger-Fähigkeit „Wolf, fass!“ → `PATHS.jaeger.t`, `PATHS.jaeger.st[0].sk.n` → live
- Belohnung beim Aufstieg (Meldung „[Episch] Bestienmeister-Beil“) → `upok`: `addGear('q|'+S.path+'|'+S.tier,0)` → live; in der Caption nicht erwähnt
- Rohling und Waldtyrann sind Monster im Spiel → `MOBS.rohling`, `MOBS.waldtyrann` (`n:'Waldtyrann'`, `tier:'boss'`) → live. Kein Fundort genannt.
- Dritte Stufe nur „bleibt ein Geheimnis“; kein Name, keine Werte, keine Bedingung, keine Figur → Regel Pascal 20./21.11.2026; Level 50 nicht genannt
- Keine Zahlen zur XP-Kurve, keine Zeitangaben, keine Feiertagsbezüge
- Ruin Walk insgesamt → in Entwicklung (Schlusskarte, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Level 30. Aus dem Jäger wird der Bestienmeister.

Für die zweite Pfadstufe reicht das Level nicht. Vorher wartet die Prüfung der Meister: Monster und Elite-Monster besiegen und Strecke laufen.

Danach kommt der Rudelangriff. Statt eines Wolfs greift jetzt dein ganzes Rudel mit an, hier gegen den Waldtyrann. Die dritte Stufe bleibt ein Geheimnis.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Wolf allein oder gleich das ganze Rudel: Was passt besser zu dir?

#ruinwalk #rpgklassen #pixelrpg #gpsrpg #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #rpgklassen #pixelrpg #gpsrpg #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit der Bestienmeister-Figur, einer Figur mit Fellmütze, Beil und einem braunen Tiergefährten, und dem Satz „Level 30: Bestienmeister.“, darunter schießt die Figur auf ein Monster und die Levelanzeige springt auf 30. Dann öffnet sich das Fenster „Klassenentwicklung“ mit der erfüllten „Prüfung der Meister“ und der nächsten Stufe „Bestienmeister, neue Fähigkeit Rudelangriff“. Nach dem Aufstieg setzt die Figur im Kampf gegen den Boss Waldtyrann den Rudelangriff ein, 380 Schaden. Zum Schluss das Logo und „Folge für Teil 4“.

## Notizen für Pascal
- Für Sa 26.12. vorbereitet, aus dem Live-Stand (`origin/main`) aufgenommen. Erste kurze Fassung nach der Wochenauswertung (10,5 s, Auflösung bei ca. 1 s, Hook 3 Wörter) – in 7 Tagen gegen 042 (14,7 s) messen.
- Schlusskarte kündigt keine dritte Stufe an („Nächster Pfad, neuer Aufstieg.“).
- Musik nur, wenn du das Reel selbst in der App postest; per API ohne Musik (stille Spur).
