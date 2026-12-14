---
id: 038
titel: Reel – Gebietsboss #2 Sumpfsaurier (Giftwolke unterbrechen, Säurestrahl abwehren)
kanal: instagram
format: reel
geplant_fuer: Mo 14.12.2026, 17:35 (Reel-Tag Mo, Serie Gebietsboss, 13_beitragsmix_serien.md)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/038_reel_gebietsboss_sumpfsaurier.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/038_reel_gebietsboss_sumpfsaurier_vorschau.jpg
veroeffentlicht_am: 2026-12-14 17:38 MEZ (16:38:40 UTC, autonom, instagram-reel:17981958951156705)
link: https://www.instagram.com/reel/Dg75owgBmXu/
---

## Ziel
Reichweite bei Nicht-Followern (Reels als Hauptformat). Serie „Gebietsboss“ (#2 von 5), knüpft an das Sumpf-Karussell 033 an. Hook in der ersten Sekunde: Sumpfsaurier groß + Spieltext „Eine Giftwolke zieht auf.“ (4 Wörter), darunter läuft der Kampf mit Telegraph-Balken. CTA: Folgen (Schlusskarte „Folge für Teil 3“) und Frage in der Caption.

## Skript (14,4 s, 1080×1920, 30 fps, stille AAC-Spur)
| Zeit | Bild (echtes Spiel, Testmodus, Kartengrund ohne Kacheln) | Untertitel |
|---|---|---|
| 0,0–1,3 s | Hook-Tafel: Sprite Sumpfsaurier groß, Kicker „Gebietsboss #2“, „Eine Giftwolke zieht auf.“; darunter Paladin (Level 45) im Kampf, Telegraph „Giftwolke · Zauber → ⚡ Unterbrechen“ mit ablaufendem Balken, Schadenszahlen | – |
| 1,3–2,8 s | Störschlag wird getippt, „⚡ Störschlag sitzt!“, Unterbrechen ✅ | Ein Zauber. Jetzt: Unterbrechen! |
| 2,8–4,6 s | „Sumpfsaurier ist gelähmt“, Kampf geht weiter | Unterbrochen. Die Giftwolke misslingt. |
| 4,6–7,5 s | (Schnitt: Wartezeit bis zum zweiten Spezialangriff entfernt) Telegraph „Säurestrahl · Wucht → 🛡️ Abwehr“, Abwehr wird getippt, „Du gehst in Deckung“ | Säurestrahl ist Wucht. Jetzt: Abwehr! |
| 7,5–9,6 s | Abwehr ✅, Kampf | Abgewehrt. Der Kampf geht weiter. |
| 9,6–12,0 s | weiterer Kampf | Fünf Gebietsbosse, jeder mit eigener Mechanik. |
| 12,0–14,4 s | Schlusskarte: Logo, „Gebietsboss #2 · Folge für Teil 3 · Nächster Gebietsboss, neue Mechanik.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung (wiederholbar): `node marketing/grafiken/reels_aufnahme.js saurier`. Aufnahme aus dem committeten Stand (`git archive HEAD`), Testmodus-Startposition Augsburg, keine Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Zoom 19. Vorlauf (Saurier kommt heran, bis die Giftwolke angekündigt wird) und Wartezeit bis zum Säurestrahl herausgeschnitten; in der herausgeschnittenen Wartezeit Leben der Figur auf mind. 80 % gehalten (ersetzt im Schnitt einen Heiltrank). Startleben des Sauriers auf 9.200 gesetzt. Der Störschlag gelingt im Spiel nicht immer (Zufall, `reactDo`); für die Aufnahme ist der Zufall auf ein mögliches Ergebnis (Erfolg) festgelegt. Einzelbilder angesehen (13.12.2026, 0,0/0,5/1,5/2,6/3,6/4,4/5/6/7,5/9/11/13 s): Hook-Tafel ab Bild 1 sichtbar, keine verborgene Klasse, keine Karte mit Orten, keine Entwickler-Vorschau.

## Faktenprüfung
- Sumpfsaurier ist ein Gebietsboss im Lebensraum Sumpf & Wasser → `MOBS.sumpfsaurier` (`tier:'area'`, `hab:'s'`, `ab:'gift'`), `HAB.s` → live
- Gebietsbosse ab Gebietsstufe 4 → `BAND_MIN.area:4` → live
- Spezialangriffe: Giftwolke (Zauber, Ansage „Eine Giftwolke zieht auf“) und Säurestrahl (Wucht, Ansage „Der Saurier holt aus“), im Wechsel → `BFX.sumpfsaurier.a` (`k:'gift',t:'zauber'` / `t:'wucht'`), Auswahl `cfg.a[bf.i++%cfg.a.length]` → live
- Gegen Zauber hilft Unterbrechen, gegen Wucht Abwehr → `reactDo` („Gegen Zauber hilft Unterbrechen ⚡“ / „Gegen Wucht hilft Abwehr 🛡️“), Telegraph-Text in `bossUI` → live
- Unterbrochen: Angriff misslingt, Boss kurz gelähmt → `bossResolve` (`t.ok==='intr'` → „⚡ Unterbrochen! … misslingt“, `S.stun`) → live
- Störschlag kann danebengehen → `reactDo` (`Math.random()<ch`, Meldung „Der Störschlag geht daneben, versuch es noch einmal“) → live; deshalb in der Caption „wenn der Störschlag sitzt“, keine Prozentzahl
- Trifft die Giftwolke, wirst du vergiftet, jede weitere verstärkt das Gift, ein Trank entfernt es → `bossResolve` (`a.k==='gift'` → `bf.stack+1`, Meldung „Vergiftet (Stufe …). Ein Trank entfernt das Gift“) → live
- Abwehr senkt den Schaden → `bossResolve` (`t.ok==='guard'` → Schaden × Faktor < 1) → live
- Fünf Gebietsbosse, jeder mit eigener Mechanik → `MOBS` mit `tier:'area'` (urmammut, baumriese, sumpfsaurier, bergtroll, aschedrache), je eigener `BFX`-Eintrag → live
- Figur: Paladin = Pfadstufe 2 des Ritter-Pfads (`PATHS.ritter.st[1]`), sichtbar erlaubt; Fähigkeitenleiste ohne Fähigkeit der dritten Stufe; keine dritte Stufe in Bild oder Text → live
- Hook-Sprite: `marketing/grafiken/sprites/m_sumpfsaurier.png` (Export aus `sprites*.js`) → echte Spielgrafik
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich, `config.json` `spiel_oeffentlich: false`)
- Nicht erwähnt: verborgene Klassen, Mehrspieler, Dungeons, Weltboss, Termine, Links, Zahlen zu Leben/Schaden.

