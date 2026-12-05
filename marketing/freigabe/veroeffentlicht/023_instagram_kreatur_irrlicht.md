---
id: 023
titel: Einzelbild – Kreaturen: Das Irrlicht
kanal: instagram
format: post
geplant_fuer: nächster freier Einzelbild-Tag (Di/Do/Fr) oder Ersatz an einem Reel-Tag, solange keine neuen Aufnahmen erlaubt sind
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/023_kreatur_irrlicht.jpg
bild_url:
veroeffentlicht_am: 2026-12-05 17:36 MEZ (16:36:25 UTC), instagram:18157270687463470
link: https://www.instagram.com/p/DgkuRjgjEO6/
---

## Ziel
Speichern und Kommentare: eine einzelne Kreatur mit ihrem Verhalten vorstellen (Neugier auf die Welt), Frage an die Community. Nur exportierte Monster- und Item-Sprites, keine Screenshots (Vorgabe Hauptsitzung bis Entscheidung Pascal).

## Faktenprüfung
- Irrlicht ist ein normales Monster → `index.html` `MOBS.irrlicht` `n:'Irrlicht'`, `tier:'normal'` → live (geprüft 04.12.2026)
- Lebensräume Sumpf & Wasser sowie Ruinen & Siedlung → `MOBS.irrlicht.hab:'sr'`, `HAB.s` / `HAB.r` → live
- Greift aus der Ferne an → `MOBS.irrlicht.ab:'fern'`, `ABIL.fern` „Fernangriff – Greift aus 40 m Entfernung an.“, Kampflogik `m.ab==='fern'?40:MELEE` → live. Entfernung nicht genannt.
- Greift von selbst an („Es wartet nicht …“, „Aggressiv“) → `MOBS.irrlicht.ag:1`, Anzeige „😡 Aggressiv“ in der Kampfkarte → live
- Beute Geisterstaub, nicht immer („mit Glück“) → `MOBS.irrlicht.drops:[{i:'geist',…,c:.47}]`, `ITEMS.geist.n:'Geisterstaub'` → live. Keine Prozentzahl genannt.
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_irrlicht.png` (Export aus `sprites*.js`) und `items/geist.png`, Hintergrund `assets/bg_chars.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/entwurf-023-024-motive.json`, angesehen 04.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Das Irrlicht wartet nicht, bis du nah genug bist.

Es schwebt zwischen alten Mauern und über sumpfigem Boden. Sobald es dich bemerkt, greift es an, und zwar aus der Ferne. Wer auf Nahkampf setzt, muss erst einmal zu ihm hin.

Mit etwas Glück lässt es nach dem Kampf Geisterstaub zurück.

Ruin Walk ist noch in Entwicklung. Welche Kreatur würdest du gern als Nächstes sehen?

#ruinwalk #pixelrpg #gpsrpg #pixelartgame #standortspiel

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #gpsrpg #pixelartgame #standortspiel

## Alt-Text
Pixel-Art-Kreatur vor einem dunklen, gemalten Wald mit Ruinen: groß ein hellblaues, flammenförmiges Irrlicht mit weißem Gesicht und zwei dunklen Augen, daneben kleiner ein Häufchen hellblau schimmernder Geisterstaub. Text oben: „Kreaturen · Ruinen & Sumpf. Das Irrlicht trifft aus der Ferne. Es wartet nicht, bis du nah genug bist. Mit Glück lässt es Geisterstaub zurück.“ Darunter Felder „Fernangriff“, „Aggressiv“ und „Ruinen · Sumpf“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Nur Sprites, keine Screenshots, keine Zahlen (Leben, Schaden, Entfernung, Dropchance), weil sie sich beim Balancing ändern können.
