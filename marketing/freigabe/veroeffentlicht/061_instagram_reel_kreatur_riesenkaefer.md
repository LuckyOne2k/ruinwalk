---
id: 061
titel: Reel – Kreatur der Woche #3: Riesenkäfer (Panzer)
kanal: instagram
format: reel
geplant_fuer: Mi 30.12.2026, 17:35 (Reel-Tag Mi, Serie Kreatur der Woche)
status: autonom
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/061_reel_kreatur_riesenkaefer.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/061_reel_kreatur_riesenkaefer_vorschau.jpg
veroeffentlicht_am: 2026-12-30T16:37:06Z (17:37 Berlin), instagram-reel:18094338533283387
link: https://www.instagram.com/reel/DhlGLpFtCdP/
---

## Ziel
Reichweite bei Nicht-Followern, Serie „Kreatur der Woche“ (#3). Löst die Schlusskarte von Reel 040 ein („Folge für Kreatur #3“). Nach den Lehren der Wochenauswertung: **10,8 s**, **Auflösung vor Sekunde 2** (Untertitel „Panzer: Er nimmt weniger Schaden.“ ab ca. 1,0 s), **Hook 4 Wörter** („Der Käfer trägt Panzer.“). Normales Monster aus Wald und Wiese (Reihenfolge Abschnitt 2: erst normale Monster). CTA: Folgen (Schlusskarte) und Frage in der Caption.

## Faktenprüfung
Geprüft am 27.12.2026 und erneut 29.12.2026 gegen `origin/main:index.html`; Aufnahme aus demselben Stand (`RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js kaefer`).
- Riesenkäfer, normales Monster → `MOBS.kaefer` `n:'Riesenkäfer'`, `tier:'normal'` → live
- Greift von selbst an → `ag:1`, Infokarte „😡 Aggressiv“ → live
- Panzer: nimmt weniger Schaden → `ab:'panzer'`, `ABIL.panzer` „Nimmt 35 % weniger Schaden.“, Schadensberechnung `if(m.ab==='panzer')dmg=Math.max(1,Math.round(dmg*.65))` → live; in Caption und Untertitel ohne Zahl (Infokarte im Video zeigt den Spieltext)
- Lebensraum Wald sowie Wiese & Feld → `hab:'wg'`, Infokarte „Lebensraum: Wald, Wiese & Feld“ → live
- Beute Käferpanzer, „oft“ → `drops:[{i:'kaefer',min:1,max:2,c:.67}]`, `ITEMS.kaefer.n:'Käferpanzer'`; im Video Meldung „Riesenkäfer besiegt! +1 Käferpanzer“ → live
- Video: echte Spielgrafik, Testmodus ohne Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Figur Wanderer Level 3 (keine Pfadstufe, keine verborgene Klasse, keine Entwickler-Vorschau).
- **Neu aufgenommen am 29.12.2026 nach der Regel „Nur echte Kämpfe“ (Pascal, 28.12.2026): Es wurde kein Spielwert gesetzt** – kein Leben/Restleben des Käfers, keine Lebenspunkte/Energie der Figur, kein festgelegter Zufall (`T.rand` entfernt, ebenso `S.mh`- und `S.hp`-Setzen). Gespielt nur über die Spielknöpfe (Zuschlagen, ⓘ). Einzige Vorbereitung: Testmodus-Spielstand (Level 3, Wanderer) und Startposition neben einem vorhandenen Käfer. Ein Schnitt überspringt nur echte Spielzeit (Kampf lief ohne Aufnahme weiter; danach zeigt die Infokarte weiter den erspielten Wert 9/38). Die Beute (Käferpanzer, 67 %) fiel im zweiten Versuch echt; der erste Versuch ohne Käferpanzer wurde verworfen. Befehl: `RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js kaefer`, 10,8 s. Einzelbilder 0,05/0,9/1,6/3,0/5,0/5,6/6,0/6,5/7,5/8,3/9,8 s am 29.12.2026 angesehen: Käfer groß ab Bild 1, „Panzer“-Untertitel vor Sekunde 2, Infokarte, Sieg mit Meldung „Riesenkäfer besiegt! +1 Käferpanzer“, Schlusskarte „Folge für Kreatur #4“.
- Kein Feiertagsbezug, keine Termine, keine Zusagen.
- Ruin Walk insgesamt → in Entwicklung (Schlusskarte „In Entwicklung · echte Spielgrafik“, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Kreatur der Woche, Folge 3: der Riesenkäfer. Sein Panzer schluckt einen Teil jedes Treffers.

Der Riesenkäfer greift von selbst an. Wegen seines Panzers nimmt er weniger Schaden, der Kampf dauert also etwas länger als gedacht.

Du triffst ihn im Wald und auf Wiese und Feld. Besiegst du ihn, bleibt oft ein Käferpanzer zurück.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Welche Kreatur soll nächste Woche dran sein?

#ruinwalk #pixelart #gpsgame #pixelartgame #indiegame

## Hashtags
#ruinwalk #pixelart #gpsgame #pixelartgame #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen grünen Pixel-Art-Käfer mit roten Augen und dem Text „Kreatur der Woche #3. Der Käfer trägt Panzer.“ Darunter steht eine Figur mit Kapuze und Schleuder auf einer hellen Karte, ein grüner Käfer greift an, rote Schadenszahlen. Eine Infokarte zeigt „Aggressiv“, „Lebensraum: Wald, Wiese & Feld“ und „Panzer: Nimmt 35 % weniger Schaden“. Dann die Meldung „Riesenkäfer besiegt! +1 Käferpanzer“. Untertitel erklären Panzer, Lebensraum und Beute. Zum Schluss das Logo und „Folge für Kreatur #4“.

## Notizen für Pascal
- Keine Musik (per API nicht wählbar). Szene `kaefer` in `marketing/grafiken/reels_aufnahme.js` ergänzt.
- Hashtags aus dem Pool `09_hashtags_keywords.md`, #pixelartgame im Wechsel statt #pixelrpg.
