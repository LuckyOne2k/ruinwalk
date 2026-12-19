---
id: 043
titel: Story – Neu im Feed: Reel 042 (Levelaufstieg #2, erster Pfad)
kanal: instagram
format: story
geplant_fuer: Sa 19.12.2026, direkt nach Reel 042 (Rhythmus Sa „Neu im Feed“)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/043_story_neu_im_feed_levelaufstieg2.jpg
bild_url:
veroeffentlicht_am: 2026-12-19T16:39:33.827Z (autonom, instagram-story:18122358581044710)
link: (Story, kein Permalink über /media; 24 h sichtbar, ID instagram-story:18122358581044710)
---

## Ziel
Bindung: auf das neue Reel „Levelaufstieg #2“ hinweisen (`13_beitragsmix_serien.md` Abschnitt 2 „Neu im Feed“). Keine Sticker, keine Links.

## Faktenprüfung
- Erste Pfadstufe mit Level 15 → `UP_LV=[15,30,50]`, Fenster `openSheet('up')` („Klassenentwicklung“, „Wähle deinen Pfad“, „Die Entscheidung ist dauerhaft.“) → live (Beleg aus Reel 042, geprüft auf `origin/main` 15.12.2026)
- Drei Pfade je Grundklasse, Bogenschütze: Scharfschütze, Jäger, Fallensteller → `PATHS.scharf/jaeger/falle` mit `b:'bogen'` → live
- Jäger mit Fähigkeit „Wolf, fass!“, Scharfschütze mit „Durchschlag“ → `PATHS.jaeger.st[0].sk`, `PATHS.scharf.st[0].sk` → live
- Aufgaben der „Prüfung der Wege“ (erste Stufe, `UPQ[0]`) im Bild sichtbar; nicht die dritte Stufe → zulässig
- Bild = Einzelbild bei 5,5 s aus Reel 042 (echte Spielgrafik, Testmodus ohne Kartenkacheln, keine echten Orte, keine Entwickler-Vorschau); dritte Stufe nur als „?“ → Regel Pascal 20./21.11.2026
- Ruin Walk insgesamt → in Entwicklung (Badge „In Entwicklung“, `config.json` `spiel_oeffentlich: false`)

## Text im Bild
Neu im Feed · Reel
Levelaufstieg #2: Der erste Pfad
Level 15. Drei Pfade. Welchen nimmst du?
Echte Spielgrafik
Ruin Walk · The Forgotten World · In Entwicklung

## Alt-Text
Story-Grafik von Ruin Walk vor dunklen Waldruinen. Oben „Neu im Feed · Reel“ und die Schlagzeile „Levelaufstieg #2: Der erste Pfad“, darunter „Level 15. Drei Pfade. Welchen nimmst du?“. In einem Handyrahmen das Fenster „Klassenentwicklung“ aus dem Spiel mit drei erfüllten Aufgaben und der Auswahl „Wähle deinen Pfad“: Scharfschütze mit Durchschlag und Jäger mit „Wolf, fass!“, jeweils mit einem Fragezeichen für die dritte Stufe. Unten „Echte Spielgrafik“ und „In Entwicklung“.

## Notizen für Pascal
- Grafik: `marketing/grafiken/story-043-motive.json` (Layout `screenshot`, Format `story`), Screenshot `marketing/grafiken/screenshots/042_reel_pfadwahl.jpg`, angesehen 19.12.2026.
- Ohne Sticker (per API nicht möglich). Bitte keinen Link-Sticker ergänzen, solange das Spiel nicht öffentlich ist.
