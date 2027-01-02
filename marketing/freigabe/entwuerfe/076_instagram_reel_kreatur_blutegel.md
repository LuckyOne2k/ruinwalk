---
id: 076
titel: Reel – Kreatur der Woche #4: Blutegel
kanal: instagram
format: reel
geplant_fuer: Mi 06.01.2027, 17:35 (Reel-Tag Mi, Serie Kreatur der Woche)
status: entwurf
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/076_reel_kreatur_blutegel.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/076_reel_kreatur_blutegel_vorschau.jpg
veroeffentlicht_am:
link:
---

## Ziel
Reichweite bei Nicht-Followern, Serie „Kreatur der Woche“ (#4, Abschnitt 2 in `13_beitragsmix_serien.md`). Erste Kreatur aus dem Lebensraum Sumpf & Wasser in dieser Serie (#1 Waldigel Wald/Wiese, #2 Goblin Fels/Ruinen, #3 Riesenkäfer Wald/Wiese). Hook 5 Wörter ab Bild 1, Auflösung („Aussaugen“) bei ca. 1,2 s, 12,3 s lang. CTA: Frage in der Caption, Folgen-Hinweis auf der Schlusskarte.

## Faktenprüfung
Geprüft am 02.01.2027 gegen `origin/main:index.html` (Commit `151eb44`); Aufnahme aus demselben Stand (`RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js egel`).
- Blutegel, normales Monster, aggressiv → `MOBS.blutegel` `n:'Blutegel'`, `tier:'normal'`, `ag:1`; Kampfkarte im Video „Verhalten: Aggressiv“ → live
- Lebensraum Sumpf & Wasser → `MOBS.blutegel.hab:'s'`, Lebensraum-Tabelle `s:{n:'Sumpf & Wasser'}`; Kampfkarte „Lebensraum: Sumpf & Wasser“ → live
- Fähigkeit Aussaugen: heilt sich, wenn er dich trifft → `MOBS.blutegel.ab:'saug'`, Beschreibung `saug:['🩸','Aussaugen','Heilt sich mit deinem Blut.']`, `monsterHit`: `m.ab==='saug'` → Egel heilt sich um die Hälfte des Treffers, Meldung „🩸 saugt N“ → live. Im Video sichtbar: Meldungen „Blutegel trifft dich: -4 · 🩸 saugt 2“, Lebensanzeige des Egels steigt (13 → 15 → 18). Keine Zahlen in Caption/Untertiteln.
- Beute Schuppenhaut mit etwas Glück → `MOBS.blutegel.drops:[{i:'haut',…,c:.4}]`, `ITEMS.haut.n:'Schuppenhaut'`; im Video Meldung „Blutegel besiegt! +1 Schuppenhaut, 5“ → live. Caption sagt „mit etwas Glück“ (40 %).
- **Kein Spielwert gesetzt (Regel „Nur echte Kämpfe“, Pascal 28.12.2026):** kein Leben des Egels, keine Lebenspunkte/Energie der Figur, kein festgelegter Zufall (`T.rand` nicht benutzt). Gespielt nur über Spielknöpfe (Schleuder abfeuern, ⓘ) und Warten. Vorbereitung nur Testmodus-Spielstand (Wanderer Level 3, `seed` wie Reel 061) und Startposition neben einem vorhandenen Blutegel (`T.place`). Ein Schnitt hätte nur echte Wartezeit übersprungen (hier nicht nötig). Erste Aufnahme am 02.01.2027 ohne Schuppenhaut → verworfen und neu aufgenommen (zweite Aufnahme: Schuppenhaut gefallen), nichts nachgeholfen.
- Video: echte Spielgrafik, Testmodus ohne Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Figur Wanderer Level 3 (keine Klasse, keine Pfadstufe, keine verborgene Klasse, keine Entwickler-Vorschau). Hook-Tafel mit echtem Sprite `marketing/grafiken/sprites/m_blutegel.png`.
- Einzelbilder 0,0/0,3/0,7/1,1/1,6/2,3/3,2/4,2/5,3/6,3/7,2/8,0/8,8/9,5/10,4/11,8 s am 02.01.2027 angesehen: Hook-Tafel „Der Blutegel trinkt dein Blut.“ ab Bild 1, Treffer „-15“, Untertitel „Aussaugen: Er heilt sich an dir.“ bei 1,1 s, Meldungen „trifft dich · saugt 2/3“, Kampfkarte mit Verhalten, Lebensraum, Aussaugen, Untertitel „Lebt in Sumpf und Wasser.“, „Beute: mit Glück Schuppenhaut.“, Sieg mit „+1 Schuppenhaut“, Schlusskarte „Folge für Kreatur #5“. Technisch: H.264 1080×1920, 30 fps, stille AAC-Spur, 1,00 MB, 12,3 s.
- Ruin Walk insgesamt → in Entwicklung (Schlusskarte „In Entwicklung · echte Spielgrafik“, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Kreatur der Woche, Folge 4: Blutegel. Jeder Treffer, den er landet, heilt ihn.

Der Blutegel lebt in Sumpf und Wasser und greift von selbst an. Seine Fähigkeit heißt Aussaugen: Trifft er dich, holt er sich einen Teil davon als Leben zurück.

Lass ihn also nicht lange an dir hängen. Wer ihn besiegt, bekommt mit etwas Glück eine Schuppenhaut.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Welche Kreatur soll nächste Woche dran sein?

#ruinwalk #gpsrpg #pixelartgame #indiegamedev #standortspiel

## Hashtags
#ruinwalk #gpsrpg #pixelartgame #indiegamedev #standortspiel
(Pools GPS/Draußen, RPG, Indie nach `09_hashtags_keywords.md`; rotiert gegenüber 068.)

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen roten Pixel-Art-Blutegel und dem Text „Kreatur der Woche #4. Der Blutegel trinkt dein Blut.“ Darunter eine Figur mit Kapuze auf einer hellen Karte, daneben der Blutegel. Treffer „-15“. Untertitel „Aussaugen: Er heilt sich an dir.“ Meldungen „Blutegel trifft dich: -4, saugt 2“, die Lebensanzeige des Egels steigt wieder. Eine Kampfkarte zeigt „Aggressiv“, „Lebensraum: Sumpf & Wasser“ und „Aussaugen: Heilt sich mit deinem Blut.“ Untertitel „Lebt in Sumpf und Wasser.“ und „Beute: mit Glück Schuppenhaut.“ Meldung „Blutegel besiegt! +1 Schuppenhaut“. Zum Schluss das Logo und „Folge für Kreatur #5“.

## Notizen für Pascal
- Keine Musik (per API nicht wählbar). Szene `egel` in `marketing/grafiken/reels_aufnahme.js` ergänzt (ohne Spielwerte, nach Vorlage `kaefer`).
- Story 077 („Neu im Feed“) gehört dazu.
