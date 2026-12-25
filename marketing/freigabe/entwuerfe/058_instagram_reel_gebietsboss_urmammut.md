---
id: 058
titel: Reel – Gebietsboss #4 Urmammut (Wucht abwehren, wird wütender)
kanal: instagram
format: reel
geplant_fuer: Mo 28.12.2026, 17:35 (Reel-Tag Mo, Serie Gebietsboss)
status: entwurf
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/058_reel_gebietsboss_urmammut.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/058_reel_gebietsboss_urmammut_vorschau.jpg
veroeffentlicht_am:
link:
---

## Ziel
Reichweite bei Nicht-Followern (Reels als Hauptformat), Serie „Gebietsboss“ (#4). Löst die Schlusskarte von Reel 046 ein („Folge für Teil 4 · Nächster Gebietsboss, neue Mechanik“). Umsetzung der Wochenauswertung 21.12.2026: **10,3 s**, **Auflösung vor Sekunde 2** (Spielmeldung „🛡️ Abgewehrt!“ bei ca. 1,6 s), **Hook 3 Wörter** („Der Boden bebt.“, Spieltext `BFX.urmammut.a[1].h`). CTA: Folgen (Schlusskarte „Folge für Teil 5“) und Frage in der Caption.

## Skript (10,3 s, 1080×1920, 30 fps, stille AAC-Spur; aufgenommen 25.12.2026 aus `origin/main`)
| Zeit | Bild (echtes Spiel, Live-Stand `origin/main`, Testmodus, Kartengrund ohne Kacheln) | Untertitel |
|---|---|---|
| 0,0–0,5 s | Hook-Tafel: Sprite Urmammut groß, Kicker „Gebietsboss #4“, „Der Boden bebt.“; darunter Warnung „Wucht → 🛡️ Abwehr“ mit ablaufendem Balken, Schläge, Schadenszahlen | – |
| 0,5–1,5 s | Kampfkarte Urmammut, Abwehr gedrückt („Du gehst in Deckung“, Haken an der Warnung) | Wucht. Jetzt: Abwehr! |
| 1,5–3,5 s | Meldung „🛡️ Abgewehrt! … richtet nur 26 an“, danach ein normaler Treffer mit Brüllen („betäubt“, „Du bist benommen“) | Abgewehrt. Nur ein Bruchteil des Schadens. |
| 3,5–7,9 s | Schnitt: Urmammut knapp über 75 % Leben, Schläge bis zur Meldung „🐘 Das Urmammut wird wütender“, Kampf läuft weiter, Lebenspunkte der Figur sinken sichtbar | (kurz „Es wird schwächer …“) Angeschlagen wird es wütender. Es greift öfter an. · Fünf Gebietsbosse, jeder mit eigener Mechanik. |
| 7,9–10,3 s | Schlusskarte: Logo, „Gebietsboss #4 · Folge für Teil 5 · Ein Gebietsboss fehlt noch.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung (wiederholbar): `RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js mammut` (Szene neu am 25.12.2026). Testmodus-Startposition Augsburg, keine Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Zoom 19. Figur: Krieger Level 45, Pfad Ritter, Stufe 2 Paladin (sichtbare Stufe, wie Reel 010). Leben des Mammuts im Vorlauf über 75 % gehalten, nach dem Schnitt knapp darüber gesetzt, damit „wird wütender“ im Bild kommt; Ansturm (erster Angriff) im Vorlauf, Wartezeiten herausgeschnitten; Lebenspunkte der Figur im Vorlauf aufgefüllt. Einzelbilder angesehen (25.12.2026, 0,1/0,6/1,0/1,3/1,6/1,9/2,4/3,5/5,0/6,5/8,0/9,8 s): Hook-Tafel ab Bild 1, keine verborgene Klasse, keine Karte mit Orten, keine Entwickler-Vorschau.

## Faktenprüfung
Geprüft am 25.12.2026 gegen `origin/main:index.html`.
- Urmammut ist ein Gebietsboss auf Wiese & Feld, ab Gebietsstufe 4 → `MOBS.urmammut` `tier:'area'`, `hab:'g'`; `BAND_MIN.area:4`; `HAB.g` „Wiese & Feld“; `TIERS.area.l` „👑 Gebietsboss“ → live
- Zwei Spezialangriffe, beide Wucht → `BFX.urmammut.a` (`{t:'wucht',n:'🐘 Ansturm',h:'Das Urmammut senkt die Stoßzähne'}`, zweiter Angriff `t:'wucht'`, `h:'Der Boden bebt'`) → live
- Ankündigung vor dem Angriff (Telegraph mit Balken) → `bossTick` `bf.tele={a,at:now+dur,dur}`, `bossUI` „Wucht → 🛡️ Abwehr“ → live
- Wucht → Abwehr, abgewehrt nur ein Bruchteil des Schadens → `reactDo` („Gegen Wucht hilft Abwehr 🛡️“), `bossResolve` `t.ok==='guard'` → Schaden × .15–.4 je Klasse, Meldung „🛡️ Abgewehrt! … richtet nur … an“ → live; im Text ohne Zahl
- Angeschlagen wird es wütender und greift öfter an → `bossTick` `k==='urmammut'` → „🐘 Das Urmammut wird wütender“ bei Phasenwechsel (`bPhase`: 75/50/25 %), Abstand `cfg.iv[ph]` = `[15,12,9,7]` s → wird kürzer → live
- Brüllen betäubt kurz → `MOBS.urmammut.ab:'bruell'`, `ABIL.bruell` „Betäubt dich gelegentlich für ein paar Sekunden.“, `monsterHit` `m.ab==='bruell'&&r.n%4===0` → live; im Video sichtbar, in der Caption ohne Zahl
- Fünf Gebietsbosse, jeder mit eigener Mechanik → `MOBS` mit `tier:'area'`: baumriese, urmammut, sumpfsaurier, bergtroll, aschedrache; je eigener Eintrag in `BFX` und Phasenmeldung in `bossTick` → live. „Ein Gebietsboss fehlt noch“ = Uralter Baumriese (noch kein Reel), kein Termin.
- Figur: Paladin = `PATHS.ritter.st[1]` (zweite, sichtbare Stufe) → live; keine dritte Stufe, kein Name einer verborgenen Klasse
- Hook-Sprite: `marketing/grafiken/sprites/m_urmammut.png` (Export aus `sprites*.js`) → echte Spielgrafik
- Kein Feiertagsbezug, keine Termine, keine Zusagen. Nicht erwähnt: Zahlen zu Leben/Schaden/Chancen, Mehrspieler, Dungeons, Weltboss, Links.
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Der Boden bebt. Gebietsboss, Folge 4: das Urmammut.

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
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen braunen Pixel-Art-Mammut mit weißen Stoßzähnen und dem Text „Gebietsboss #4. Der Boden bebt.“ Darunter kämpft eine Figur in weiß-goldener Rüstung auf einer hellen Karte gegen das Mammut mit Krone, eine Warnung „Wucht, Abwehr“ läuft ab. Die Figur geht in Deckung, Meldung „Abgewehrt“. Später meldet das Spiel „Das Urmammut wird wütender“, der Kampf geht weiter. Untertitel erklären Abwehr, Wut und fünf Gebietsbosse. Zum Schluss das Logo und „Folge für Teil 5“.

## Notizen für Pascal
- Für Montag 28.12. vorbereitet, nicht veröffentlicht. Keine Musik (per API nicht wählbar).
- Im Bild erscheint der Spielname des zweiten Angriffs aus der Warnanzeige (Ausnahme in `geheim.js`, BFX Urmammut). In Caption und Untertiteln steht nur der Spieltext „Der Boden bebt“.
- Lebenspunkte der Figur sinken sichtbar (echter Kampf, inkl. Betäubung durch Brüllen, nicht geschönt).
