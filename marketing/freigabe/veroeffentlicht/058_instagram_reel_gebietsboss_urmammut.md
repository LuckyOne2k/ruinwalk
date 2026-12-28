---
id: 058
titel: Reel – Gebietsboss #4 Urmammut (Wucht abwehren, wird wütender)
kanal: instagram
format: reel
geplant_fuer: Mo 28.12.2026, 17:35 (Reel-Tag Mo, Serie Gebietsboss)
status: autonom
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/058_reel_gebietsboss_urmammut.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/058_reel_gebietsboss_urmammut_vorschau.jpg
veroeffentlicht_am: 2026-12-28 17:48 MEZ (16:48:33 UTC, autonom, instagram-reel:18132008897478947)
link: https://www.instagram.com/reel/Dhf949otQXR/
---

## Ziel
Reichweite bei Nicht-Followern (Reels als Hauptformat), Serie „Gebietsboss“ (#4). Löst die Schlusskarte von Reel 046 ein („Folge für Teil 4 · Nächster Gebietsboss, neue Mechanik“). Umsetzung der Wochenauswertung 21.12.2026: **10,8 s**, **Auflösung vor Sekunde 2** (Spielmeldung „🛡️ Abgewehrt!“ bei ca. 1,7 s), **Hook 5 Wörter** („Das Urmammut senkt die Stoßzähne.“, Spieltext `BFX.urmammut.a[0].h`). CTA: Folgen (Schlusskarte „Folge für Teil 5“) und Frage in der Caption.

## Neuaufnahme 28.12.2026 – kein Spielwert gesetzt
Vorgabe der Hauptsitzung (28.12.2026, bis Pascal anders entscheidet): Die erste Fassung (25.12.) hatte für einen Schnitt das Restleben des Mammuts und die Lebenspunkte der Figur per Aufnahme-Skript gesetzt. Diese Fassung ist **neu aufgenommen, ohne irgendeinen Spielwert zu setzen oder zu verändern**: kein Leben/Restleben des Mammuts, keine Lebenspunkte oder Energie der Figur, kein festgelegter Zufall. Der Kampf läuft vom ersten Schlag bis zum Ende ununterbrochen; gespielt wird nur über die Knöpfe des Spiels (Zuschlagen, 🛡️ Abwehr, Bollwerk, Heilige Hand, Heiltrank). Der eine Schnitt (nach „Abgewehrt“) überspringt nur echte Spielzeit, die Anzeigen danach (Mammut ca. 11.400/15.120, Figur ca. 250/783) sind die tatsächlich erspielten Werte. Einzige Vorbereitung wie bei allen Reels: Testmodus-Spielstand (Krieger Level 45, Pfad Ritter, Stufe 2 Paladin, 3 Heiltränke; Leben vom Spiel beim Laden auf das Maximum begrenzt) und Startposition neben dem Mammut (Testmodus). Szene `mammut` in `marketing/grafiken/reels_aufnahme.js` entsprechend umgebaut.

## Skript (10,8 s, 1080×1920, 30 fps, stille AAC-Spur; aufgenommen 28.12.2026 aus `origin/main`)
| Zeit | Bild (echtes Spiel, Live-Stand `origin/main`, Testmodus, Kartengrund ohne Kacheln) | Untertitel |
|---|---|---|
| 0,0–0,8 s | Hook-Tafel: Sprite Urmammut groß, Kicker „Gebietsboss #4“, „Das Urmammut senkt die Stoßzähne.“; darunter Warnung „Ansturm · Wucht → 🛡️ Abwehr“ mit ablaufendem Balken, Schläge, Schadenszahlen | – |
| 0,8–1,7 s | Kampfkarte Urmammut, Abwehr gedrückt (Haken an der Warnung) | Wucht. Jetzt: Abwehr! |
| 1,7–3,4 s | Meldung „🛡️ Abgewehrt! 🐘 Ansturm richtet nur 40 an“, danach Brüllen („Du bist benommen“) | Abgewehrt. Nur ein Bruchteil des Schadens. |
| 3,4–8,4 s | Schnitt (nur Zeitsprung): Kampf läuft weiter, Treffer des Mammuts, Lebenspunkte der Figur sinken sichtbar, Meldung „🐘 Das Urmammut wird wütender“, Heilige Hand heilt | Es wird schwächer … · Angeschlagen wird es wütender. Es greift öfter an. · Fünf Gebietsbosse, jeder mit eigener Mechanik. |
| 8,4–10,8 s | Schlusskarte: Logo, „Gebietsboss #4 · Folge für Teil 5 · Ein Gebietsboss fehlt noch.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung (wiederholbar, Kampfverlauf zufallsabhängig): `RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js mammut`. Testmodus-Startposition Augsburg, keine Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Zoom 19. Figur: Paladin (sichtbare zweite Stufe, wie Reel 010). Vier Aufnahmen am 28.12.2026, die vierte gewählt (Spielmeldungen „Abgewehrt“ und „wird wütender“ lesbar, Länge 10,8 s). Einzelbilder angesehen (28.12.2026, 0,0/0,5/1,0/1,4/1,8/2,2/2,6/3,0/3,4/3,8/4,3/4,8/5,3/5,8/6,3/6,8/7,3/7,8/8,3/9,5 s): Hook-Tafel mit großem Motiv ab Bild 1, keine verborgene Klasse, keine Karte mit Orten, keine Entwickler-Vorschau.

## Faktenprüfung
Geprüft am 25.12.2026, erneut am 28.12.2026 gegen `origin/main:index.html`.
- Urmammut ist ein Gebietsboss auf Wiese & Feld, ab Gebietsstufe 4 → `MOBS.urmammut` `tier:'area'`, `hab:'g'`; `BAND_MIN.area:4`; `HAB.g` „Wiese & Feld“; `TIERS.area.l` „👑 Gebietsboss“ → live
- Zwei Spezialangriffe, beide Wucht → `BFX.urmammut.a` (`{t:'wucht',n:'🐘 Ansturm',h:'Das Urmammut senkt die Stoßzähne'}` = Hook, zweiter Angriff `t:'wucht'`, `h:'Der Boden bebt'`) → live
- Ankündigung vor dem Angriff (Telegraph mit Balken) → `bossTick` `bf.tele={a,at:now+dur,dur}`, `bossUI` „Wucht → 🛡️ Abwehr“ → live
- Wucht → Abwehr, abgewehrt nur ein Bruchteil des Schadens → `reactDo` („Gegen Wucht hilft Abwehr 🛡️“), `bossResolve` `t.ok==='guard'` → Schaden × .15–.4 je Klasse, Meldung „🛡️ Abgewehrt! … richtet nur … an“ → live; im Text ohne Zahl
- Angeschlagen wird es wütender und greift öfter an → `bossTick` `k==='urmammut'` → „🐘 Das Urmammut wird wütender“ bei Phasenwechsel (`bPhase`: 75/50/25 %), Abstand `cfg.iv[ph]` = `[15,12,9,7]` s → wird kürzer → live
- Brüllen betäubt kurz → `MOBS.urmammut.ab:'bruell'`, `ABIL.bruell` „Betäubt dich gelegentlich für ein paar Sekunden.“, `monsterHit` `m.ab==='bruell'&&r.n%4===0` → live; im Video sichtbar, in der Caption ohne Zahl
- Im Video genutzte Spielaktionen: Bollwerk (`PATHS.ritter.st[0].sk`, 5 Treffer −70 %), Heilige Hand (`PATHS.ritter.st[1].sk`, heilt 40 %), Heiltrank (`usePotion`) → live; in der Caption nicht erwähnt
- Fünf Gebietsbosse, jeder mit eigener Mechanik → `MOBS` mit `tier:'area'`: baumriese, urmammut, sumpfsaurier, bergtroll, aschedrache; je eigener Eintrag in `BFX` und Phasenmeldung in `bossTick` → live. „Ein Gebietsboss fehlt noch“ = Uralter Baumriese (noch kein Reel), kein Termin.
- Figur: Paladin = `PATHS.ritter.st[1]` (zweite, sichtbare Stufe) → live; keine dritte Stufe, kein Name einer verborgenen Klasse
- Hook-Sprite: `marketing/grafiken/sprites/m_urmammut.png` (Export aus `sprites*.js`) → echte Spielgrafik
- Kein Feiertagsbezug, keine Termine, keine Zusagen. Nicht erwähnt: Zahlen zu Leben/Schaden/Chancen, Mehrspieler, Dungeons, Weltboss, Links.
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Das Urmammut senkt die Stoßzähne. Gebietsboss, Folge 4.

Das Urmammut kündigt jeden Spezialangriff an. Beide sind Wucht, und gegen Wucht hilft nur eins: Abwehr. Dann richtet der Angriff nur einen Bruchteil an.

Je angeschlagener es ist, desto wütender wird es und desto öfter greift es an. Sein Brüllen kann dich außerdem kurz betäuben.

Du findest es auf Wiesen und Feldern, ab Gebietsstufe 4. Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Ein Gebietsboss fehlt noch in der Serie. Weißt du, welcher?

#ruinwalk #gpsrpg #pixelrpg #rpggame #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #gpsrpg #pixelrpg #rpggame #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen braunen Pixel-Art-Mammut mit weißen Stoßzähnen und dem Text „Gebietsboss #4. Das Urmammut senkt die Stoßzähne.“ Darunter kämpft eine Figur in weiß-goldener Rüstung auf einer hellen Karte gegen das Mammut mit Krone, eine Warnung „Ansturm, Wucht, Abwehr“ läuft ab. Die Figur geht in Deckung, Meldung „Abgewehrt“. Nach einem Zeitsprung meldet das Spiel „Das Urmammut wird wütender“, die Lebenspunkte der Figur sinken, der Kampf geht weiter. Untertitel erklären Abwehr, Wut und fünf Gebietsbosse. Zum Schluss das Logo und „Folge für Teil 5“.

## Notizen für Pascal
- Für Montag 28.12. vorbereitet, nicht veröffentlicht. Keine Musik (per API nicht wählbar).
- Neuaufnahme 28.12.2026 ohne gesetzte Spielwerte (siehe Abschnitt oben). Die Frage, ob Zustandsänderungen per Aufnahme-Skript künftig erlaubt sind, ist noch offen (Pascal).
- Lebenspunkte der Figur sinken sichtbar (echter Kampf, inkl. Betäubung durch Brüllen, nicht geschönt).
