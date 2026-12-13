---
id: 033
titel: Karussell für Follower – Lebensraum im Detail: Sumpf & Wasser
kanal: instagram
format: karussell
geplant_fuer: So 13.12.2026, 17:35 (Karussell für Follower)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/033_lebensraum_sumpf_1.jpg (+ _2 bis _6)
bild_url:
veroeffentlicht_am: 2026-12-13 17:37 MEZ (16:37:23 UTC, autonom, instagram:18022004399971911)
link: https://www.instagram.com/p/Dg5UvFoDCoY/
---

## Ziel
Speichern und Kommentare von bestehenden Followern: ein Lebensraum im Detail (Sonntags-Vertiefung, `13_beitragsmix_serien.md` Abschnitt 1), knüpft an Sumpfhexe (027) an. Nur exportierte Monster- und Item-Sprites, keine Screenshots, keine Zahlen.

## Faktenprüfung
- Fünf Lebensräume aus echten Kartendaten, darunter Sumpf & Wasser → `index.html` `HAB.s` `{n:'Sumpf & Wasser',i:'💧'}`; OSM-Herkunft belegt in veröffentlichtem 004 → live (geprüft 10.12.2026)
- Riesenfrosch: Sumpf, friedlich, scheu, Beute Heilkraut → `MOBS.frosch` `hab:'s'`, kein `ag`, `ab:'flucht'`, `ABIL.flucht` `['💨','Scheu','Rennt vor dir davon.']`, Fluchtlogik `if(md.ab==='flucht'&&P&&dist(P,r)<22…`, Infokarte „🕊️ Friedlich, wehrt sich nur“; `drops:[{i:'kraut',…,c:.33}]` → „mit Glück“ → live
- Blutegel: Sumpf, aggressiv, heilt sich mit eigenen Treffern, Beute Schuppenhaut → `MOBS.blutegel` `ag:1`, `hab:'s'`, `ab:'saug'`, `ABIL.saug` `['🩸','Aussaugen','Heilt sich mit deinem Blut.']`, `monsterHit` `else if(m.ab==='saug'){const g=Math.round(h*.5)…}`; `drops:[{i:'haut',…,c:.4}]`, `ITEMS.haut.n:'Schuppenhaut'` → „manchmal“ → live
- Mückenschwarm: Sumpf, aggressiv, mehrere schnelle Treffer, Beute Heilkraut → `MOBS.muecken` `ag:1`, `hab:'s'`, `ab:'schwarm'`, `ABIL.schwarm` `['🐝','Schwarm','Greift mit mehreren schnellen Treffern an.']` (Spieltext); `drops:[{i:'kraut',…,c:.27}]` → „mit Glück“ → live
- Schlammkrebs: Sumpf, aggressiv, Panzer schluckt einen Teil des Schadens, Beute Käferpanzer → `MOBS.krebs` `ag:1`, `hab:'s'`, `ab:'panzer'`, `ABIL.panzer` (`dmg*.65` in `strike`); `drops:[{i:'kaefer',…,c:.53}]`, `ITEMS.kaefer.n:'Käferpanzer'` → „oft“ → live. Prozentwert nicht genannt.
- Sumpfhexe selten, Moorhydra Elite ab Gebietsstufe 2, Sumpfsaurier Gebietsboss ab Stufe 4 → `MOBS.sumpfhexe.tier:'rare'`, `MOBS.moorhydra.tier:'elite'`, `MOBS.sumpfsaurier.tier:'area'`, alle `hab:'s'`; `BAND_MIN={normal:1,rare:1,elite:2,boss:3,area:4}` → live
- „Aggressiv“ = greift von selbst an → `ag:1`, Infokarte `'<b class="bad">😡 Aggressiv</b>'` → live
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_frosch|m_blutegel|m_muecken|m_krebs|m_moorhydra|m_sumpfsaurier|m_sumpfhexe.png` (Export aus `sprites*.js`), `items/kraut.png`, `items/haut.png`, `items/kaefer.png`, Hintergrund `assets/bg_chars.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau, keine verborgene Klasse. Motivdatei `marketing/grafiken/entwurf-033-motive.json`, alle sechs Seiten angesehen 10.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Am Wasser wird es ungemütlich. Ein Lebensraum im Detail 👉

Ob du im Sumpf stehst, entscheiden echte Kartendaten. Dort warten andere Kreaturen als im Wald:

💨 Der Riesenfrosch springt davon, bevor du nah genug bist.
🩸 Der Blutegel heilt sich mit jedem Treffer, den er landet.
🐝 Der Mückenschwarm greift mit vielen schnellen Treffern an.
🛡️ Der Schlammkrebs steckt dank Panzer weniger ein.

Wer weiter hinausgeht, trifft auf mehr: die seltene Sumpfhexe, ab Gebietsstufe 2 die Moorhydra, ab Stufe 4 den Sumpfsaurier.

Ruin Walk ist noch in Entwicklung. Welchen Lebensraum sollen wir als Nächstes so zeigen?

#ruinwalk #gpsrpg #pixelrpg #standortspiel #pixelartgame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #gpsrpg #pixelrpg #standortspiel #pixelartgame

## Alt-Text
Seite 1: Pixel-Art-Grafik vor einem dunklen, gemalten Wald mit Ruinen. Oben „Lebensraum · Sumpf & Wasser. Wer lebt am Wasser? Echte Kartendaten entscheiden, wo du bist. Am Wasser warten diese Kreaturen.“ Darunter vier Kreaturen: ein großer grüner Frosch, ein roter Egel, eine Mücke mit hellblauen Flügeln und ein brauner Krebs. Unten „In Entwicklung“.
Seite 2: Großer grüner Pixel-Art-Frosch mit gelbem Bauch, daneben ein Heilkraut mit weißer Blüte. Text: „Der Riesenfrosch springt davon. Er greift nie an. Kommst du ihm zu nah, ist er weg. Mit Glück bleibt Heilkraut.“ Felder „Scheu“ und „Friedlich“.
Seite 3: Roter Pixel-Art-Egel, daneben ein grünes, schuppiges Stück Haut. Text: „Der Blutegel trinkt mit. Jeder Treffer, den er landet, heilt ihn. Manchmal bleibt Schuppenhaut zurück.“ Felder „Aussaugen“ und „Aggressiv“.
Seite 4: Pixel-Art-Mücke mit roten Augen und hellblauen Flügeln, daneben ein Heilkraut. Text: „Viele kleine Stiche. Der Mückenschwarm greift mit mehreren schnellen Treffern an. Mit Glück bleibt Heilkraut.“ Felder „Schwarm“ und „Aggressiv“.
Seite 5: Brauner Pixel-Art-Krebs mit erhobenen Scheren, daneben ein blauer Käferpanzer. Text: „Der Schlammkrebs hält was aus. Sein Panzer schluckt einen Teil deines Schadens. Oft bleibt ein Käferpanzer.“ Felder „Panzer“ und „Aggressiv“.
Seite 6: Groß ein grauer Saurier mit grünen Stacheln, daneben kleiner eine grüne dreiköpfige Hydra und eine Hexe mit lila Hut. Text: „Je weiter, desto gefährlicher. Selten die Sumpfhexe, ab Gebietsstufe 2 die Moorhydra, ab Stufe 4 der Sumpfsaurier.“ Felder „Selten“, „Elite“ und „Gebietsboss“.

## Notizen für Pascal
- Nur Sprites, keine Zahlen (Leben, Schaden, Dropchance, Panzerwert), weil sie sich beim Balancing ändern können.
- Veröffentlicht So 13.12.2026, 17:37 MEZ (autonom).
