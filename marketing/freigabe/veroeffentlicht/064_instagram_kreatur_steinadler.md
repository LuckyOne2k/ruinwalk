---
id: 064
titel: Einzelbild – Kreaturen: Der Steinadler (Fernangriff)
kanal: instagram
format: post
geplant_fuer: Do 31.12.2026, 17:35 (Einzelbild-Tag Do)
status: autonom
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/064_kreatur_steinadler.jpg
bild_url:
veroeffentlicht_am: 2026-12-31T16:36:41Z (17:36 Berlin), instagram:18145511569624452
link: https://www.instagram.com/p/Dhnq-YVldRV/
---

## Ziel
Bindung, Speichern und Kommentare (Einzelbild, Rhythmus Do). Eine seltene, bisher nur im Fels-Karussell 044 kurz erwähnte Kreatur mit eigener Kampfmechanik (Fernangriff). Bewusst ohne Silvester-/Neujahrsbezug, ohne Termine, ohne Zusagen. CTA: Frage A/B, passend zur Story 065.

## Faktenprüfung
Geprüft am 29.12.2026 gegen `origin/main:index.html`.
- Steinadler ist ein seltenes Monster → `MOBS.steinadler` `n:'Steinadler'`, `tier:'rare'`, `TIERS.rare.l:'💜 Seltenes Monster'` → live
- Lebensraum Fels & Berg → `MOBS.steinadler.hab:'f'`, `HAB.f.n:'Fels & Berg'` → live
- Greift von selbst an („Aggressiv“) → `MOBS.steinadler.ag:1` → live
- Fernangriff: greift aus der Entfernung an → `ab:'fern'`, `ABIL.fern` `['🎯','Fernangriff','Greift aus 40 m Entfernung an.']`; Angriffslogik `dist(P,r)>(m.ab==='fern'?40:MELEE)` (greift bis 40 m an statt nur aus Nahkampfdistanz), Verfolgung stoppt bei 30 m (`stopAt=md.ab==='fern'?30:CHASE_STOP`) → live. In Caption/Bild ohne Meterzahl; „Ein paar Schritte Abstand helfen hier nicht“ (stimmt, weil er auf Distanz angreift; weiter als 40 m weg greift er nicht an – daher bewusst „ein paar Schritte“, nicht „Abstand hilft nie“).
- Beute Federn, mit Glück eine Nachtfeder → `MOBS.steinadler.drops` (`feder` 2–3, c .67; `nachtfeder` 1, c .27), `ITEMS.feder.n:'Feder'`, `ITEMS.nachtfeder.n:'Nachtfeder'` → live. Keine Prozentzahl genannt.
- Grafik: Vorlage `klasse`, Sprite `marketing/grafiken/sprites/m_steinadler.png` (Export aus `sprites*.js`), `items/feder.png`, `items/nachtfeder.png`, Hintergrund `assets/bg_create.jpg`, Motivdatei `marketing/grafiken/woche-5301-motive.json`, angesehen 29.12.2026. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau, keine verborgene Klasse.
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Der Steinadler wartet nicht, bis du nah genug bist.

Er ist selten, lebt zwischen Fels und Berg und kommt von selbst auf dich zu. Anders als die meisten Kreaturen greift er aus der Entfernung an. Ein paar Schritte zurück helfen dir hier nicht.

Besiegst du ihn, bleiben Federn zurück, mit Glück auch eine Nachtfeder.

Ruin Walk ist noch in Entwicklung. Wie gehst du ihn an? A schnell heran und zuschlagen, B selbst auf Distanz bleiben.

#ruinwalk #pixelrpg #fantasyrpgde #pixelartgame #gpsrpg

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #fantasyrpgde #pixelartgame #gpsrpg
(Pool Kreaturen nach `09_hashtags_keywords.md`, gegenüber 050 rotiert: #pixelartgame statt #pixelart.)

## Alt-Text
Pixel-Art-Kreatur vor einem dunklen, gemalten Wald mit Ruinen: groß ein brauner Adler mit weißem Kopf und gelbem Schnabel, daneben kleiner eine weiße Feder und eine violette Feder, beschriftet Steinadler, Feder, Nachtfeder. Text oben: „Kreaturen · Fels & Berg. Der Steinadler trifft von fern. Er greift aus der Entfernung an, auch wenn du nicht direkt vor ihm stehst. Zurück bleiben Federn, mit Glück eine Nachtfeder.“ Darunter Felder „Selten“, „Fernangriff“ und „Aggressiv“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Für Do 31.12. vorbereitet (Silvester): bewusst ohne Feiertagsbezug, ohne Jahresrückblick, ohne Zusagen.
- Ohne Zahlen (Reichweite, Leben, Dropchance), weil sie sich beim Balancing ändern können.
