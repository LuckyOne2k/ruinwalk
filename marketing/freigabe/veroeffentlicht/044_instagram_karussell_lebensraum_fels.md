---
id: 044
titel: Karussell für Follower – Lebensraum im Detail: Fels & Berg
kanal: instagram
format: karussell
geplant_fuer: So 20.12.2026, 17:35 (Karussell für Follower)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/044_lebensraum_fels_1.jpg (+ _2 bis _5)
bild_url:
veroeffentlicht_am: 2026-12-20 17:39 MEZ (16:39:40 UTC, autonom, instagram:17910304542672678)
link: https://www.instagram.com/p/DhLWkeXHm3i/
---

## Ziel
Speichern und Kommentare von bestehenden Followern: zweiter Lebensraum im Detail nach Sumpf & Wasser (033), Sonntags-Vertiefung (`13_beitragsmix_serien.md` Abschnitt 1). Nur exportierte Monster- und Item-Sprites, keine Screenshots, keine Zahlen.

## Faktenprüfung
- Fünf Lebensräume aus echten Kartendaten, darunter Fels & Berg → `index.html` `HAB.f` `{n:'Fels & Berg',i:'⛰️'}`; Monsterwahl nach Lebensraum `pickMob` (`MOBS[k].hab==='*'||MOBS[k].hab.includes(hab)`) → live (geprüft 20.12.2026)
- Bergziege: Fels & Berg, aggressiv, Wut, Beute Horn → `MOBS.bergziege` `ag:1`, `hab:'f'`, `ab:'wut'`, `ABIL.wut` „Unter 30 % Leben schlägt er härter und schneller zu.“, `monsterHit` `if(m.ab==='wut'&&hpNow<m.hp*.3)h=Math.round(h*1.5)`; `drops:[{i:'horn',…,c:.67}]`, `ITEMS.horn.n:'Horn'` → „oft“ → live. Prozentwerte nicht genannt.
- Steinskorpion: Fels & Berg (auch Wiese & Feld), aggressiv, Gift, Beute Giftdrüse → `MOBS.skorpion` `ag:1`, `hab:'fg'`, `ab:'gift'`, `ABIL.gift` „Vergiftet dich: Schaden über Zeit.“, `monsterHit` `m.ab==='gift'&&Math.random()<.4` → „kann dich vergiften“; `drops:[{i:'gift',…,c:.47}]`, `ITEMS.gift.n:'Giftdrüse'` → „manchmal“ → live
- Riesenfledermaus: Fels & Berg (auch Ruinen & Siedlung), aggressiv, Aussaugen, Beute Knochensplitter → `MOBS.fledermaus` `ag:1`, `hab:'fr'`, `ab:'saug'`, `ABIL.saug` „Heilt sich mit deinem Blut.“, `monsterHit` `else if(m.ab==='saug'){const g=Math.round(h*.5)…}` (jeder Treffer heilt); `drops:[{i:'knochen',…,c:.33}]`, `ITEMS.knochen.n:'Knochensplitter'` → „mit Glück“ → live
- Goblin (nur Seite 1 und Caption): Fels & Berg und Ruinen & Siedlung → `MOBS.goblin.hab:'fr'` → live
- Steinadler selten, Greif Elite ab Gebietsstufe 2, Felswurm Boss ab Stufe 3, Bergtroll Gebietsboss ab Stufe 4 → `MOBS.steinadler.tier:'rare'`, `MOBS.greif.tier:'elite'`, `MOBS.felswurm.tier:'boss'`, `MOBS.bergtroll.tier:'area'`, alle `hab:'f'`; `BAND_MIN={normal:1,rare:1,elite:2,boss:3,area:4}`; Bezeichnungen `TIERS` (`💜 Seltenes Monster`, `⭐ Elite`, `👹 Boss`, `👑 Gebietsboss`) → live
- „Aggressiv“ = greift von selbst an → `ag:1`, Infokarte „😡 Aggressiv“ → live
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_bergziege|m_skorpion|m_fledermaus|m_goblin|m_steinadler|m_greif|m_felswurm|m_bergtroll.png` (Export aus `sprites*.js`), `items/horn.png`, `items/gift.png`, `items/knochen.png`, Hintergrund `assets/bg_chars.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau, keine verborgene Klasse. Motivdatei `marketing/grafiken/entwurf-044-motive.json`, alle fünf Seiten angesehen 20.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Zwischen Felsen wird es rau. Ein Lebensraum im Detail 👉

