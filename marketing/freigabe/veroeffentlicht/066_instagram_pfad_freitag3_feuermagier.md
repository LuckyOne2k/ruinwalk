---
id: 066
titel: Einzelbild – Pfad-Freitag #3: Magier → Feuermagier → Pyromant → ??? (Fr)
kanal: instagram
format: post
geplant_fuer: Fr 01.01.2027, Feed 17:35 (Serie „Pfad-Freitag“)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/066_pfad_freitag_feuermagier.jpg
bild_url:
veroeffentlicht_am: 2027-01-01 17:36 MEZ (16:36:45 UTC, autonom, instagram:18129041129002128)
link: https://www.instagram.com/p/DhqPxZvj7xa/
---

## Ziel
Kommentare und Wiedererkennung: dritte Folge der Serie „Pfad-Freitag“ (`13_beitragsmix_serien.md` Abschnitt 2), Reihenfolge der Grundklassen: Krieger (019) → Bogenschütze (036) → jetzt Magier. CTA sammelt Wünsche für den nächsten Freitag. Bewusst ohne Neujahrsbezug.

## Faktenprüfung
Geprüft am 30.12.2026 gegen `origin/main:index.html`.
- Klassenwahl ab Level 5 → `CLASS_LV=5`, Magier in `PICK=['krieger','bogen','magier','heiler']` → live
- Drei Pfade je Grundklasse; der Magier hat `feuer`, `frost`, `sturm` (alle `b:'magier'` in `PATHS`) → live
- Pfad „Brand und Schaden“: Stufe 1 Feuermagier, Stufe 2 Pyromant → `PATHS.feuer` (`t:'Brand und Schaden'`, `st[0].n:'Feuermagier'`, `st[1].n:'Pyromant'`) → live
- Level 15 / 30 / 50 → `UP_LV=[15,30,50]` (Level 50 für die dritte Stufe darf genannt werden, Pascal 21.11.2026) → live
- Feuermagier-Fähigkeit Flammenwelle: Feuerwelle mit hohem Schaden → `PATHS.feuer.st[0].sk` (`n:'Flammenwelle'`, `d:'Feuerwelle mit 2,6-fachem Schaden.'`) → live; im Text ohne Zahl
- Pyromant-Fähigkeit Inferno: Flammenmeer mit noch mehr Schaden → `PATHS.feuer.st[1].sk` (`n:'Inferno'`, `d:'Flammenmeer mit 3,2-fachem Schaden.'`) → live; im Text ohne Zahl
- Rätselspruch wörtlich aus `SECRET.feuer.h` („Aus der Asche erhebt sich, wer gefallen ist.“), das Spiel zeigt ihn vorher → erlaubt
- Dritte Stufe: kein Name, keine Fähigkeit, keine Werte, keine Figur, keine Bedingung; nur „❓ Verborgene Klasse“ wie im Spiel
- Grafik: Vorlage `klasse`, Figuren `figs/pyromant.png`, `figs/feuermagier.png`, `figs/magier.png` (sichtbare Stufen), Hintergrund `assets/bg_create.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/pfad-freitag3-motive.json`, gerendert und angesehen 30.12.2026. Emojis 🔥/🌋 in den Feldern sind Schmuck, keine Spiel-Icons.
- Kein Feiertagsbezug, keine Termine, keine Zusagen.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Pfad-Freitag, Folge 3: Magier → Feuermagier → Pyromant → ???

Ab Level 5 wählst du den Magier. Mit Level 15 entscheidest du dich für einen von drei Pfaden. Dieser hier gehört dem Brand und dem Schaden.

🔥 Feuermagier (Level 15): Flammenwelle. Eine Feuerwelle, die kräftig zuschlägt.
🌋 Pyromant (Level 30): Inferno. Ein Flammenmeer mit noch mehr Wucht.
❓ Level 50: eine verborgene Klasse. Name und Werte bleiben geheim. Im Spiel steht nur: „Aus der Asche erhebt sich, wer gefallen ist.“

Ruin Walk ist noch in Entwicklung. Welchen Pfad soll es nächsten Freitag geben?

#ruinwalk #rpgklassen #pixelcharacter #fantasyrpgde #pixelartgame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #rpgklassen #pixelcharacter #fantasyrpgde #pixelartgame

## Alt-Text
Drei Pixel-Art-Figuren vor einer dunklen, gemalten Ruine. Groß links ein Pyromant in rotem Kapuzenmantel mit Hörnern, Kerzenflammen und einem Stab mit Totenkopf, beschriftet „Pyromant · Level 30“. Rechts kleiner ein Feuermagier mit rotem Spitzhut und Fackelstab („Feuermagier · Level 15“) und ein Magier in Blau mit Spitzhut und Stab („Magier · Level 5“). Text oben: „Pfad-Freitag #3 · Magier. Feuermagier → Pyromant → ???. Der Pfad für Brand und Schaden. Stufe drei bleibt geheim.“ Darunter Felder „Flammenwelle“, „Inferno“, „Verborgene Klasse“. Unten „In Entwicklung“.

## Notizen für Pascal
- Verborgene Klasse nur als „❓“ und mit dem Rätselspruch aus dem Spiel, keine Hinweise darüber hinaus.
- Fähigkeiten ohne Zahlen beschrieben (Balancing kann sich ändern).
