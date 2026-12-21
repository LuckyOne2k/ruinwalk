---
id: 046
titel: Reel – Gebietsboss #3 Aschedrache (Feuerodem unterbrechen, Flugphase, Schwanzschlag abwehren)
kanal: instagram
format: reel
geplant_fuer: Mo 21.12.2026, 17:35 (Reel-Tag Mo, Serie Gebietsboss im Wechsel mit Levelaufstieg)
status: autonom
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/046_reel_gebietsboss_aschedrache.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/046_reel_gebietsboss_aschedrache_vorschau.jpg
veroeffentlicht_am: 2026-12-21T16:37:37Z (17:37 Berlin)
link: https://www.instagram.com/reel/DhN7FgVBP2M/ (instagram-reel:18348552811259609)
---

## Ziel
Reichweite bei Nicht-Followern (Reels als Hauptformat), Serie „Gebietsboss“ (#3). Löst die Schlusskarte von Reel 038 ein („Folge für Teil 3 · Nächster Gebietsboss, neue Mechanik“). Neue sichtbare Mechanik: Flugphase, in der nur Fernkämpfer treffen. Hook in der ersten Sekunde: Drache groß + Spieltext „Der Drache holt tief Luft.“ (5 Wörter). CTA: Folgen (Schlusskarte „Folge für Teil 4“) und Frage in der Caption.

## Skript (16,8 s, 1080×1920, 30 fps, stille AAC-Spur)
| Zeit | Bild (echtes Spiel, Testmodus, Kartengrund ohne Kacheln) | Untertitel |
|---|---|---|
| 0,0–1,3 s | Hook-Tafel: Sprite Aschedrache groß, Kicker „Gebietsboss #3“, „Der Drache holt tief Luft.“; darunter Warnung „🔥 Feuerodem · Zauber → ⚡ Unterbrechen“, Pfeile fliegen, Schadenszahlen | – |
| 1,3–3,2 s | Kampfkarte Aschedrache, Störschlag | Feuerodem ist ein Zauber. Jetzt: Unterbrechen! |
| 3,2–4,9 s | „⚡ Unterbrochen!“, kritischer Treffer | Unterbrochen. Kein Feuer diesmal. |
| 4,9–8,3 s | Schnitt: Drache bei unter 75 % Leben, Meldung „🐲 Der Drache steigt auf! Nur Fernkämpfer treffen ihn“, Anzeige „Flugphase: nur Fernkämpfer treffen“, Pfeile treffen weiter | (kurz „Er wird schwächer …“) Er steigt auf. Nur Fernkampf trifft ihn jetzt. |
| 8,3–11,2 s | Schnitt: Warnung „🐉 Schwanzschlag · Wucht → 🛡️ Abwehr“, Abwehr gedrückt | Schwanzschlag ist Wucht. Jetzt: Abwehr! |
| 11,2–14,4 s | „Abgewehrt“, Kampf läuft weiter | Abgewehrt. Der Kampf geht weiter. · Fünf Gebietsbosse, jeder mit eigener Mechanik. |
| 14,4–16,8 s | Schlusskarte: Logo, „Gebietsboss #3 · Folge für Teil 4 · Nächster Gebietsboss, neue Mechanik.“, Badge „In Entwicklung · echte Spielgrafik“ | – |

Herstellung (wiederholbar): `node marketing/grafiken/reels_aufnahme.js drache` (Szene neu am 20.12.2026). Aufnahme aus dem committeten Stand (`git archive HEAD`), Testmodus-Startposition Augsburg, keine Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Zoom 19. Figur: Bogenschütze Level 45, Pfad Scharfschütze, Stufe 2 Meisterschütze (sichtbare Stufe, Reichweite 90). Leben des Drachen im Vorlauf über 75 % gehalten, nach dem ersten Schnitt knapp darüber gesetzt, damit die Flugphase im Bild beginnt; Wartezeiten zwischen Spezialangriffen herausgeschnitten; Störschlag-Zufall auf ein mögliches Ergebnis (Erfolg) festgelegt. Einzelbilder angesehen (20.12.2026, 0,0/0,5/1,5 … 14,5/15,8 s): Hook-Tafel ab Bild 1, keine verborgene Klasse, keine Karte mit Orten, keine Entwickler-Vorschau.

## Faktenprüfung
- Aschedrache ist ein Gebietsboss in Ruinen & Siedlung, ab Gebietsstufe 4 → `MOBS.aschedrache` `tier:'area'`, `hab:'r'`; `BAND_MIN.area:4`; `TIERS.area.l` „👑 Gebietsboss“ → live (auch auf `origin/main` geprüft 20.12.2026)
- Zwei Spezialangriffe im Wechsel: Feuerodem = Zauber, Schwanzschlag = Wucht → `BFX.aschedrache.a` (`{k:'feuer',t:'zauber',n:'🔥 Feuerodem',h:'Der Drache holt tief Luft'}`, `{t:'wucht',n:'🐉 Schwanzschlag',h:'Der Drache schwingt den Schwanz'}`), Reihenfolge `cfg.a[bf.i++%cfg.a.length]` → live
- Zauber → Unterbrechen, Wucht → Abwehr → `reactDo` („Gegen Zauber hilft Unterbrechen ⚡“, „Gegen Wucht hilft Abwehr 🛡️“); Unterbrechen gelingt nicht immer (Chance je Klasse) → im Text „Unterbrich ihn“ ohne Zahl → live
- Trifft der Feuerodem, brennst du → `bossResolve` `a.k==='feuer'` → `psn={k:'feuer',…}`, Meldung „🔥 Du brennst“ → live
- Flugphase: Drache steigt auf, nur Fernkämpfer treffen → `bossTick` `k==='aschedrache'&&ph%2===1` → `bf.fly=now+12000`, Meldung „🐲 Der Drache steigt auf! Nur Fernkämpfer treffen ihn“; `strike` blockt bei `C.range<45` → live
- Fünf Gebietsbosse, jeder mit eigener Mechanik → `MOBS` mit `tier:'area'`: baumriese, urmammut, sumpfsaurier, bergtroll, aschedrache; je eigener Eintrag in `BFX` und Phasenmeldung in `bossTick` → live
- Figur: Meisterschütze = `PATHS.scharf.st[1]` (zweite, sichtbare Stufe, Reichweite 90) → live; keine dritte Stufe, kein Name einer verborgenen Klasse
- Hook-Sprite: `marketing/grafiken/sprites/m_aschedrache.png` (Export aus `sprites*.js`) → echte Spielgrafik
- Ruin Walk insgesamt → in Entwicklung (nicht öffentlich, `config.json` `spiel_oeffentlich: false`)
- Nicht erwähnt: Zahlen zu Leben/Schaden/Chancen, Mehrspieler, Dungeons, Weltboss, Termine, Links.

## Caption Instagram
Der Drache holt tief Luft. Gebietsboss, Folge 3: der Aschedrache.

Der Aschedrache wechselt zwischen zwei Spezialangriffen. Der Feuerodem ist ein Zauber: Unterbrich ihn, sonst brennst du. Der Schwanzschlag ist Wucht, dagegen hilft nur Abwehr.

Wird er schwächer, steigt er auf. Dann treffen ihn nur noch Fernkämpfer.

Du findest ihn zwischen Ruinen und Siedlungen, ab Gebietsstufe 4. Fünf Gebietsbosse gibt es, jeder mit eigener Mechanik. Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Bogen, Zauberstab oder Schwert: Womit würdest du ihn angehen?

#ruinwalk #gpsrpg #pixelrpg #rpggame #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #gpsrpg #pixelrpg #rpggame #indiegame

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einem großen roten Pixel-Art-Drachen und dem Text „Gebietsboss #3. Der Drache holt tief Luft.“ Darunter kämpft eine Figur mit Bogen in grünem Kapuzenumhang auf einer hellen Karte gegen den Drachen mit Krone, Schadenszahlen steigen auf. Eine Warnung „Feuerodem, Zauber, Unterbrechen“ erscheint, der Störschlag sitzt. Dann steigt der Drache auf, Hinweis „Flugphase: nur Fernkämpfer treffen“. Später „Schwanzschlag, Wucht, Abwehr“, die Figur geht in Deckung. Untertitel erklären Unterbrechen, Flugphase, Abwehr und fünf Gebietsbosse. Zum Schluss das Logo und „Folge für Teil 4“.

## Notizen für Pascal
- Für Montag 21.12. vorbereitet, nicht veröffentlicht. Keine Musik (per API nicht wählbar).
- Lebenspunkte der Figur sinken gegen Ende sichtbar (echter Kampf, nicht geschönt).