Ob du am Fels stehst, entscheiden echte Kartendaten. Dort warten andere Kreaturen als am Wasser:

😤 Die Bergziege schlägt härter zu, sobald sie angeschlagen ist.
☠️ Der Steinskorpion kann dich mit seinem Stich vergiften.
🩸 Die Riesenfledermaus heilt sich mit jedem Treffer, den sie landet.

Auch der Goblin treibt sich hier herum. Und wer weiter hinausgeht, trifft auf mehr: den seltenen Steinadler, ab Gebietsstufe 2 den Greif, ab Stufe 3 den Felswurm, ab Stufe 4 den Bergtroll.

Ruin Walk ist noch in Entwicklung. Welcher Lebensraum fehlt dir noch: Wald, Wiese oder Ruinen?

#ruinwalk #standortspiel #pixelart #gpsgame #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #standortspiel #pixelart #gpsgame #indiegame

## Alt-Text
Seite 1: Pixel-Art-Grafik vor einem dunklen, gemalten Wald mit Ruinen. Oben „Lebensraum · Fels & Berg. Wer lebt im Fels? Echte Kartendaten entscheiden, wo du bist. Zwischen Felsen warten diese Kreaturen.“ Darunter vier Kreaturen: eine weiße Ziege mit grauen Hörnern, ein orangefarbener Skorpion, eine graue Fledermaus mit roten Augen und ein grüner Goblin mit Keule. Unten „In Entwicklung“.
Seite 2: Weiße Pixel-Art-Ziege mit grauen Hörnern, daneben ein gebogenes Horn. Text: „Die Bergziege wird wütend. Ist sie angeschlagen, schlägt sie härter zu. Oft bleibt ein Horn zurück.“ Felder „Wut“ und „Aggressiv“.
Seite 3: Orangefarbener Pixel-Art-Skorpion mit rotem Stachel, daneben eine lila Giftdrüse. Text: „Ein Stich, der nachwirkt. Der Steinskorpion kann dich vergiften. Manchmal bleibt eine Giftdrüse.“ Felder „Gift“ und „Aggressiv“.
Seite 4: Graue Pixel-Art-Fledermaus mit roten Augen, daneben ein Knochen. Text: „Flügel aus dem Dunkeln. Die Riesenfledermaus heilt sich mit jedem Treffer. Mit Glück bleibt ein Knochensplitter.“ Felder „Aussaugen“ und „Aggressiv“.
Seite 5: Groß ein grauer Troll mit roten Augen, daneben kleiner ein brauner Wurm aus einem Steinloch, ein brauner Greif und ein Adler mit weißem Kopf. Text: „Je weiter, desto gefährlicher. Selten der Steinadler, ab Gebietsstufe 2 der Greif, ab Stufe 3 der Felswurm, ab Stufe 4 der Bergtroll.“ Felder „Selten“, „Elite“, „Boss“ und „Gebietsboss“.

## Notizen für Pascal
- Nur Sprites, keine Zahlen (Leben, Schaden, Dropchance, Wut-Schwelle), weil sie sich beim Balancing ändern können.
- Goblin bewusst nur kurz erwähnt: Er bekommt das Reel „Kreatur der Woche“ (Entwurf 040).
- Veröffentlicht So 20.12.2026, 17:39 MEZ (autonom).
