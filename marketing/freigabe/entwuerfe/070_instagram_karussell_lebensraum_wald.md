---
id: 070
titel: Karussell für Follower – Lebensraum im Detail: Wald
kanal: instagram
format: karussell
geplant_fuer: So 03.01.2027, 17:35 (Karussell für Follower)
status: entwurf
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/070_lebensraum_wald_1.jpg (+ _2 bis _5)
bild_url:
veroeffentlicht_am:
link:
---

## Ziel
Speichern und Kommentare von bestehenden Followern: vierter Lebensraum im Detail nach Sumpf & Wasser (033), Fels & Berg (044) und Wiese & Feld (056), Sonntags-Vertiefung (`13_beitragsmix_serien.md` Abschnitt 1). Bewusst andere Kreaturen als in den bisherigen Einzelbeiträgen (Waldigel 011, Schattenwolf 050, Riesenkäfer 061). Nur exportierte Monster- und Item-Sprites, keine Screenshots, keine Zahlen. Bereitet Gebietsboss #5 (Uralter Baumriese) vor.

## Faktenprüfung
Geprüft am 01.01.2027 gegen `origin/main:index.html` (Stand `151eb44`).
- Fünf Lebensräume aus echten Kartendaten, darunter Wald → `HAB.w` `{n:'Wald',i:'🌲'}`; Monsterwahl nach Lebensraum `pickMob` (`MOBS[k].hab==='*'||MOBS[k].hab.includes(hab)`) → live
- Eichhörnchen: Wald, nicht aggressiv, Scheu, Beute Fell → `MOBS.eichhoernchen` `hab:'w'`, kein `ag`, `ab:'flucht'`, `ABIL.flucht` „Rennt vor dir davon.“; `drops:[{i:'fell',…,c:.33}]`, `ITEMS.fell.n:'Fell'` → „manchmal“ → live
- Waldspinne: Wald, aggressiv, Gift, Beute Giftdrüse → `MOBS.waldspinne` `ag:1`, `hab:'w'`, `ab:'gift'`, `ABIL.gift` „Vergiftet dich: Schaden über Zeit.“; `drops:[{i:'gift',…,c:.47}]`, `ITEMS.gift.n:'Giftdrüse'` → „manchmal“ → live
- Wildkeiler: Wald, aggressiv, Wut, Beute Eberhauer und Fell → `MOBS.keiler` `ag:1`, `hab:'w'`, `ab:'wut'`, `ABIL.wut` „Unter 30 % Leben schlägt er härter und schneller zu.“, `monsterHit`: `if(m.ab==='wut'&&hpNow<m.hp*.3)h=Math.round(h*1.5)` → im Text nur „härter“, ohne Zahl; `drops:[{i:'hauer',…,c:.67},{i:'fell',…,c:.33}]`, `ITEMS.hauer.n:'Eberhauer'` → „oft“ / „mit Glück“ → live
- Nachtkauz selten, Urkeiler Elite ab Gebietsstufe 2, Waldtyrann Boss ab Stufe 3, Uralter Baumriese Gebietsboss ab Stufe 4 → `MOBS.nachtkauz.tier:'rare'` (`hab:'w'`), `MOBS.urkeiler.tier:'elite'` (`hab:'w'`), `MOBS.waldtyrann.tier:'boss'` (`hab:'wg'`), `MOBS.baumriese.tier:'area'` (`hab:'w'`); `BAND_MIN={normal:1,rare:1,elite:2,boss:3,area:4}`; Bezeichnungen `TIERS` (`💜 Seltenes Monster`, `⭐ Elite`, `👹 Boss`, `👑 Gebietsboss`) → live
- „Aggressiv“ = greift von selbst an → `ag:1`, Infokarte „😡 Aggressiv“ → live
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_eichhoernchen|m_waldspinne|m_keiler|m_nachtkauz|m_urkeiler|m_waldtyrann|m_baumriese.png` (Export aus `sprites*.js`), `items/fell.png`, `items/gift.png`, `items/hauer.png`, Hintergrund `assets/bg_create.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau, keine verborgene Klasse. Motivdatei `marketing/grafiken/entwurf-070-motive.json`, alle fünf Seiten angesehen 01.01.2027.
- Kein Feiertagsbezug, keine Termine, keine Zusagen.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Unter den Bäumen ist es nie ganz still. Ein Lebensraum im Detail 👉

Ob du im Wald stehst, entscheiden echte Kartendaten. Dort leben andere Kreaturen als auf der Wiese:

💨 Das Eichhörnchen greift nie an. Es rennt vor dir davon.
☠️ Die Waldspinne kann dich vergiften.
😤 Der Wildkeiler schlägt härter zu, wenn er fast besiegt ist.

Wer tiefer hineingeht, trifft auf mehr: den seltenen Nachtkauz, ab Gebietsstufe 2 den Urkeiler, ab Stufe 3 den Waldtyrann, ab Stufe 4 den Uralten Baumriesen.

Ruin Walk ist noch in Entwicklung. Vor welcher Waldkreatur hättest du am meisten Respekt?

#ruinwalk #pixelrpg #gpsrpg #waldspaziergang #pixelart

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #gpsrpg #waldspaziergang #pixelart

## Alt-Text
Seite 1: Pixel-Art-Grafik vor einem dunklen, gemalten Wald mit Ruinen. Oben „Lebensraum · Wald. Wer lebt unter den Bäumen? Echte Kartendaten entscheiden, wo du bist. Im Wald warten diese Kreaturen.“ Darunter drei Kreaturen: groß ein brauner Wildkeiler mit weißem Hauer, eine dunkle Spinne mit gelben Augen und ein hellbraunes Eichhörnchen. Felder „Wald“ und „Wischen“. Unten „In Entwicklung“.
Seite 2: Hellbraunes Pixel-Art-Eichhörnchen mit buschigem Schwanz, daneben ein braunes Fell. Text: „Nur ein Rascheln im Laub. Das Eichhörnchen greift nie an, es rennt vor dir davon. Manchmal bleibt ein Fell.“ Feld „Scheu“.
Seite 3: Dunkle Pixel-Art-Spinne mit gelben Augen und rotem Fleck, daneben eine lila Giftdrüse. Text: „Fäden zwischen den Stämmen. Die Waldspinne kann dich vergiften. Manchmal bleibt eine Giftdrüse.“ Felder „Gift“ und „Aggressiv“.
Seite 4: Brauner Pixel-Art-Wildkeiler mit weißem Hauer, daneben ein heller Eberhauer und ein Fell. Text: „Angeschlagen wird er wütend. Fast besiegt, schlägt der Wildkeiler härter zu. Oft bleibt ein Eberhauer, mit Glück ein Fell.“ Felder „Wut“ und „Aggressiv“.
Seite 5: Groß ein Baumriese mit grüner Krone und gelben Augen, daneben kleiner ein brauner Bär mit grünem Hut und roten Augen, ein dunkler Keiler mit roten Augen und eine blaue Eule. Text: „Je tiefer, desto gefährlicher. Selten der Nachtkauz, ab Gebietsstufe 2 der Urkeiler, ab Stufe 3 der Waldtyrann, ab Stufe 4 der Uralte Baumriese.“ Felder „Selten“, „Elite“, „Boss“ und „Gebietsboss“.

## Notizen für Pascal
- Nur Sprites, keine Zahlen (Leben, Schaden, Dropchance, Wut-Schwelle), weil sie sich beim Balancing ändern können.
- Fehlt danach nur noch „Ruinen & Siedlung“ als Lebensraum-Karussell.
