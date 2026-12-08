---
id: 026
titel: Einzelbild – Kreaturen: Der Kristallhirsch
kanal: instagram
format: post
geplant_fuer: nächster freier Einzelbild-Tag (Di/Do/Fr) oder Ersatz an einem Reel-Tag, solange keine neuen Aufnahmen erlaubt sind (nicht Sonntag 06.12., Pausentag)
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/026_kreatur_kristallhirsch.jpg
bild_url:
veroeffentlicht_am: 2026-12-08 17:37 MEZ (16:37:07 UTC, autonom, instagram:18041537129654470)
link: https://www.instagram.com/p/Dgscu3_jsKD/
---

## Ziel
Speichern und Kommentare: eine seltene Kreatur mit ungewöhnlichem Verhalten vorstellen (sie flieht statt zu kämpfen), Frage an die Community. Nur exportierte Monster- und Item-Sprites, keine Screenshots (Vorgabe Hauptsitzung bis Entscheidung Pascal).

## Faktenprüfung
- Kristallhirsch ist ein seltenes Monster → `index.html` `MOBS.kristallhirsch` `n:'Kristallhirsch'`, `tier:'rare'`, `TIERS.rare.l:'💜 Seltenes Monster'` → live (geprüft 05.12.2026)
- Lebensräume Wald sowie Fels & Berg → `MOBS.kristallhirsch.hab:'wf'`, `HAB.w` / `HAB.f` → live
- Rennt davon, sobald du näher kommst → `ab:'flucht'`, `ABIL.flucht` `['💨','Scheu','Rennt vor dir davon.']`, Bewegungslogik `md.ab==='flucht'&&P&&dist(P,r)<22…` (läuft vom Spieler weg) → live. Entfernung nicht genannt.
- Kämpft nicht / greift nicht an → kein `ag` (greift nicht von selbst an), und Angriffslogik `if(m.ab==='flucht'||…){r.atk=undefined;continue;}` (Scheue Monster schlagen nie zu) → live
- Beute Kristallsplitter → `MOBS.kristallhirsch.drops:[{i:'kristall',…}]`, `ITEMS.kristall.n:'Kristallsplitter'` → live. Keine Prozentzahl genannt.
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_kristallhirsch.png` (Export aus `sprites*.js`) und `items/kristall.png`, Hintergrund `assets/bg_create.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/entwurf-026-027-motive.json`, angesehen 05.12.2026.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Der Kristallhirsch kämpft nicht. Er rennt.

Er ist selten und lebt im Wald und zwischen Felsen. Kommst du ihm zu nah, läuft er davon. Angreifen wird er dich nie, aber stehen bleiben eben auch nicht.

Wer ihn trotzdem stellt, findet Kristallsplitter.

Ruin Walk ist noch in Entwicklung. Jagst du ihm hinterher oder lässt du ihn ziehen?

#ruinwalk #pixelart #gpsrpg #fantasyrpgde #standortspiel

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelart #gpsrpg #fantasyrpgde #standortspiel

## Alt-Text
Pixel-Art-Kreatur vor einem dunklen, gemalten Wald mit Ruinen: groß ein brauner Hirsch mit hellblauem Kristallgeweih und weißem Schwanz, daneben kleiner ein Büschel hellblauer Kristallsplitter. Text oben: „Kreaturen · Wald & Fels. Der Kristallhirsch kämpft nicht. Er rennt davon, sobald du näher kommst. Wer ihn einholt, findet Kristallsplitter.“ Darunter Felder „Selten“, „Scheu“ und „Wald · Fels“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Nur Sprites, keine Screenshots, keine Zahlen (Leben, Entfernung, Dropchance), weil sie sich beim Balancing ändern können.
- Nicht angegeben, in welchen Gebietsstufen seltene Monster auftauchen (nicht nötig, vermeidet Fehler).