## Caption Instagram
Eine Giftwolke zieht auf. Gebietsboss, Folge 2: der Sumpfsaurier.

Der Sumpfsaurier wechselt zwischen zwei Spezialangriffen. Die Giftwolke ist ein Zauber: Unterbrich sie, wenn der Störschlag sitzt. Trifft sie, wirst du vergiftet, und jede weitere Wolke verstärkt das Gift. Ein Trank entfernt es wieder.

Der Säurestrahl ist Wucht. Dagegen hilft nur Abwehr.

Fünf Gebietsbosse gibt es, jeder mit eigener Mechanik. Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Unterbrechen oder lieber Tränke einpacken: Wie würdest du ihn angehen?

#ruinwalk #gpsrpg #pixelrpg #rpg #indiegame

## Hashtags
#ruinwalk #gpsrpg #pixelrpg #rpg #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen grauen Pixel-Art-Saurier mit grünen Stacheln und dem Text „Gebietsboss #2. Eine Giftwolke zieht auf.“ Darunter kämpft eine Figur in weißer Rüstung mit Schild auf einer hellen Karte gegen den Saurier mit Krone, rote Schadenszahlen steigen auf. Eine Warnung „Giftwolke, Zauber, Unterbrechen“ mit ablaufendem Balken erscheint, der Störschlag sitzt. Später „Säurestrahl, Wucht, Abwehr“, die Figur geht in Deckung. Untertitel erklären Unterbrechen, Abwehr und fünf Gebietsbosse. Zum Schluss das Logo und „Folge für Teil 3“.

## Notizen für Pascal
- Für Montag 14.12. vorbereitet, nicht veröffentlicht. Keine Musik (per API nicht wählbar).
