---
id: 073
titel: Story – Neu im Feed: Reel Gebietsboss #5 Uralter Baumriese (Hinweis auf 072)
kanal: instagram
format: story
geplant_fuer: Mo 04.01.2027, direkt nach Reel 072 (Rhythmus Mo „Neu im Feed“)
status: entwurf
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/073_story_neu_im_feed_reel_baumriese.jpg
bild_url:
veroeffentlicht_am:
link:
---

## Ziel
Follower auf Reel 072 hinweisen (Rhythmus Mo „Neu im Feed“, `13_beitragsmix_serien.md` Abschnitt 1). Erst posten, wenn 072 veröffentlicht ist. Keine Sticker, keine Links, keine Aufforderung zum Spielen.

## Faktenprüfung
Geprüft am 01.01.2027 gegen `origin/main:index.html`.
- Uralter Baumriese ist ein Gebietsboss → `MOBS.baumriese` `tier:'area'`, `n:'Uralter Baumriese'` → live
- Wurzeln unterbrechen → `BFX.baumriese.a[0]` `t:'zauber'`, `n:'🌿 Wurzeln'`; `bossResolve` `t.ok==='intr'` → live
- Sprösslinge zuerst besiegen → `bossTick` `bf.adds=3` „Sprösslinge wachsen! Besiege sie, sonst heilen sie den Riesen“; `strike` `bf0.adds--` → live
- Bild: Vorschaubild aus Reel 072 (0,5 s, Hook-Tafel über echter Spielszene, Live-Stand, Testmodus ohne Kartenkacheln, Anzeige „Testmodus“ ausgeblendet). Vorlage `screenshot`, Hintergrund `assets/bg_create.jpg`, Motivdatei `marketing/grafiken/story-073-motive.json`, gerendert und angesehen 01.01.2027. Keine verborgene Klasse (Figur Paladin = sichtbare zweite Stufe), keine Entwickler-Vorschau.
- Kein Feiertagsbezug, keine Termine, keine Zusagen.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Text im Bild
Neu im Feed · Gebietsboss #5
Der Uralte Baumriese
Wurzeln unterbrechen. Sprösslinge zuerst besiegen.
Gebietsboss #5 · Wurzeln brechen aus dem Boden.
Echte Spielgrafik
Ruin Walk · The Forgotten World · In Entwicklung

## Alt-Text
Story-Grafik von Ruin Walk vor einem dunklen, gemalten Ruinenwald. Oben „Neu im Feed · Gebietsboss #5“, die Schlagzeile „Der Uralte Baumriese“ und „Wurzeln unterbrechen. Sprösslinge zuerst besiegen.“ Darunter ein Bild aus dem Reel im Handyrahmen: eine Tafel mit einem großen Pixel-Art-Baumriesen und „Wurzeln brechen aus dem Boden.“, darunter die Warnung „Wurzeln · Zauber → Unterbrechen“ und eine Figur in weiß-goldener Rüstung am Baumriesen mit Krone. Unten „Echte Spielgrafik“ und „In Entwicklung“.

## Notizen für Pascal
- Ohne Sticker (per API nicht möglich).
