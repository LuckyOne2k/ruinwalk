---
id: 041
titel: Story – Frage an die Community: Kettengeist – Angriff oder Schutz? (zu Beitrag 029)
kanal: instagram
format: story
geplant_fuer: 2026-12-15, direkt nach 029 (Di, Rhythmus „Frage an die Community“)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/041_story_frage_kettengeist.jpg
bild_url:
veroeffentlicht_am:
link:
---

## Ziel
Kommentare: Frage-Optik als Bild (keine Sticker per API), Antworten sollen als Kommentar unter Beitrag 029. Keine Links, keine Aufforderung zum Spielen.

## Faktenprüfung
- Kettengeist existiert als Monster → `index.html` `MOBS.kettengeist` `n:'Kettengeist'`, `tier:'rare'` → live (geprüft 15.12.2026)
- Jeder Treffer, den er landet, heilt ihn → `MOBS.kettengeist.ab:'saug'`, `ABIL.saug` `['🩸','Aussaugen','Heilt sich mit deinem Blut.']`, `monsterHit`: `else if(m.ab==='saug'){const g=Math.round(h*.5);…}` → live. Anteil nicht genannt.
- Die Frage ist eine Meinungsfrage zum Spielverhalten, keine Zusage, kein Termin.
- Grafik: Vorlage `frage`, Hintergrund `assets/bg_login.jpg`, Logo `assets/logo.png` (echte Spiel-Assets), keine Spielszene behauptet. Motivdatei `marketing/grafiken/story-041-motive.json`, angesehen 15.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Text im Bild
Kreaturen · Deine Meinung
Angriff oder Schutz?
Jeder Treffer des Kettengeists heilt ihn. Antworte mit A oder B unter dem neuen Beitrag.
A Alles auf Angriff
B Lieber gut geschützt
Ruin Walk · The Forgotten World · In Entwicklung

## Alt-Text
Story-Grafik von Ruin Walk vor einem dunklen, gemalten Wald mit Ruinen. Oben das Logo, darunter „Kreaturen · Deine Meinung“ und die Schlagzeile „Angriff oder Schutz?“. Text: „Jeder Treffer des Kettengeists heilt ihn. Antworte mit A oder B unter dem neuen Beitrag.“ Zwei Antwortfelder: A Alles auf Angriff, B Lieber gut geschützt. Unten „In Entwicklung“.

## Notizen für Pascal
- Ohne Sticker (per API nicht möglich). Einen echten Umfrage-Sticker kannst du in der App ergänzen; bitte keinen Link-Sticker.
