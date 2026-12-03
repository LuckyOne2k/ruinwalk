---
id: 018
titel: Einzelbild – Aus Ast und Stein: die Holzfälleraxt (Do)
kanal: instagram
format: post
geplant_fuer: 2026-12-03 (Do, Rhythmus „Einzelbild“), Feed 17:35
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/018_herstellen_axt.jpg
bild_url:
veroeffentlicht_am: 2026-12-03 17:36 MEZ (16:36:55 UTC, autonom, instagram:17976303204192349)
link: https://www.instagram.com/p/DgfkvJ8mEEK/
---

## Ziel
Speicherungen und Kommentare: zeigen, dass Rohstoffe am Weg zu Werkzeug werden und Werkzeug neue Rohstoffe öffnet. Ersatz für den Donnerstag, solange die Reels 011/012 auf Pascals Freigabe warten. Nur echte Item-Sprites, keine Screenshots (Vorgabe Hauptsitzung 02.12.2026).

## Faktenprüfung
- Holzfälleraxt = 3 Stock, 2 Kleiner Stein, 2 Ranke → `index.html` `RECIPES` `{id:'axt',kind:'tool',type:'holz',cost:{stock:3,stein:2,ranke:2}}` → live
- Namen im Inventar „Stock“, „Kleiner Stein“, „Ranke“, „Holzfälleraxt“ → `ITEMS.stock/.stein/.ranke/.axt` → live; am Weg heißt der Fundort „Ast“ → `NODES.stock.n:'Ast'` → live
- Bäume geben nur mit Axt Holz → `NODES.baum` `tool:'holz'`, `drop:'holz'`; ohne Werkzeug Anzeige „Werkzeug fehlt“ → live
- Spitzhacke braucht Holz und öffnet Erz → `RECIPES` `spitzhacke` `cost:{holz:2,stein:3,ranke:2}`, `NODES.erz` `tool:'berg'`, `drop:'eisenerz'` → live
- Werkzeug nutzt sich ab und zerbricht → `tool.dur--`, Meldung „… zerbrochen!“ → live. Keine Zahl zur Haltbarkeit genannt.
- Grafik: Vorlage `klasse`, echte Item-Sprites `items/axt.png`, `items/stock.png`, `items/stein.png`, `items/ranke.png`, Hintergrund `assets/bg_chars.jpg`. Kein Screenshot, kein Testmodus. Motivdatei `marketing/grafiken/woche5-motive.json`, angesehen 02.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Ohne Axt bleibt jeder Baum stehen.

Unterwegs sammelst du, was am Weg liegt: Äste, kleine Steine, Ranken. Drei Stöcke, zwei Steine und zwei Ranken ergeben deine erste Holzfälleraxt.

Mit ihr fällst du Bäume und bekommst Holz. Und mit Holz baust du die Spitzhacke, die dir das Eisenerz im Fels öffnet. Werkzeug nutzt sich dabei ab, irgendwann zerbricht es.

Ruin Walk ist noch in Entwicklung. Was würdest du dir als Erstes bauen? Speicher den Beitrag, falls du später nachschauen willst.

#ruinwalk #gpsrpg #pixelartgame #browserspiel #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #gpsrpg #pixelartgame #browserspiel #indiegame
(bereits verwendete Tags, rotiert gegenüber 006/015)

## Alt-Text
Pixel-Art-Gegenstände vor einem dunklen, gemalten Wald mit Ruinen. Groß links eine Axt mit Holzstiel und silberner Klinge, beschriftet „Holzfälleraxt“. Daneben ein Ast („3 × Stock“), drei graue Steine („2 × Kleiner Stein“) und eine grüne Ranke („2 × Ranke“). Text oben: „Herstellen. Aus Ast und Stein. Ohne Axt bleibt jeder Baum stehen. Also baust du dir eine.“ Darunter Felder „Holzfällen“ und „Baum → Holz“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Grafik nur aus Item-Sprites, keine Screenshots (offene Frage „Entwickler-Vorschau“).
- Die Serie „Aus Ast und Stein“ ist als Reel (Sa) geplant; dieses Einzelbild nimmt das Thema vorweg. Wenn du das Reel lieber zuerst willst, 018 zurückstellen.
