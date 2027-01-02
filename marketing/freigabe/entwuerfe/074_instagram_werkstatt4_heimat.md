---
id: 074
titel: Einzelbild – Werkstatt #4: Heimatgebiet und Schutzring
kanal: instagram
format: post
geplant_fuer: Di 05.01.2027, 17:35 (Serie Werkstatt)
status: entwurf
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/074_werkstatt4_heimat.jpg
bild_url:
veroeffentlicht_am:
link:
---

## Ziel
Bindung und Kommentare: vierte Folge der Serie „Werkstatt“ (`13_beitragsmix_serien.md`, Abschnitt 2). Auf `main` gibt es seit 19.12.2026 nur Doku-Änderungen (`git log origin/main`, letzter Commit `151eb44`), daher wie bei Werkstatt #3 eine live vorhandene Funktion aus Entwicklersicht, die im Feed nur am Rand vorkam (005 nannte „Rund um deine Heimat bleibt es ruhig“): das Heimatgebiet mit Schutzring. CTA: Frage A/B, passend zur Story 075.

## Faktenprüfung
Geprüft am 02.01.2027 gegen `origin/main:index.html` (Commit `151eb44`).
- Heimatgebiet wird beim ersten echten GPS-Signal gesetzt → `homeHTML`: „Dein Heimatgebiet wird beim ersten echten GPS-Signal gesetzt.“ → live
- Nur grobe Region, keine genaue Position → `homeHTML`: „Dein Heimatgebiet ist gesetzt (grobe Region, keine genaue Position).“; `setHome` speichert `posReg(lat,lon)` = nur Regionsnummern `{rx,ry}` plus Zeitpunkt; `REGION=12` Zellen, Kommentar „Gebiet = 12x12 Zellen (ca. 2 x 3 km)“ → live. Keine Aussage über sonstige Datenspeicherung getroffen.
- Daheim und im Gebiet nebenan Gebietsstufe 1, weiter weg stärkere Gegner → `effBand`: `min(worldBand, homeCap(regDist))`, `homeCap=d=>1+Math.floor(d/2)`, `regDist` = Chebyshev-Abstand; Code-Kommentar „Heimat und Nachbarn = Stufe 1“; Spieltext „Dort und in der Nähe sind die Gegner schwach, weiter weg wird es gefährlicher.“ → live. Keine Abstandszahl genannt.
- Verlegen nur alle 7 Tage und nur mit echtem GPS → `HOME_WAIT=7*864e5`, `homeMove` (`S.test` → „Nur mit echtem GPS möglich“), Spieltext „Nur einmal alle 7 Tage und nur mit echtem GPS“, Knopf „📍 Heimat hierher verlegen“ → live
- Beim Verlegen werden Gegner in der Nähe neu aufgebaut → `setHome`: `S.mh={};rebuildWorld()`, Spieltext „Beim Verlegen werden Gegner in der Nähe neu aufgebaut.“ → live
- Grafik: Vorlage `liste`, Hintergrund `assets/bg_login.jpg`, Logo, Motivdatei `marketing/grafiken/werkstatt4-motive.json`, angesehen 02.01.2027. Kein Screenshot, keine Karte, kein Ort, keine verborgene Klasse.
- Nicht erwähnt: Weltstufen-Formel, Abstand in Gebieten, Konto/Anmeldung, Termine, Feiertage.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Werkstatt, Folge 4: Warum es um dein Zuhause ruhig bleibt.

Beim ersten echten GPS-Signal setzt Ruin Walk dein Heimatgebiet. Gemerkt wird nur eine grobe Region, keine genaue Position.

Daheim und im Gebiet nebenan gilt Gebietsstufe 1, dort sind die Gegner schwach. Je weiter du dich entfernst, desto gefährlicher wird es.

Du bist umgezogen? Die Heimat lässt sich verlegen, einmal alle 7 Tage und nur mit echtem GPS. Die Gegner in der Nähe bauen sich dann neu auf.

Ruin Walk ist noch in Entwicklung. Wo ziehst du lieber los? A in der Nähe, B weit draußen.

#ruinwalk #devlogde #indiedevde #locationbasedgame #gpsrpg

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #devlogde #indiedevde #locationbasedgame #gpsrpg
(Pool Indie/Entwicklung + GPS, rotiert gegenüber Werkstatt #3: #locationbasedgame statt #indiegamedev/#standortspiel.)

## Alt-Text
Grafik vor einem dunklen, gemalten Wald mit Ruinen, oben das Logo von Ruin Walk. Text: „Werkstatt #4. Um dein Zuhause bleibt es ruhig.“ Darunter fünf Punkte mit grünem Haken: „Heimatgebiet beim ersten echten GPS-Signal“, „Nur grobe Region, keine genaue Position“, „Daheim und nebenan: Gebietsstufe 1“, „Weiter weg: stärkere Gegner“, „Verlegen: alle 7 Tage, nur mit echtem GPS“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Thema berührt den Standort. Die Aussage „grobe Region, keine genaue Position“ steht wörtlich im Spiel (`homeHTML`) und betrifft nur das Heimatgebiet. Fragen zu Daten/Datenschutz unter dem Beitrag gelten als heikel → werden nicht beantwortet, sondern gemeldet.
- Story 075 (Frage A/B) passt dazu.
