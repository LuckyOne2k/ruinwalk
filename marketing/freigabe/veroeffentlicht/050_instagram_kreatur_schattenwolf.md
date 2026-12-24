---
id: 050
titel: Einzelbild – Kreaturen: Der Schattenwolf (Wut)
kanal: instagram
format: post
geplant_fuer: Do 24.12.2026, 17:35 (Einzelbild-Tag Do)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/050_kreatur_schattenwolf.jpg
bild_url:
veroeffentlicht_am: 2026-12-24T16:36:53Z (17:36 Berlin)
link: https://www.instagram.com/p/DhVpbpADX3F/ (instagram:18664320796011436)
---

## Ziel
Bindung, Speichern und Kommentare bei bestehenden Followern (Einzelbild, Rhythmus Do). Eine seltene, bisher nicht gezeigte Kreatur mit sichtbarer Kampfmechanik (Wut). Kein Feiertagsbezug, keine Termine. CTA: Frage A/B, passend zur Story 051.

## Faktenprüfung
- Schattenwolf ist ein seltenes Monster → `index.html` (`origin/main`) `MOBS.schattenwolf` `n:'Schattenwolf'`, `tier:'rare'`, `TIERS.rare.l:'💜 Seltenes Monster'` → live (geprüft 22.12.2026)
- Lebensraum Wald → `MOBS.schattenwolf.hab:'w'`, `HAB.w.n:'Wald'` → live
- Greift von selbst an („Aggressiv“) → `MOBS.schattenwolf.ag:1`, Kampfkarte „😡 Aggressiv“ → live
- Wut: angeschlagen schlägt er härter zu → `ab:'wut'`, `ABIL.wut` `['😤','Wut',…]`, `monsterHit`: `if(m.ab==='wut'&&hpNow<m.hp*.3)h=Math.round(h*1.5);` → live. Schwelle und Faktor nicht genannt. „Schneller“ aus dem ABIL-Text bewusst weggelassen (im Code nur der höhere Schaden belegt).
- Beute Fell, Knochensplitter, manchmal Silberfell → `MOBS.schattenwolf.drops` (`fell` c .67, `knochen` c .67, `silberfell` c .33), `ITEMS.fell.n:'Fell'`, `ITEMS.knochen.n:'Knochensplitter'`, `ITEMS.silberfell.n:'Silberfell'` → live. Keine Prozentzahl genannt.
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_schattenwolf.png` (Export aus `sprites*.js`), `items/fell.png`, `items/knochen.png`, `items/silberfell.png`, Hintergrund `assets/bg_create.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/entwurf-050-051-motive.json`, angesehen 22.12.2026.
- Bisher in keinem Beitrag gezeigt (`grep` in `marketing/freigabe`, 22.12.2026).
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Der Schattenwolf hält sich zurück, bis er angeschlagen ist.

Er ist selten, streift durch den Wald und kommt dir von selbst entgegen. Hat er kaum noch Leben, packt ihn die Wut und er beißt härter zu. Das Ende eines Kampfes ist hier der gefährlichste Teil.

Zurück bleiben Fell, Knochensplitter und mit Glück Silberfell.

Ruin Walk ist noch in Entwicklung. Wie gehst du ihn an? A schnell beenden, B vorsichtig bleiben.

#ruinwalk #pixelrpg #fantasyrpgde #pixelart #gpsrpg

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #fantasyrpgde #pixelart #gpsrpg
(Pool Kreaturen nach `09_hashtags_keywords.md`, gegenüber 029 rotiert: #pixelart statt #pixelartgame.)

## Alt-Text
Pixel-Art-Kreatur vor einem dunklen, gemalten Wald mit Ruinen: groß ein violetter Wolf mit rotem Auge und dunklen Beinen, daneben kleiner ein braunes Fell, ein heller Knochen und ein silbergraues Fell, beschriftet Schattenwolf, Fell, Knochensplitter, Silberfell. Text oben: „Kreaturen · Wald. Der Schattenwolf wird wütend. Ist er angeschlagen, beißt er härter zu. Zurück bleiben Fell, Knochensplitter und mit Glück Silberfell.“ Darunter Felder „Selten“, „Wut“ und „Aggressiv“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Für Do 24.12. vorbereitet. Bewusst ohne Feiertagsbezug und ohne Zahlen (Leben, Schwelle, Dropchance), weil sie sich beim Balancing ändern können.
