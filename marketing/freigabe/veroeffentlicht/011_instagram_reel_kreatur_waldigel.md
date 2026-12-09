---
id: 011
titel: Reel – Kreatur der Woche #1 Waldigel (Dornen)
kanal: instagram
format: reel
geplant_fuer: Mi 25.11.2026, 17:35 (Reel-Tag Mi, Serie Kreatur der Woche)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/011_reel_kreatur_waldigel.mp4
video_url:
vorschau_ms: 1200
bild: marketing/grafiken/entwuerfe/011_reel_kreatur_waldigel_vorschau.jpg
veroeffentlicht_am: 2026-12-09 17:41 MEZ (16:41:02 UTC, autonom, instagram-reel:18092938778282661)
link: https://www.instagram.com/reel/DgvB70vzJly/
---

## Ziel
Reichweite und Wiedererkennung: Serie „Kreatur der Woche“ jetzt als Reel (Entscheidung Pascal 23.11.2026). Bewegung ab Bild 1: Schleuderschuss, Schadenszahl. CTA: Folgen („Folge für Kreatur #2“), Frage in der Caption.

## Skript (12,2 s, 1080×1920, 30 fps, stille AAC-Spur; neu aufgenommen 9.12.2026 nach der Hook-Regel, Abschnitt 2)
| Zeit | Bild (echtes Spiel, Testmodus, Kartengrund ohne Kacheln) | Untertitel |
|---|---|---|
| 0,0–1,7 s | Hook-Tafel oben: Waldigel-Sprite groß (`marketing/grafiken/sprites/m_igel.png`, ca. 340 px breit), Kicker „Kreatur der Woche #1“, Hook „Der Waldigel sticht zurück.“ (4 Wörter). Darunter läuft ab Bild 1 der Kampf: Wanderer (Level 2) schießt mit der Schleuder, „-13“, Dornen „-2“ an der Figur | – (Hook-Tafel) |
| 1,7–2,6 s | Kampf, der Igel wehrt sich („Waldigel trifft dich: -1“) | Klein, friedlich, stachelig. |
| 2,6–5,5 s | Details im Kampf (ⓘ): „Friedlich, wehrt sich nur“, „Lebensraum: Wald, Wiese & Feld“, „Dornen: Verletzt dich, wenn du zuschlägst“ | Dornen: Jeder Treffer sticht zurück. |
| 5,5–8,0 s | Kampf, Details sichtbar | Lebt im Wald und auf Wiese und Feld. |
| 8,0–10,2 s | zweiter Schuss: Igel besiegt, Dornen-Schaden „-2“, Meldung „Waldigel besiegt! +1 Fell“ | Beute: mit etwas Glück ein Fell. |
| 9,8–12,2 s | Schlusskarte: Logo, „Kreatur der Woche #1 · Folge für Kreatur #2 · Jede Woche eine neue Kreatur aus Ruin Walk.“ | – |

Herstellung: `node marketing/grafiken/reels_aufnahme.js igel` (committeter Stand, Testmodus Augsburg ohne Kartenkacheln, Anzeige „Testmodus“ ausgeblendet, Zoom 19, kein `?dev=1`, Spielstand Wanderer Level 2). Zufall im Testlauf festgelegt: kein kritischer Treffer, das Fell fällt (40 %-Chance im Spiel, also ein echtes mögliches Ergebnis; die Caption sagt „mit etwas Glück“). Einzelbilder 0–1,6 s und Rest angesehen (9.12.2026): Igel ab Bild 1 groß, Hook sofort lesbar, Schuss und Schadenszahlen ab Bild 1.

## Faktenprüfung
- Waldigel, normales Monster, friedlich (greift nicht von selbst an) → `MOBS.igel` (`tier:'normal'`, kein `ag`), Kampfkarte „🕊️ Friedlich, wehrt sich nur“ → live
- Dornen: verletzt dich, wenn du zuschlägst → `MOBS.igel.ab:'dorn'`, `ABIL.dorn`, `strike()` (Rückschaden 12 % des eigenen Schadens, mind. 1) → live
- Lebensraum Wald sowie Wiese & Feld → `MOBS.igel.hab:'wg'`, `HAB.w` „Wald“, `HAB.g` „Wiese & Feld“ → live
- Beute Fell mit Chance → `MOBS.igel.drops` `{i:'fell',c:.4}` → live
- Wanderer mit Schleuder → `CLASSES.wanderer` (`w:'Schleuder'`) → live
- Hook „Der Waldigel sticht zurück.“ → `ABIL.dorn` „Verletzt dich, wenn du zuschlägst.“, Rückschaden in `strike()` (`m.ab==='dorn'`) → live; Sprite = exportierte Spielgrafik `m_igel` (`sprites-export.js`)
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich)
- Keine Zahlen zu Leben/Schaden in Caption (Balancing kann sich ändern); im Bild nur die echten Spielwerte.

## Caption Instagram
Kreatur der Woche, Folge 1: der Waldigel. Wer zuschlägt, sticht sich.

Der Waldigel greift nie von selbst an. Er wehrt sich nur. Doch seine Dornen verletzen dich bei jedem Treffer, den du landest.

Du triffst ihn im Wald und auf Wiesen und Feldern. Mit etwas Glück lässt er ein Fell fallen.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Welche Kreatur soll nächste Woche dran sein?

#ruinwalk #pixelart #gpsgame #pixelrpg #indiedevde

## Hashtags
#ruinwalk #pixelart #gpsgame #pixelrpg #indiedevde

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Zu Beginn oben groß ein Pixel-Art-Igel mit braunen Stacheln und der Text „Kreatur der Woche #1. Der Waldigel sticht zurück.“ Darunter schießt eine Pixel-Art-Figur mit Kapuze und Schleuder auf einen kleinen Igel auf einer hellen Karte, rote Schadenszahlen steigen auf. Oben eine Infokarte: Waldigel, friedlich, Lebensraum Wald, Wiese und Feld, Dornen verletzen dich, wenn du zuschlägst. Nach dem zweiten Treffer erscheint „Waldigel besiegt! +1 Fell“. Zum Schluss das Logo und „Folge für Kreatur #2“.

## Notizen für Pascal
- Keine Freigabe nötig (Reel-Sperre erledigt). Ohne Musik.
