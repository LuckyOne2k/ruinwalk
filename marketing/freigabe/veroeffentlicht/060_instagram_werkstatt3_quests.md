---
id: 060
titel: Einzelbild – Werkstatt #3: Tages- und Wochenquests
kanal: instagram
format: post
geplant_fuer: Di 29.12.2026, 17:35 (Serie Werkstatt)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/060_werkstatt3_quests.jpg
bild_url:
veroeffentlicht_am: 2026-12-29 17:36 MEZ (16:36:32 UTC, autonom, instagram:18083762861752697)
link: https://www.instagram.com/p/DhihW96gJ90/
---

## Ziel
Bindung und Kommentare: dritte Folge der Serie „Werkstatt“ (`13_beitragsmix_serien.md`, Abschnitt 2). Ehrliches Entwickler-Update zu einer Funktion, die live ist, aber im Feed noch nicht vorkam: Tages- und Wochenquests vom Server. CTA: Frage A/B/C, passend zur Story 062.

## Faktenprüfung
Geprüft am 27.12.2026 gegen `origin/main` (Spielcode `index.html`, `supabase/`, `docs/`).
- Tages- und Wochenquests im Questfenster → `qsHTML` (Überschriften „☀️ Tagesquests“, „🌙 Wochenquests“), `qsComplete` → RPC `quest_complete` → live: Client seit Quest-Paket 3c/3d auf `main` (Merge `3b64283`, 10.12.2026, Pages-Deploy bei Push auf `main`), Server-Teil laut `docs/QUEST_LIVEGANG.md` am 11.12.2026 auf Produktion eingespielt (B4, Q1–Q4, Katalog v1)
- Je drei Tagesquests und drei Wochenquests → `docs/QUEST_KATALOG_V1_ENTWURF.md` („je Periode **3** Quests“, `quest_rotation_wahl`), Praxistest `docs/QUEST_PRAXISTEST.md` Nr. 3 („3 Tages- + 3 Wochenquests“) → live
- Nur für Charaktere in der Cloud, Fortschritt zählt erst nach dem Speichern → Client-Hinweise „Tages- und Wochenquests starten, sobald dein Fortschritt in der Cloud gespeichert ist.“ und „Fortschritt zählt, sobald er in der Cloud gespeichert ist.“ (`qsHTML`) → live
- Der Server prüft den Fortschritt vor der Belohnung → `quest_complete` lehnt mit `quest_not_ready` ab, Praxistest Nr. 4 und 12 (Ratenbremse, Manipulation ohne Gutschrift) → live; keine Details zur Prüfung genannt
- Beispielaufgaben → `supabase/quest_katalog_v1.sql`: `tg:heilkraut` „Heilkraut pflücken“, `tg:holzschlag` „Bäume fällen“, `tg:seltene_faehrte` „Seltenes Monster besiegen“, `wo:weite_wege` (Strecke) → live
- Belohnung Erfahrung und Kupfer, bei manchen Quests Gegenstände (z. B. Heiltrank, Holz, Heilkraut) → Katalog `belohnung` (`xp`, `kupfer`, `items`, z. B. `tg:jagd_am_weg` `trank:1`, `tg:erzader` `holz:3`, `tg:heiltrank` `kraut:3`), `giveReward`/`rewardText` → live; keine Zahlen genannt
- Grafik: Vorlage `klasse`, echte Item-Sprites `items/kraut.png`, `items/holz.png`, `items/trank.png`, `items/kupfer.png` (Namen aus `ITEMS`: Heilkraut, Holz, Heiltrank; Kupfer = Münze), Hintergrund `assets/bg_create.jpg`, Motivdatei `marketing/grafiken/werkstatt3-motive.json`, angesehen 27.12.2026. Kein Screenshot, kein Ort, keine verborgene Klasse.
- Nicht erwähnt: Levelbremse (Q5), Periodenwechsel-Uhrzeit, Fristen, Mengen/Zahlen, Konto/Anmeldung, Termine, Feiertage.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Werkstatt, Folge 3: Jeden Tag warten neue Aufgaben.

Jeder Charakter, der in der Cloud gespeichert ist, bekommt drei Tagesquests und drei Wochenquests. Mal heißt es Heilkraut pflücken, mal Bäume fällen, mal ein seltenes Monster aufspüren.

Als Belohnung gibt es Erfahrung und Kupfer, bei manchen Quests auch Rohstoffe oder einen Heiltrank.

Hinter den Kulissen prüft der Server deinen Fortschritt, bevor die Belohnung kommt. Es zählt, was gespeichert ist.

Ruin Walk ist noch in Entwicklung. Welche Aufgabe magst du am liebsten? A sammeln, B kämpfen, C weit laufen.

#ruinwalk #devlogde #indiedevde #indiegamedev #standortspiel

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #devlogde #indiedevde #indiegamedev #standortspiel
(Pool Indie/Entwicklung, rotiert gegenüber Werkstatt #2: #standortspiel statt #gpsrpg.)

## Alt-Text
Grafik vor einem dunklen, gemalten Wald mit Ruinen. Oben: „Werkstatt #3. Jeden Tag neue Aufgaben. Drei Tagesquests, drei Wochenquests. Belohnung: Erfahrung, Kupfer, manchmal mehr.“ Darunter vier Pixel-Art-Gegenstände aus dem Spiel: ein grünes Heilkraut mit weißer Blüte, zwei Holzscheite, ein rosa Heiltrank und eine Kupfermünze. Zwei Felder „Tagesquests“ mit Sonne und „Wochenquests“ mit Mond. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Thema: Tages-/Wochenquests sind seit 11.12. live, kamen im Feed aber noch nicht vor. Auf `main` gab es seit 19.12. nur Doku-Änderungen, daher kein neueres Werkstatt-Thema.
- Rückfragen wie „Wie komme ich an ein Konto?“ wären heikel (Zugang) → werden nicht beantwortet, sondern gemeldet.
