---
id: 040
titel: Reel – Kreatur der Woche #2 Goblin (Diebstahl)
kanal: instagram
format: reel
geplant_fuer: Mi 23.12.2026, 17:35 (Reel-Tag Mi, Serie Kreatur der Woche; ursprünglich 16.12., verschoben)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/040_reel_kreatur_goblin.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/040_reel_kreatur_goblin_vorschau.jpg
veroeffentlicht_am: 2026-12-23 17:37 MEZ (16:37:47 UTC, autonom, instagram-reel:17927913528454551)
link: https://www.instagram.com/reel/DhTEru7Cpfs/
---

## Ziel
Reichweite bei Nicht-Followern (Reels als Hauptformat). Serie „Kreatur der Woche“ (#2). Anderer Lebensraum als #1 (Waldigel: Wald, Wiese & Feld) und eine sichtbare Mechanik im Bild: Der Goblin stiehlt Münzen und verschwindet (Empfehlung aus `marketing/analyse/2026-12-14_auswertung_woche_reels.md`). Hook in der ersten Sekunde: Goblin groß + „Der Goblin klaut deine Münzen.“ (5 Wörter). CTA: Folgen (Schlusskarte „Folge für Kreatur #3“) und Frage in der Caption.

## Skript (12,4 s, 1080×1920, 30 fps, stille AAC-Spur)
| Zeit | Bild (echtes Spiel, Testmodus, Kartengrund ohne Kacheln) | Untertitel |
|---|---|---|
| 0,0–1,9 s | Hook-Tafel: Sprite Goblin groß, Kicker „Kreatur der Woche #2“, „Der Goblin klaut deine Münzen.“; darunter Wanderer (Level 3) feuert die Schleuder, Schadenszahl, Goblin kommt heran | – |
| 1,9–3,1 s | Kampfkarte Goblin, „Goblin trifft dich“ | Klein, grün und auf Münzen aus. |
| 3,1–5,4 s | Details der Kampfkarte (ⓘ): Verhalten Aggressiv, Lebensraum Fels & Berg, Ruinen & Siedlung, Diebstahl „Stiehlt Münzen und flieht.“, Beute (noch unentdeckt: „?“) | Lebt zwischen Fels und Ruinen. |
| 5,4–7,4 s | Details weiter sichtbar | Beute: Fell, mit Glück Eisenerz. |
| 7,4–8,7 s | Meldung „Goblin stiehlt dir … und flieht!“, Goblin verschwindet, Münzanzeige oben rechts | Diebstahl: Er schnappt zu und flieht. |
| 8,7–10,4 s | Karte ohne Goblin | Weg ist er. Deine Münzen auch. |
| 10,0–12,4 s | Schlusskarte: Logo, „Kreatur der Woche #2 · Folge für Kreatur #3 · Jede Woche eine neue Kreatur aus Ruin Walk.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung (wiederholbar): `node marketing/grafiken/reels_aufnahme.js goblin` (Szene neu am 14.12.2026). Aufnahme aus dem committeten Stand (`git archive HEAD`), Testmodus-Startposition Augsburg, keine Kartenkacheln (keine echten Orte, nur der Hinweis „© OpenStreetMap-Mitwirkende“), Anzeige „Testmodus“ ausgeblendet, Zoom 19. Startmünzen im Spielstand auf 2.500 Kupfer gesetzt, damit der Diebstahl sichtbar ist. Zufall erst so festgelegt, dass kein Diebstahl passiert, danach auf ein mögliches Ergebnis (Diebstahl, im Spiel 35 % je Treffer) – keine Prozentzahl in Caption oder Video. Einzelbilder angesehen (14.12.2026, 0,0/0,5/1,2/2,0/3,5/5,5/7,5/9,0/10,5/11,5 s): Hook-Tafel mit großem Goblin ab Bild 1, Hook-Zeile 5 Wörter, keine verborgene Klasse (Wanderer, Grundfigur), keine Karte mit Orten, keine Entwickler-Vorschau.

## Faktenprüfung
- Goblin ist ein normales Monster, aggressiv → `MOBS.goblin` (`tier:'normal'`, `ag:1`), Kampfkarte „Verhalten: Aggressiv“ → live
- Lebensraum Fels & Berg sowie Ruinen & Siedlung → `MOBS.goblin.hab:'fr'`, `HAB.f`, `HAB.r` → live
- Diebstahl: stiehlt Münzen und flieht → `MOBS.goblin.ab:'dieb'`, `ABIL.dieb` „Stiehlt Münzen und flieht.“, `monsterHit` (`m.ab==='dieb'&&S.cu>0&&Math.random()<.35` → Münzen abziehen, Meldung „… stiehlt dir … und flieht!“, Monster verschwindet aus dem Kampf) → live; passiert nicht bei jedem Treffer, deshalb in der Caption „Manchmal“
- Beute Fell, selten Eisenerz → `MOBS.goblin.drops` (`fell` c .67, `eisenerz` c .2) → live; die Kampfkarte zeigt unentdeckte Beute als „?“ (im Video sichtbar), der Untertitel nennt die Beute aus dem Code
- Figur: Wanderer (Grundfigur vor der Klassenwahl, `CLASS_LV` 5) → live; keine Pfadstufe, keine dritte Stufe
- Hook-Sprite: `marketing/grafiken/sprites/m_goblin.png` (Export aus `sprites*.js`) → echte Spielgrafik
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich, `config.json` `spiel_oeffentlich: false`)
- Nicht erwähnt: verborgene Klassen, Mehrspieler, Dungeons, Weltboss, Termine, Links, Zahlen zu Leben/Schaden/Chancen.

## Caption Instagram
Kreatur der Woche, Folge 2: der Goblin. Er hat es auf deine Münzen abgesehen.

Der Goblin greift von selbst an. Manchmal schnappt er bei einem Treffer ein paar Münzen und ist sofort verschwunden.

Du triffst ihn zwischen Fels und Berg und in Ruinen und Siedlungen. Besiegst du ihn vorher, lässt er Fell fallen, mit Glück auch Eisenerz.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Welche Kreatur soll nächste Woche dran sein?

#ruinwalk #pixelart #gpsgame #pixelrpg #indiegame

## Hashtags
#ruinwalk #pixelart #gpsgame #pixelrpg #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen grünen Pixel-Art-Goblin mit gelben Augen und Holzstab und dem Text „Kreatur der Woche #2. Der Goblin klaut deine Münzen.“ Darunter steht eine Figur mit Kapuze und Schleuder auf einer hellen Karte, ein grüner Goblin kommt heran, rote Schadenszahlen. Eine Infokarte zeigt „Aggressiv“, „Fels & Berg, Ruinen & Siedlung“ und „Diebstahl: Stiehlt Münzen und flieht“. Dann die Meldung „Goblin stiehlt dir … und flieht!“, der Goblin ist weg. Untertitel erklären Lebensraum, Beute und Diebstahl. Zum Schluss das Logo und „Folge für Kreatur #3“.

## Notizen für Pascal
- Ursprünglich für Mi 16.12. vorbereitet, am Mi 23.12. nachgeholt. Einzelbilder 0,0/0,5/1,2/3,5/8,0/11,5 s am 23.12.2026 erneut angesehen: Goblin groß ab Bild 1, Hook 5 Wörter. Keine Musik (per API nicht wählbar).
