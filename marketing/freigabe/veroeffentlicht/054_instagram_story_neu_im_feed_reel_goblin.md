---
id: 054
titel: Story – Neu im Feed: Reel 040 (Kreatur der Woche #2 Goblin)
kanal: instagram
format: story
geplant_fuer: Mi 23.12.2026, direkt nach Reel 040 (Rhythmus Mi „Neu im Feed“)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/054_story_neu_im_feed_reel_goblin.jpg
bild_url:
veroeffentlicht_am: 2026-12-23 17:38 MEZ (16:38:01 UTC, autonom, instagram-story:18137317774760009)
link: (Story, kein Permalink über /media; 24 h sichtbar, ID instagram-story:18137317774760009)
---

## Ziel
Bindung: bestehende Follower auf das neue Reel „Kreatur der Woche #2“ hinweisen (`13_beitragsmix_serien.md` Abschnitt 2 „Neu im Feed“). Erst posten, wenn 040 veröffentlicht ist. Keine Sticker, keine Links.

## Faktenprüfung
- Goblin, normales Monster → `MOBS.goblin` (`n:'Goblin'`, `tier:'normal'`, `ag:1`) → live (geprüft 23.12.2026)
- „Manchmal schnappt er Münzen und ist weg“ → `MOBS.goblin.ab:'dieb'`, `ABIL.dieb` „Stiehlt Münzen und flieht.“, `monsterHit` (`m.ab==='dieb'&&S.cu>0&&Math.random()<.35`) → live; nicht bei jedem Treffer, daher „Manchmal“; keine Prozentzahl genannt
- Bild = Vorschaubild aus Reel 040 (echte Spielgrafik, Sprite `m_goblin` aus `sprites-export.js`, Testmodus ohne Kartenkacheln, keine echten Orte, Figur Wanderer, keine verborgene Klasse) → live
- Ruin Walk insgesamt → in Entwicklung (Badge „In Entwicklung“, `config.json` `spiel_oeffentlich: false`)

## Text im Bild
Neu im Feed · Reel
Kreatur der Woche #2: Goblin
Manchmal schnappt er Münzen und ist weg.
Kreatur der Woche #2 · Der Goblin klaut deine Münzen.
Echte Spielgrafik
Ruin Walk · The Forgotten World · In Entwicklung

## Alt-Text
Story-Grafik von Ruin Walk vor dunklen Waldruinen. Oben „Neu im Feed · Reel“ und die Schlagzeile „Kreatur der Woche #2: Goblin“, darunter „Manchmal schnappt er Münzen und ist weg.“ In einem Handyrahmen ein Bild aus dem Reel: oben groß ein grüner Pixel-Art-Goblin mit Holzstab und dem Text „Der Goblin klaut deine Münzen.“, darunter auf einer hellen Karte eine Figur mit Kapuze und Schleuder und eine rote Schadenszahl. Unten „Echte Spielgrafik“ und „In Entwicklung“.

## Notizen für Pascal
- Grafik: `marketing/grafiken/story-054-motive.json` (Layout `screenshot`, Format `story`), angesehen 23.12.2026.
- Ohne Sticker (per API nicht möglich). Bitte keinen Link-Sticker ergänzen, solange das Spiel nicht öffentlich ist.
