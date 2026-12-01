---
id: 015
titel: Einzelbild – Werkstatt #1: Quest „Jäger“ ohne Bogenzwang
kanal: instagram
format: post
geplant_fuer: 2026-12-01 17:35 (Di, Serie Werkstatt)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/015_werkstatt1_quest_jaeger.jpg
bild_url:
veroeffentlicht_am: 2026-12-01 17:39 MEZ (16:39:38 UTC, autonom, instagram:18122576695995526)
link: https://www.instagram.com/p/DgabdfGDKjY/
---

## Ziel
Bindung und Kommentare: erste Folge der Serie „Werkstatt“ (`13_beitragsmix_serien.md`, Abschnitt 2). Ehrliches Entwickler-Update zu einer kleinen, echten Änderung, die im Spiel angekommen ist. CTA: Wunschfrage (A–D), passend zur Story 016.

## Faktenprüfung
- Quest 3 „Jäger“ verlangte früher „Besiege Rohlinge mit deinem Bogen.“ → alter Stand `QUESTS` q3 `d:'Besiege Rohlinge mit deinem Bogen.'` (Diff in Commit `986d1d6`) → belegt
- Jetzt: „Besiege zwei Monster – dafür reicht schon deine Startwaffe, etwa die Schleuder des Wanderers.“, Ziel `['Monster besiegen','kills',2]` → `index.html` auf `origin/main` (`QUESTS` q3), Commit `986d1d6` vom 23.11.2026 → live
- Live: Commit in `main` über Merge `6964e84` (PR #14), Workflow „Deploy Ruin Walk to Pages“ für `6964e84` am 23.11.2026 und für `7ed3010` am 27.11.2026 erfolgreich (`gh api …/actions/runs?branch=main`, abgefragt 01.12.2026)
- Erfüllte Questziele werden auch beim Laden und nach dem Herstellen erkannt → `checkQuests()` nach `craftGear` und beim Start (`try{checkQuests();}catch(e){}`), Commit `986d1d6` → live
- Spieltests vor jeder Änderung: `pages.yml` deployt nur nach erfolgreichem Baustein `spieltests.yml` (`needs`), Commit `986d1d6` → live (Ablauf, keine Spielfunktion)
- Belohnung im Bild (20 XP, 80 Kupfer) → `QUESTS` q3 `r:{xp:20,kupfer:80}` → live
- Wanderer startet mit Schleuder → Questtext selbst („etwa die Schleuder des Wanderers“) → live
- Nicht erwähnt: Quest-System Paket 2 (Server-Grundgerüst, nicht im Client, nicht live), Datenbank-Korrekturen B-4/B-6, Termine.
- Grafik: Vorlage `screenshot`, echter Screenshot des Quest-Fensters aus dem `main`-Stand (`git archive origin/main`), Testmodus ohne Kartenkacheln (kein Ort sichtbar), Anzeige „Testmodus“ ausgeblendet, Spielstand Wanderer Level 3 mit q1/q2 erledigt, 1 Sieg. Keine Entwickler-Vorschau, keine verborgene Klasse. Datei `marketing/grafiken/screenshots/werkstatt1_quest_jaeger.png`, Motivdatei `marketing/grafiken/werkstatt1-motive.json`, angesehen 01.12.2026.

## Caption Instagram
Werkstatt, Folge 1: Die Quest „Jäger“ verlangt keinen Bogen mehr.

Bisher stand dort: „Besiege Rohlinge mit deinem Bogen.“ Nur startet nicht jeder mit einem Bogen. Der Wanderer zum Beispiel hat eine Schleuder. Jetzt zählen zwei besiegte Monster, egal mit welcher Waffe.

Zwei kleine Dinge kamen gleich mit: Ist ein Questziel schon erfüllt, erkennt das Spiel das jetzt auch beim Laden und direkt nach dem Herstellen. Und jede Änderung muss erst alle automatischen Spieltests bestehen, bevor sie ins Spiel kommt.

Ruin Walk ist noch in Entwicklung. Was soll als Nächstes besser werden? A Quests, B Herstellen, C Kämpfe gegen Bosse, D Klassen und Pfade.

#ruinwalk #devlogde #indiedevde #indiegamedev #pixelrpg

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #devlogde #indiedevde #indiegamedev #pixelrpg
(Pool Indie/Entwicklung nach `09_hashtags_keywords.md`, Beispiel-Set Dev-Update plus #pixelrpg.)

## Alt-Text
Grafik vor einem dunklen, gemalten Wald mit Ruinen. Oben: „Werkstatt #1. Kein Bogen mehr nötig. Die Quest ‚Jäger‘ schaffst du jetzt mit deiner Startwaffe.“ Darunter ein Handy-Ausschnitt aus dem Spiel: Level 3, Lebens- und Energieleiste, Gebietsstufe 1, das Quest-Fenster mit der aktiven Quest „Jäger: Besiege zwei Monster – dafür reicht schon deine Startwaffe, etwa die Schleuder des Wanderers. Monster besiegen 1/2. Belohnung 20 XP und 80 Kupfer.“ Unten „Echter Ausschnitt aus dem Quest-Fenster“ und der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Erste Werkstatt-Folge. Die Änderung ist seit 23.11. live (etwas älter als 7 Tage); in den letzten 7 Tagen kam auf `main` nur Server-Arbeit an, die noch nicht im Spiel ist. Deshalb bewusst kein Wort zum neuen Quest-System.
