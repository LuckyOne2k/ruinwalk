---
id: 056
titel: Karussell für Follower – Lebensraum im Detail: Wiese & Feld
kanal: instagram
format: karussell
geplant_fuer: So 27.12.2026, 17:35 (Karussell für Follower)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/056_lebensraum_wiese_1.jpg (+ _2 bis _5)
bild_url:
veroeffentlicht_am: 2026-12-27 17:37 MEZ (16:37:41 UTC, autonom, instagram:17964139680281163)
link: https://www.instagram.com/p/DhdX5rfj4cV/
---

## Ziel
Speichern und Kommentare von bestehenden Followern: dritter Lebensraum im Detail nach Sumpf & Wasser (033) und Fels & Berg (044), Sonntags-Vertiefung (`13_beitragsmix_serien.md` Abschnitt 1). Antwort auf die Frage aus 044 („Wald, Wiese oder Ruinen?“). Nur exportierte Monster- und Item-Sprites, keine Screenshots, keine Zahlen.

## Faktenprüfung
Geprüft am 25.12.2026 gegen `origin/main:index.html` (der Arbeitszweig ist im Spielcode älter).
- Fünf Lebensräume aus echten Kartendaten, darunter Wiese & Feld → `HAB.g` `{n:'Wiese & Feld',i:'🌾'}`; Monsterwahl nach Lebensraum `pickMob` (`MOBS[k].hab==='*'||MOBS[k].hab.includes(hab)`) → live
- Feldhase: Wiese & Feld, nicht aggressiv, Scheu, Beute Fell → `MOBS.hase` `hab:'g'`, kein `ag`, `ab:'flucht'`, `ABIL.flucht` „Rennt vor dir davon.“, Fluchtlogik `if(md.ab==='flucht'&&P&&dist(P,r)<22…)`, Angriff übersprungen `if(m.ab==='flucht'||…)continue`; `drops:[{i:'fell',…,c:.4}]`, `ITEMS.fell.n:'Fell'` → „manchmal“ → live
- Giftschlange: Wiese & Feld (auch Sumpf & Wasser), aggressiv, Gift, Beute Schuppenhaut und Giftdrüse → `MOBS.giftschlange` `ag:1`, `hab:'gs'`, `ab:'gift'`, `ABIL.gift` „Vergiftet dich: Schaden über Zeit.“; `drops:[{i:'haut',…,c:.67},{i:'gift',…,c:.27}]`, `ITEMS.haut.n:'Schuppenhaut'`, `ITEMS.gift.n:'Giftdrüse'` → „oft“ / „mit Glück“ → live
- Streunender Hund: Wiese & Feld (auch Ruinen & Siedlung), aggressiv, Schwarm, Beute Fell und Knochensplitter → `MOBS.streuner` `ag:1`, `hab:'gr'`, `ab:'schwarm'`, `ABIL.schwarm` „Greift mit mehreren schnellen Treffern an.“ (`monsterHit`: `if(m.ab==='schwarm')…h*=2`, doppelte Trefferzahl mit kleinerem Einzelschaden); `drops:[{i:'fell',…,c:.67},{i:'knochen',…,c:.27}]` → „oft“ / „mit Glück“ → live
- Rohling (nur Seite 1): Wald und Wiese & Feld → `MOBS.rohling.hab:'wg'` → live
- Wilder Stier selten, Alpha-Rohling Elite ab Gebietsstufe 2, Waldtyrann Boss ab Stufe 3, Urmammut Gebietsboss ab Stufe 4 → `MOBS.stier.tier:'rare'` (`hab:'g'`), `MOBS.alpharohling.tier:'elite'` (`hab:'wg'`), `MOBS.waldtyrann.tier:'boss'` (`hab:'wg'`), `MOBS.urmammut.tier:'area'` (`hab:'g'`); `BAND_MIN={normal:1,rare:1,elite:2,boss:3,area:4}`; Bezeichnungen `TIERS` (`💜 Seltenes Monster`, `⭐ Elite`, `👹 Boss`, `👑 Gebietsboss`) → live
- Wilder Stier kann dich kurz betäuben → `MOBS.stier.ab:'bruell'`, `ABIL.bruell` „Betäubt dich gelegentlich für ein paar Sekunden.“, `monsterHit` `m.ab==='bruell'&&r.n%4===0…myStun` → live; ohne Zahl
- „Aggressiv“ = greift von selbst an → `ag:1`, Infokarte „😡 Aggressiv“ → live
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_hase|m_giftschlange|m_streuner|m_rohling|m_stier|m_alpharohling|m_waldtyrann|m_urmammut.png` (Export aus `sprites*.js`), `items/fell.png`, `items/haut.png`, `items/gift.png`, `items/knochen.png`, Hintergrund `assets/bg_create.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau, keine verborgene Klasse. Motivdatei `marketing/grafiken/entwurf-056-motive.json`, alle fünf Seiten angesehen 25.12.2026.
- Kein Feiertagsbezug, keine Termine, keine Zusagen.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Offenes Feld sieht harmlos aus. Ein Lebensraum im Detail 👉

