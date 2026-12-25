---
id: 036
titel: Einzelbild – Pfad-Freitag #2: Bogenschütze → Scharfschütze → Meisterschütze → ??? (Fr)
kanal: instagram
format: post
geplant_fuer: Fr 25.12.2026, Feed 17:35 (Serie „Pfad-Freitag“; ursprünglich 18.12., verschoben)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/036_pfad_freitag_scharfschuetze.jpg
bild_url:
veroeffentlicht_am: 2026-12-25 17:37 MEZ (16:37:04 UTC, autonom, instagram:18007934145033854)
link: https://www.instagram.com/p/DhYOPXjDQYd/
---

## Ziel
Kommentare und Wiedererkennung: zweite Folge der Serie „Pfad-Freitag“ (`13_beitragsmix_serien.md` Abschnitt 2), Reihenfolge der Grundklassen: Krieger (019) → jetzt Bogenschütze. CTA sammelt Wünsche für den nächsten Freitag.

## Faktenprüfung
- Klassenwahl ab Level 5 → `CLASS_LV=5`, Bogenschütze in `PICK=['krieger','bogen','magier','heiler']` → live
- Drei Pfade je Grundklasse; der Bogenschütze hat `scharf`, `jaeger`, `falle` (alle `b:'bogen'` in `PATHS`) → live
- Pfad „Reichweite und Krit“: Stufe 1 Scharfschütze, Stufe 2 Meisterschütze → `PATHS.scharf` (`t:'Reichweite und Krit'`, `st[0].n:'Scharfschütze'`, `st[1].n:'Meisterschütze'`) → live
- Level 15 / 30 / 50 → `UP_LV=[15,30,50]` (Level 50 für die dritte Stufe darf genannt werden, Pascal 21.11.2026) → live
- Scharfschütze-Fähigkeit Durchschlag: kräftiger Schuss mit zusätzlicher Reichweite → `PATHS.scharf.st[0].sk` (`mult:2.4`, `rangeBonus:20`) → live; im Text ohne Zahlen
- Meisterschütze-Fähigkeit Todesschuss: sicherer kritischer Treffer → `PATHS.scharf.st[1].sk` (`crit:true`, Text „Sicherer kritischer Treffer …“) → live; im Text ohne Zahl
- Rätselspruch wörtlich aus `SECRET.scharf.h` („Das Auge des Falken ruht auf dem Seltenen.“), das Spiel zeigt ihn vorher → erlaubt
- Dritte Stufe: kein Name, keine Fähigkeit, keine Werte, keine Figur, keine Bedingung; nur „❓ Verborgene Klasse“ wie im Spiel
- Grafik: Vorlage `klasse`, Figuren `figs/meisterschuetze.png`, `figs/scharfschuetze.png`, `figs/bogen.png` (sichtbare Stufen), Hintergrund `assets/bg_create.jpg`. Kein Screenshot. Motivdatei `marketing/grafiken/pfad-freitag2-motive.json`, angesehen 12.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Pfad-Freitag, Folge 2: Bogenschütze → Scharfschütze → Meisterschütze → ???

Ab Level 5 wählst du den Bogenschützen. Mit Level 15 entscheidest du dich für einen von drei Pfaden. Dieser hier gehört der Reichweite und den kritischen Treffern.

🎯 Scharfschütze (Level 15): Durchschlag. Ein kräftiger Schuss, der noch weiter trägt.
💀 Meisterschütze (Level 30): Todesschuss. Ein sicherer kritischer Treffer.
❓ Level 50: eine verborgene Klasse. Name und Werte bleiben geheim. Im Spiel steht nur: „Das Auge des Falken ruht auf dem Seltenen.“

Ruin Walk ist noch in Entwicklung. Welchen Pfad soll es nächsten Freitag geben?

#ruinwalk #rpgklassen #pixelrpg #fantasyrpgde #gpsrpg

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #rpgklassen #pixelrpg #fantasyrpgde #gpsrpg

## Alt-Text
Drei Pixel-Art-Figuren vor einer dunklen, gemalten Ruine. Groß links ein Meisterschütze mit grüner Kapuze, langem grünem Mantel, Köcher und Bogen, beschriftet „Meisterschütze · Level 30“. Rechts kleiner ein Scharfschütze mit grüner Kapuze und blauer Brille („Scharfschütze · Level 15“) und ein Bogenschütze in grün-brauner Kleidung („Bogenschütze · Level 5“). Text oben: „Pfad-Freitag #2 · Bogenschütze. Scharfschütze → Meisterschütze → ???. Der Pfad für Reichweite und kritische Treffer. Stufe drei bleibt geheim.“ Darunter Felder „Durchschlag“, „Todesschuss“, „Verborgene Klasse“. Unten „In Entwicklung“.

## Notizen für Pascal
- Verborgene Klasse nur als „❓“ und mit dem Rätselspruch aus dem Spiel, keine Hinweise darüber hinaus.
- Fähigkeiten ohne Zahlen beschrieben (Balancing kann sich ändern).
