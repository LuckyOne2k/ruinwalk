---
id: 032
titel: Story – Neu im Feed: Die Sumpfhexe (zu Beitrag 027)
kanal: instagram
format: story
geplant_fuer: 2026-12-10, direkt nach 027 (Do, Rhythmus „Hinweis auf den Beitrag“)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/032_story_neu_im_feed_sumpfhexe.jpg
bild_url:
veroeffentlicht_am: 2026-12-10 22:21 MEZ (21:21:17 UTC, autonom, instagram-story:17949253440371666)
link: (Story, kein Permalink über /media; 24 h sichtbar, ID instagram-story:17949253440371666)
---

## Ziel
Kommentare: Follower auf Beitrag 027 hinweisen; Antworten auf die Frage sollen als Kommentar unter den Beitrag (Stories ohne Sticker, `13_beitragsmix_serien.md` Abschnitt 2 „Stories“). Keine Links, keine Aufforderung zum Spielen.

## Faktenprüfung
- Sumpfhexe ist ein Monster im Spiel → `index.html` `MOBS.sumpfhexe` `n:'Sumpfhexe'`, `tier:'rare'` → live (geprüft 10.12.2026)
- Heilt sich angeschlagen zwischendurch selbst → `ab:'heil'`, `ABIL.heil` `['💚','Regeneration','Heilt sich im Kampf selbst.']`, `monsterHit`: `if(m.ab==='heil'&&hpNow<m.hp*.6&&r.n%3===0)` → live. Schwelle und Heilmenge nicht genannt.
- Lebensraum Sumpf & Wasser → `MOBS.sumpfhexe.hab:'s'`, `HAB.s` `{n:'Sumpf & Wasser',i:'💧'}` → live
- Bild: Sprite `marketing/grafiken/sprites/m_sumpfhexe.png` (Export aus `sprites*.js`), Hintergrund `assets/bg_chars.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/story-032-motive.json`, angesehen 10.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Text im Bild
Neu im Feed · Kreaturen
Die Sumpfhexe gibt nicht auf.
Angeschlagen heilt sie sich zwischendurch selbst. Schnell und hart oder langsam und sicher? Antworten gern unter den Beitrag.
Sumpfhexe
Regeneration · Sumpf & Wasser
Ruin Walk · The Forgotten World · In Entwicklung

## Alt-Text
Story-Grafik von Ruin Walk vor einem dunklen, gemalten Wald mit Ruinen. Oben „Neu im Feed · Kreaturen“ und die Schlagzeile „Die Sumpfhexe gibt nicht auf.“, darunter „Angeschlagen heilt sie sich zwischendurch selbst. Schnell und hart oder langsam und sicher? Antworten gern unter den Beitrag.“ In der Mitte groß eine Pixel-Art-Hexe mit grünem Gesicht, lila Spitzhut und Gewand und einem Stab mit gelber Kugel. Darunter Felder „Regeneration“ und „Sumpf & Wasser“. Unten „In Entwicklung“.

## Notizen für Pascal
- Ohne Sticker (per API nicht möglich). Bitte keinen Link-Sticker ergänzen, solange das Spiel nicht öffentlich ist.
