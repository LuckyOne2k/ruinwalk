---
id: 072
titel: Reel – Gebietsboss #5 Uralter Baumriese (Wurzeln unterbrechen, Sprösslinge besiegen)
kanal: instagram
format: reel
geplant_fuer: Mo 04.01.2027, 17:35 (Reel-Tag Mo, Serie Gebietsboss; Levelaufstieg pausiert)
status: entwurf
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/072_reel_gebietsboss_baumriese.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/072_reel_gebietsboss_baumriese_vorschau.jpg
veroeffentlicht_am:
link:
---

## Ziel
Reichweite bei Nicht-Followern (Reels als Hauptformat), Serie „Gebietsboss“ (#5, letzter der fünf). Löst die Schlusskarte von Reel 058 ein („Folge für Teil 5 · Ein Gebietsboss fehlt noch“). Montag im Wechsel Gebietsboss/Levelaufstieg; Levelaufstieg-Reels pausieren, bis Pascal über vorbelegte Erfahrung/Prüfungsfortschritt entscheidet. Aufbau wie 058: Hook 5 Wörter (Spieltext `BFX.baumriese.a[0].h`), Auflösung „Unterbrochen!“ vor Sekunde 2, 13,6 s. CTA: Folgen (Schlusskarte) und Frage in der Caption.

## Nur echte Kämpfe – kein Spielwert gesetzt (Regel Pascal 28.12.2026)
Das Aufnahme-Skript setzt oder verändert **keinen Spielwert**: kein Leben/Restleben des Riesen, keine Lebenspunkte oder Energie der Figur, kein festgelegter Zufall (auch der Störschlag würfelt echt; ginge er daneben, klickt das Skript wie ein Spieler erneut). Gespielt wird nur über die Spielknöpfe (Zuschlagen, ⚡ Stören, Bollwerk, Heilige Hand, Heiltrank). Der eine Schnitt (nach „Unterbrochen“) überspringt nur echte Spielzeit; die Anzeigen danach (Riese ca. 8.200/10.780, Figur ca. 610/783) sind tatsächlich erspielt. Einzige Vorbereitung wie bei 058: Testmodus-Spielstand (Krieger Level 45, Pfad Ritter, Stufe 2 Paladin, 3 Heiltränke; Leben vom Spiel beim Laden auf das Maximum begrenzt) und Startposition neben dem Riesen (Testmodus). Szene `riese` in `marketing/grafiken/reels_aufnahme.js`.

## Skript (13,6 s, 1080×1920, 30 fps, stille AAC-Spur; aufgenommen 01.01.2027 aus `origin/main`)
| Zeit | Bild (echtes Spiel, Live-Stand `origin/main`, Testmodus, Kartengrund ohne Kacheln) | Untertitel |
|---|---|---|
| 0,0–1,0 s | Hook-Tafel: Sprite Uralter Baumriese groß, Kicker „Gebietsboss #5“, „Wurzeln brechen aus dem Boden.“; darunter Warnung „Wurzeln · Zauber → ⚡ Unterbrechen“ mit ablaufendem Balken, Schläge, Schadenszahlen | – |
| 1,0–1,9 s | Kampfkarte Uralter Baumriese, Stören gedrückt, Meldung „⚡ Störschlag sitzt!“, Haken an der Warnung | Zauber. Jetzt: Unterbrechen! |
| 1,9–3,4 s | Meldung „⚡ Unterbrochen! Wurzeln misslingt“, Riese kurz gelähmt | Unterbrochen. Die Wurzeln bleiben im Boden. |
| 3,4–11,2 s | Schnitt (nur Zeitsprung): Kampf läuft weiter, Meldung „🌱 Sprösslinge wachsen! Besiege sie, sonst heilen sie den Riesen“, Anzeige „Sprösslinge: 3“, Treffer → „Spross besiegt (2/1/0 übrig)“, zweite Wurzeln-Ankündigung wird wieder unterbrochen | Er wird schwächer … · Sprösslinge heilen ihn. Erst sie besiegen! · Fünf Gebietsbosse, jeder mit eigener Mechanik. |
| 11,2–13,6 s | Schlusskarte: Logo, „Gebietsboss #5 · Folge für mehr · Fünf Gebietsbosse. Alle gezeigt.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung (wiederholbar, Kampfverlauf zufallsabhängig): `RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js riese`. Testmodus-Startposition Augsburg, keine Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Zoom 19. Figur: Paladin (sichtbare zweite Stufe, wie 010/058). Zwei Aufnahmen am 01.01.2027; die erste verworfen (Skript klickte nach gelungenem Störschlag erneut → Spielmeldung „Du hast schon reagiert“ im Bild), Skript korrigiert, zweite gewählt. Einzelbilder angesehen (01.01.2027, 0,1/0,6/1,2/2,0/2,8/3,6/4,4/5,2/6,0/6,8/7,6/8,4/9,2/10,0/10,8/11,6/12,5/13,3 s): Hook-Tafel mit großem Motiv ab Bild 1, keine verborgene Klasse, keine Karte mit Orten, keine Entwickler-Vorschau, keine Testmodus-Anzeige.

## Faktenprüfung
Geprüft am 01.01.2027 gegen `origin/main:index.html` (Stand `151eb44`).
- Uralter Baumriese ist ein Gebietsboss im Wald, ab Gebietsstufe 4 → `MOBS.baumriese` `tier:'area'`, `hab:'w'`, `n:'Uralter Baumriese'`; `BAND_MIN.area:4`; `HAB.w` „Wald“; `TIERS.area.l` „👑 Gebietsboss“ → live
- Spezialangriff Wurzeln ist ein Zauber, Ankündigung „Wurzeln brechen aus dem Boden“ = Hook → `BFX.baumriese.a` `{k:'wurzeln',t:'zauber',n:'🌿 Wurzeln',h:'Wurzeln brechen aus dem Boden'}`; Telegraph `bossUI` „Zauber → ⚡ Unterbrechen“ → live
- Zauber → Unterbrechen, gelingt nicht immer → `reactDo` (`a.t!=='zauber'` → „Gegen Wucht hilft Abwehr“; Chance `ch`, sonst „Der Störschlag geht daneben, versuch es noch einmal“); `bossResolve` `t.ok==='intr'` → „⚡ Unterbrochen! … misslingt“, Riese kurz gelähmt (`S.stun`) → live; im Text ohne Zahl
- Nicht unterbrochen → du hängst in den Wurzeln fest → `bossResolve` `a.k==='wurzeln'` → `myStun=Date.now()+3500`, „🌿 Du hängst in den Wurzeln fest“ → live; im Text ohne Zahl
- Angeschlagen wachsen Sprösslinge, die ihn heilen; jeder Treffer besiegt einen → `bossTick` `k==='baumriese'` bei Phasenwechsel (`bPhase` 75 %): `bf.adds=3`, „🌱 Sprösslinge wachsen! Besiege sie, sonst heilen sie den Riesen“, Heilung alle 4 s solange `bf.adds>0`; `strike`: `bf0.adds--`, „🌱 Spross besiegt (… übrig)“ → live
- Regeneration (heilt sich selbst) → `MOBS.baumriese.ab:'heil'`, `ABIL.heil` „Heilt sich im Kampf selbst.“ → live; in der Caption nur „heilt sich“
- Im Video genutzte Spielaktionen: Bollwerk (`PATHS.ritter.st[0].sk`), Heilige Hand (`PATHS.ritter.st[1].sk`), Heiltrank, Stören (`#react [data-a=intr]`) → live; in der Caption nicht erwähnt
- Fünf Gebietsbosse, jeder mit eigener Mechanik → `MOBS` mit `tier:'area'`: baumriese, urmammut, sumpfsaurier, bergtroll, aschedrache; je eigener Eintrag in `BFX` und Phasenmeldung in `bossTick` → live; alle fünf hatten jetzt ein Reel (010, 038, 046, 058, 072)
- Figur: Paladin = `PATHS.ritter.st[1]` (zweite, sichtbare Stufe) → live; keine dritte Stufe, kein Name einer verborgenen Klasse
- Hook-Sprite: `marketing/grafiken/sprites/m_baumriese.png` (Export aus `sprites*.js`) → echte Spielgrafik
- Kein Feiertagsbezug, keine Termine, keine Zusagen. Nicht erwähnt: Zahlen zu Leben/Schaden/Chancen, Mehrspieler, Dungeons, Weltboss, Links.
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Wurzeln brechen aus dem Boden. Gebietsboss, Folge 5.

Der Uralte Baumriese kündigt seinen Zauber an. Gegen Zauber hilft nur eins: Unterbrechen. Klappt es nicht, hängst du in den Wurzeln fest.

Ist er angeschlagen, wachsen Sprösslinge um ihn herum. Solange sie stehen, heilen sie den Riesen. Also erst die Sprösslinge, dann der Riese.

Du findest ihn im Wald, ab Gebietsstufe 4. Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Damit hast du alle fünf Gebietsbosse gesehen. Welcher war für dich der gefährlichste?

#ruinwalk #gpsrpg #pixelrpg #rpggame #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #gpsrpg #pixelrpg #rpggame #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen Pixel-Art-Baumriesen mit grüner Krone und gelben Augen und dem Text „Gebietsboss #5. Wurzeln brechen aus dem Boden.“ Darunter kämpft eine Figur in weiß-goldener Rüstung auf einer hellen Karte gegen den Baumriesen mit Krone, eine Warnung „Wurzeln, Zauber, Unterbrechen“ läuft ab. Die Figur stört, Meldung „Unterbrochen! Wurzeln misslingt“. Nach einem Zeitsprung meldet das Spiel „Sprösslinge wachsen“, die Figur besiegt drei Sprösslinge. Untertitel erklären Unterbrechen, Sprösslinge und fünf Gebietsbosse. Zum Schluss das Logo und „Folge für mehr“.

## Notizen für Pascal
- Kein Spielwert gesetzt (siehe Abschnitt oben); der Kampf ist echt und zufallsabhängig.
- Reels ohne Musik (Musik nur, wenn du selbst in der App postest). Alt-Text wird bei Reels nicht per API übertragen.
- Nach diesem Reel ist die Serie „Gebietsboss“ komplett. Vorschlag für die Montage danach: Wechsel auf „Aus Ast und Stein“ bzw. Kreatur-Reels, solange Levelaufstieg pausiert.