Ob du auf einer Wiese stehst, entscheiden echte Kartendaten. Dort leben andere Kreaturen als im Fels:

💨 Der Feldhase greift nie an. Er rennt vor dir davon.
☠️ Die Giftschlange kann dich vergiften.
🐝 Der Streunende Hund beißt mehrmals schnell hintereinander zu.

Auch der Rohling ist hier unterwegs. Und wer weiter hinausgeht, trifft auf mehr: den seltenen Wilden Stier, der dich kurz betäuben kann, ab Gebietsstufe 2 den Alpha-Rohling, ab Stufe 3 den Waldtyrann, ab Stufe 4 das Urmammut.

Ruin Walk ist noch in Entwicklung. Welche Kreatur von der Wiese unterschätzt man am leichtesten?

#ruinwalk #standortspiel #pixelart #gpsrpg #indiegame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #standortspiel #pixelart #gpsrpg #indiegame

## Alt-Text
Seite 1: Pixel-Art-Grafik vor einem dunklen, gemalten Wald mit Ruinen. Oben „Lebensraum · Wiese & Feld. Wer lebt im Gras? Echte Kartendaten entscheiden, wo du bist. Auf offenem Feld warten diese Kreaturen.“ Darunter vier Kreaturen: ein weißer Hase mit langen Ohren, eine grüne Schlange, ein brauner Hund und ein grauer Rohling. Unten „In Entwicklung“.
Seite 2: Weißer Pixel-Art-Hase, daneben ein braunes Fell. Text: „Der Feldhase ist schneller weg. Er greift nie an, er rennt vor dir davon. Manchmal bleibt ein Fell.“ Feld „Scheu“.
Seite 3: Grüne Pixel-Art-Schlange mit roter Zunge, daneben eine grüne Schuppenhaut und eine lila Giftdrüse. Text: „Es raschelt im Gras. Die Giftschlange kann dich vergiften. Oft bleibt Schuppenhaut, mit Glück eine Giftdrüse.“ Felder „Gift“ und „Aggressiv“.
Seite 4: Brauner Pixel-Art-Hund, daneben ein Fell und ein Knochen. Text: „Viele kleine Bisse. Der Streunende Hund beißt mehrmals schnell zu. Oft bleibt ein Fell, mit Glück ein Knochensplitter.“ Felder „Schwarm“ und „Aggressiv“.
Seite 5: Groß ein braunes Mammut mit weißen Stoßzähnen, daneben kleiner ein brauner Bär mit grünem Hut und roten Augen, ein grauer Rohling mit roten Augen und ein brauner Stier mit Hörnern. Text: „Je weiter, desto gefährlicher. Selten der Wilde Stier, ab Gebietsstufe 2 der Alpha-Rohling, ab Stufe 3 der Waldtyrann, ab Stufe 4 das Urmammut.“ Felder „Selten“, „Elite“, „Boss“ und „Gebietsboss“.

## Notizen für Pascal
- Nur Sprites, keine Zahlen (Leben, Schaden, Dropchance, Betäubungsdauer), weil sie sich beim Balancing ändern können.
- Urmammut nur kurz erwähnt: Urmammut und Uralter Baumriese hatten noch kein eigenes Reel (Kandidaten für „Gebietsboss #4“).
