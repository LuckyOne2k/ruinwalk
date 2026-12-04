---
id: 021
titel: Einzelbild – Bis +10: Verbessern mit Schmiederunen
kanal: instagram
format: post
geplant_fuer: nächster freier Einzelbild-Tag (Di/Do/Fr); Ersatz für Fr 04.12., falls 019 noch nicht entschieden ist
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/021_schmiederunen.jpg
bild_url:
veroeffentlicht_am: 2026-12-04T16:36:39Z (17:36 MEZ)
link: https://www.instagram.com/p/DgiJgf8D4cq/
---

## Ziel
Speicherungen und Kommentare: Tiefe des Ausrüstungssystems zeigen (Risiko-Moment beim Verbessern), Frage an die Community. Nur echte Item-Sprites, keine Screenshots (Vorgabe Hauptsitzung 03.12.2026).

## Faktenprüfung
- Ausrüstung bis +10 verbessern → `index.html` `UPMAX=10`, `upgradeGear` → live (geprüft 03.12.2026)
- Die ersten drei Stufen gelingen immer, danach sinkt die Chance mit jeder Stufe → `UPCH=[1,1,1,.9,.75,.6,.45,.3,.15,.05]` (Stufe +0→+1 bis +2→+3 = 100 %, danach fallend) → live. Keine Prozentzahlen genannt (Balancing).
- Verbessern kostet Material und Ruinmünzen → `UPCOST` (Eisenerz, Kleiner Stein, später Kristall, Steinherz u. a.), `UPFEE`, Meldung „Material fehlt“ → live. Keine Mengen genannt.
- Fehlschlag: Material und Rune sind verbraucht, der Gegenstand bleibt auf seiner Stufe → `upgradeGear`, Meldung „❌ Fehlgeschlagen (…). Material und Rune sind verbraucht, … bleibt +…“ → live
- Fünf Schmiederunen (Gewöhnliche, Ungewöhnliche, Seltene, Epische, Legendäre) erhöhen die Chance → `ITEMS.rune0–rune4`, `RUNEB`, `upChance` → live
- Gewöhnliche und Ungewöhnliche Schmiederune lassen sich herstellen → `RECIPES` `{id:'rune0',…}`, `{id:'rune1',…}` → live
- Runen fallen beim Sieg über Monster, je stärker der Gegner, desto eher und desto besser → `RDROPCH` (normal bis area steigend), `RDROPQ` (Legendäre nur bei `boss` und `area`) → live. Keine Prozentzahlen genannt.
- Grafik: Vorlage `klasse`, echte Item-Sprites `items/rune4.png`, `items/rune2.png`, `items/rune0.png`, Hintergrund `assets/bg_create.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/entwurf-021-motive.json`, angesehen 03.12.2026 (erste Fassung mit fünf Runen lief über den Rand, deshalb drei).
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Bis +3 klappt es immer. Ab dann zählt jeder Versuch.

Jedes Ausrüstungsteil lässt sich bis +10 verbessern. Das kostet Material und Ruinmünzen. Und je höher die Stufe, desto kleiner die Chance, dass es gelingt.

Geht ein Versuch schief, ist das Material weg. Das Teil selbst bleibt aber, wie es war.

Schmiederunen erhöhen die Chance. Es gibt sie in fünf Qualitäten, von Gewöhnlich bis Legendär. Die einfachen stellst du selbst her, die wertvollsten lassen nur Bosse fallen.

Ruin Walk ist noch in Entwicklung. Wie weit würdest du gehen: Bei +6 aufhören oder alles auf +10 setzen?

#ruinwalk #pixelrpg #rpg #fantasyrpgde #pixelartgame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #rpg #fantasyrpgde #pixelartgame

## Alt-Text
Pixel-Art-Runen vor einem dunklen, gemalten Wald mit Ruinen. Groß links ein grauer Runenstein mit orangefarbenem Zeichen, beschriftet „Legendäre Schmiederune“, daneben kleiner ein Stein mit blauem Zeichen („Seltene“) und einer mit grauem Zeichen („Gewöhnliche“). Text oben: „Verbessern. Bis +10. Wenn du dich traust. Die ersten drei Stufen gelingen immer. Danach wird jeder Schritt riskanter.“ Darunter Felder „Runen erhöhen die Chance“ und „Fehlschlag: Stufe bleibt“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Nur Item-Sprites, keine Screenshots. Keine Prozentwerte, weil die Chancen beim Balancing noch wechseln können.
- Gedacht als Ersatz für Freitag, falls du über den Rätselspruch in 019 noch nicht entschieden hast. Sonst am nächsten Einzelbild-Tag.
