---
id: 019
titel: Einzelbild – Pfad-Freitag #1: Krieger → Ritter → Paladin → ??? (Fr)
kanal: instagram
format: post
geplant_fuer: 2026-12-11 (Fr, Serie „Pfad-Freitag“), Feed 17:35
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/019_pfad_freitag_ritter.jpg
bild_url:
veroeffentlicht_am: 2026-12-11 17:36 MEZ (16:36:51 UTC, autonom, instagram:18144191683538317)
link: https://www.instagram.com/p/Dg0LFZaDBH1/
---

## Ziel
Kommentare und Wiedererkennung: Start der Serie „Pfad-Freitag“ (`13_beitragsmix_serien.md` Abschnitt 2). Grundklasse Krieger (Priester war Reel 007). CTA sammelt Wünsche für den nächsten Freitag.

## Faktenprüfung
- Klassenwahl ab Level 5 → `CLASS_LV=5`, Krieger in `PICK` → live
- Pfad „Tank mit Schild“ des Kriegers: Stufe 1 Ritter, Stufe 2 Paladin → `PATHS.ritter` (`b:'krieger'`, `t:'Tank mit Schild'`, `st[0].n:'Ritter'`, `st[1].n:'Paladin'`) → live
- Level 15 / 30 / 50 → `UP_LV=[15,30,50]` (Level 50 für die dritte Stufe darf genannt werden, Pascal 21.11.2026) → live
- Ritter-Fähigkeit Bollwerk: die nächsten Treffer eines Monsters richten deutlich weniger Schaden an → `PATHS.ritter.st[0].sk` (`shield:5`, Text „70 % weniger Schaden“) → live; im Text ohne Zahlen
- Paladin-Fähigkeit Heilige Hand: heilt einen großen Teil deines Lebens → `PATHS.ritter.st[1].sk` (`healPct:.4`) → live; im Text ohne Zahl
- Rätselspruch wörtlich aus `SECRET.ritter.h` („Das Licht erkennt jene, die den Mächtigen standhalten.“), das Spiel zeigt ihn vorher → erlaubt
- Dritte Stufe: kein Name, keine Fähigkeit, keine Werte, keine Figur, keine Bedingung; nur „❓ Verborgene Klasse“ wie im Spiel
- Grafik: Vorlage `klasse`, Figuren `figs/paladin.png`, `figs/ritter.png`, `figs/krieger.png` (sichtbare Stufen), Hintergrund `assets/bg_create.jpg`. Kein Screenshot. Motivdatei `marketing/grafiken/woche5-motive.json`, angesehen 02.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Pfad-Freitag, Folge 1: Krieger → Ritter → Paladin → ???

Ab Level 5 wählst du den Krieger. Mit Level 15 entscheidest du dich für einen von drei Pfaden. Dieser hier gehört dem Schild.

🛡️ Ritter (Level 15): Bollwerk. Die nächsten Treffer eines Monsters prallen fast an dir ab.
✋ Paladin (Level 30): Heilige Hand. Heilt einen großen Teil deines Lebens.
❓ Level 50: eine verborgene Klasse. Name und Werte bleiben geheim. Im Spiel steht nur: „Das Licht erkennt jene, die den Mächtigen standhalten.“

Ruin Walk ist noch in Entwicklung. Welchen Pfad soll es nächsten Freitag geben?

#ruinwalk #rpgklassen #pixelrpg #fantasyrpgde #pixelartgame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #rpgklassen #pixelrpg #fantasyrpgde #pixelartgame
(bereits verwendete Tags, Klassen-Pool wie 003)

## Alt-Text
Drei Pixel-Art-Figuren vor einer dunklen, gemalten Ruine. Groß links ein Paladin in weißer Rüstung mit blauem Umhang, goldenem Heiligenschein, Schwert und rundem Schild mit goldenem Stern, beschriftet „Paladin · Level 30“. Rechts kleiner ein Ritter in grauer Rüstung mit blauem Schild („Ritter · Level 15“) und ein Krieger mit rotem Wams, Helm, Schwert und Schild („Krieger · Level 5“). Text oben: „Pfad-Freitag #1. Krieger → Ritter → Paladin → ???. Der Schild-Pfad des Kriegers. Die dritte Stufe bleibt ein Geheimnis.“ Darunter Felder „Bollwerk“, „Heilige Hand“, „Verborgene Klasse“. Unten „In Entwicklung“.

## Notizen für Pascal
- Verborgene Klasse nur als „❓“ und mit dem Rätselspruch aus dem Spiel, keine Hinweise darüber hinaus.
- Fähigkeiten ohne Zahlen beschrieben (Balancing kann sich ändern).
