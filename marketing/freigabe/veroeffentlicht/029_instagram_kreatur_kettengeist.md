---
id: 029
titel: Einzelbild – Kreaturen: Der Kettengeist
kanal: instagram
format: post
geplant_fuer: nächster freier Einzelbild-Tag (Di/Do/Fr) oder Ersatz an einem Reel-Tag, solange keine neuen Aufnahmen erlaubt sind
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/029_kreatur_kettengeist.jpg
bild_url:
veroeffentlicht_am: 2026-12-15 17:37 MEZ (16:37:02 UTC, autonom, instagram:18164457676502687)
link: https://www.instagram.com/p/Dg-eSIIF9EL/
---

## Ziel
Speichern und Kommentare: eine seltene Kreatur mit Kampfmechanik vorstellen (heilt sich durch eigene Treffer), Frage an die Community. Nur exportierte Monster- und Item-Sprites, keine Screenshots (Vorgabe Hauptsitzung bis Entscheidung Pascal).

## Faktenprüfung
- Kettengeist ist ein seltenes Monster → `index.html` `MOBS.kettengeist` `n:'Kettengeist'`, `tier:'rare'`, `TIERS.rare.l:'💜 Seltenes Monster'` → live (geprüft 07.12.2026)
- Lebensraum Ruinen & Siedlung → `MOBS.kettengeist.hab:'r'`, `HAB.r` → live
- Greift von selbst an („Aggressiv“, „kommt dir entgegen“) → `MOBS.kettengeist.ag:1` → live
- Heilt sich mit jedem Treffer, den er landet → `ab:'saug'`, `ABIL.saug` `['🩸','Aussaugen','Heilt sich mit deinem Blut.']`, `monsterHit`: `else if(m.ab==='saug'){const g=Math.round(h*.5);…}` (bei jedem eigenen Treffer ein Teil des Schadens) → live. Anteil nicht genannt.
- Beute Geisterstaub, manchmal Eisenerz → `MOBS.kettengeist.drops:[{i:'geist',…,c:.67},{i:'eisenerz',…,c:.33}]`, `ITEMS.geist.n:'Geisterstaub'`, `ITEMS.eisenerz.n:'Eisenerz'` → live. Keine Prozentzahl genannt.
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_kettengeist.png` (Export aus `sprites*.js`), `items/geist.png`, `items/eisenerz.png`, Hintergrund `assets/bg_login.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/entwurf-029-motive.json`, angesehen 07.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Der Kettengeist wird stärker, je länger du zögerst.

Er ist selten, spukt zwischen alten Mauern und kommt dir von selbst entgegen. Jeder Treffer, den er landet, heilt ihn ein Stück. Ein langer Kampf spielt ihm in die Hände.

Zurück bleiben Geisterstaub und manchmal Eisenerz.

Ruin Walk ist noch in Entwicklung. Wie würdest du ihn angehen: alles auf Angriff oder lieber gut geschützt?

#ruinwalk #pixelrpg #fantasyrpgde #pixelartgame #gpsrpg

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #fantasyrpgde #pixelartgame #gpsrpg

## Alt-Text
Pixel-Art-Kreatur vor einem dunklen, gemalten Wald mit Ruinen: groß ein weißer Geist mit hellblauem Gesicht und grauen Kettenfesseln an beiden Seiten, daneben kleiner ein Häufchen hellblau schimmernder Geisterstaub und ein grauer Stein mit goldenen und orangen Erzflecken. Text oben: „Kreaturen · Ruinen & Siedlung. Der Kettengeist trinkt mit. Jeder Treffer, den er landet, heilt ihn ein Stück. Zurück bleiben Geisterstaub und manchmal Eisenerz.“ Darunter Felder „Selten“, „Aussaugen“ und „Aggressiv“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Nur Sprites, keine Screenshots, keine Zahlen (Leben, Heilanteil, Dropchance), weil sie sich beim Balancing ändern können.
