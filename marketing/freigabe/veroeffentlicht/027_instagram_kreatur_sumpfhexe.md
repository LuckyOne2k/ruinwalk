---
id: 027
titel: Einzelbild – Kreaturen: Die Sumpfhexe
kanal: instagram
format: post
geplant_fuer: 2026-12-10, 17:35 (Do, Einzelbild)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/027_kreatur_sumpfhexe.jpg
bild_url:
veroeffentlicht_am: 2026-12-10 22:21 MEZ (21:21:03 UTC, autonom, instagram:18618431869066360)
link: https://www.instagram.com/p/DgyG0XfmKll/
---

## Ziel
Speichern und Kommentare: eine seltene Kreatur mit Kampfmechanik vorstellen (Selbstheilung), Frage an die Community. Nur exportierte Monster- und Item-Sprites, keine Screenshots (Vorgabe Hauptsitzung bis Entscheidung Pascal).

## Faktenprüfung
- Sumpfhexe ist ein seltenes Monster → `index.html` `MOBS.sumpfhexe` `n:'Sumpfhexe'`, `tier:'rare'`, `TIERS.rare.l:'💜 Seltenes Monster'` → live (geprüft 05.12.2026)
- Lebensraum Sumpf & Wasser → `MOBS.sumpfhexe.hab:'s'`, `HAB.s` → live
- Greift von selbst an („Aggressiv“, „kommt dir entgegen“) → `MOBS.sumpfhexe.ag:1` → live
- Heilt sich im Kampf selbst, wenn sie angeschlagen ist, zwischendurch → `ab:'heil'`, `ABIL.heil` `['💚','Regeneration','Heilt sich im Kampf selbst.']`, `monsterHit`: `if(m.ab==='heil'&&hpNow<m.hp*.6&&r.n%3===0)` (nur unter einem Teil des Lebens, nur jede dritte Runde) → live. Schwelle und Heilmenge nicht genannt.
- Beute Heilkraut und Geisterstaub → `MOBS.sumpfhexe.drops:[{i:'geist',…},{i:'kraut',…}]`, `ITEMS.geist.n:'Geisterstaub'`, `ITEMS.kraut.n:'Heilkraut'` → live. Keine Prozentzahl genannt.
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_sumpfhexe.png` (Export aus `sprites*.js`), `items/kraut.png`, `items/geist.png`, Hintergrund `assets/bg_chars.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/entwurf-026-027-motive.json`, angesehen 05.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Die Sumpfhexe gibt nicht so leicht auf.

Sie ist selten, lebt am Wasser und kommt dir von selbst entgegen. Ist sie angeschlagen, flickt sie sich zwischendurch wieder zusammen. Wer zögert, braucht länger.

Zurück bleiben Heilkraut und Geisterstaub.

Ruin Walk ist noch in Entwicklung. Wie gehst du so einen Kampf an: schnell und hart oder langsam und sicher?

#ruinwalk #pixelrpg #rpg #pixelartgame #gpsgame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #rpg #pixelartgame #gpsgame

## Alt-Text
Pixel-Art-Kreatur vor einem dunklen, gemalten Wald mit Ruinen: groß eine Hexe mit grünem Gesicht, lila Spitzhut und Gewand und einem Stab mit gelber Kugel, daneben kleiner ein grünes Heilkraut mit weißer Blüte und ein Häufchen hellblau schimmernder Geisterstaub. Text oben: „Kreaturen · Sumpf & Wasser. Die Sumpfhexe heilt sich selbst. Angeschlagen flickt sie sich zwischendurch wieder zusammen. Zurück bleiben Heilkraut und Geisterstaub.“ Darunter Felder „Selten“, „Regeneration“ und „Aggressiv“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Nur Sprites, keine Screenshots, keine Zahlen (Leben, Heilschwelle, Heilmenge, Dropchance), weil sie sich beim Balancing ändern können.
