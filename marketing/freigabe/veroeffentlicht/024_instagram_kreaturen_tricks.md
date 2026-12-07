---
id: 024
titel: Einzelbild – Kreaturen: Vier Kreaturen, vier Tricks
kanal: instagram
format: post
geplant_fuer: nächster freier Einzelbild-Tag (Di/Do/Fr) oder Ersatz an einem Reel-Tag, solange keine neuen Aufnahmen erlaubt sind
status: veroeffentlicht
freigegeben_von:
freigegeben_am:
bild: marketing/grafiken/entwuerfe/024_kreaturen_tricks.jpg
bild_url:
veroeffentlicht_am: 2026-12-07 17:36 MEZ (16:36:41 UTC), instagram:17960974077295991
link: https://www.instagram.com/p/Dgp35XsEQ1s/
---

## Ziel
Kommentare und Speichern: zeigen, dass Monster unterschiedliche Fähigkeiten haben (Spieltiefe), Frage an die Community. Nur exportierte Monster-Sprites, keine Screenshots (Vorgabe Hauptsitzung bis Entscheidung Pascal).

## Faktenprüfung
- Goblin stiehlt Münzen und flieht → `index.html` `MOBS.goblin` `ab:'dieb'`, `ABIL.dieb` „Diebstahl – Stiehlt Münzen und flieht.“ → live (geprüft 04.12.2026, erneut 07.12.2026: index.html Z. 321–340, HAB Z. 319)
- Waldspinne vergiftet → `MOBS.waldspinne` `ab:'gift'`, `ABIL.gift` „Gift – Vergiftet dich: Schaden über Zeit.“ → live
- Riesenkäfer hat einen Panzer und nimmt weniger Schaden → `MOBS.kaefer` `n:'Riesenkäfer'`, `ab:'panzer'`, `ABIL.panzer` „Panzer – Nimmt 35 % weniger Schaden.“ → live. Prozentzahl nicht genannt.
- Feldhase rennt davon → `MOBS.hase` `n:'Feldhase'`, `ab:'flucht'`, `ABIL.flucht` „Scheu – Rennt vor dir davon.“ → live
- Lebensräume in der Caption: Goblin `hab:'fr'` (Fels & Berg, Ruinen & Siedlung), Waldspinne `hab:'w'` (Wald), Riesenkäfer `hab:'wg'` (Wald, Wiese & Feld), Feldhase `hab:'g'` (Wiese & Feld) → `HAB` → live
- Grafik: Vorlage `klasse`, Sprites `marketing/grafiken/sprites/m_goblin.png`, `m_waldspinne.png`, `m_kaefer.png`, `m_hase.png` (Export aus `sprites*.js`), Hintergrund `assets/bg_create.jpg`. Kein Screenshot, kein Testmodus, keine Entwickler-Vorschau. Motivdatei `marketing/grafiken/entwurf-023-024-motive.json`, angesehen 04.12.2026 (Titel „Jede hat ihren eigenen Trick“ verworfen, weil nicht jedes Monster eine Fähigkeit hat, z. B. `MOBS.rohling`).
- Ruin Walk insgesamt → in Entwicklung (Badge, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Vier Kreaturen, vier Tricks. Welcher nervt dich am meisten?

🪙 Der Goblin klaut dir Münzen und haut ab.
☠️ Die Waldspinne vergiftet dich, der Schaden läuft weiter.
🛡️ Der Riesenkäfer steckt dank Panzer weniger ein.
💨 Der Feldhase rennt davon, bevor du zuschlägst.

Wo du ihnen begegnest, hängt vom Lebensraum ab: Spinnen im Wald, Hasen auf der Wiese, Goblins zwischen Fels und Ruinen.

Ruin Walk ist noch in Entwicklung. Schreib uns: Goblin, Spinne, Käfer oder Hase?

#ruinwalk #pixelrpg #rpg #pixelartgame #gpsgame

## Text Facebook
(nicht geplant, Facebook nicht in `erlaubte_kanaele`)

## Hashtags
#ruinwalk #pixelrpg #rpg #pixelartgame #gpsgame

## Alt-Text
Vier Pixel-Art-Kreaturen vor einem dunklen, gemalten Wald mit Ruinen: groß ein grüner Goblin mit gelben Augen und einem gebogenen Holzstab, daneben kleiner eine braune Spinne mit rotem Fleck, ein grüner Käfer und ein weißer Hase, beschriftet Goblin, Waldspinne, Riesenkäfer, Feldhase. Text oben: „Kreaturen. Vier Kreaturen, vier Tricks. Gift, Panzer, Diebstahl oder Flucht. Schau genau hin, bevor du zuschlägst.“ Darunter Felder „Diebstahl“, „Gift“, „Panzer“, „Scheu“. Unten der Hinweis „In Entwicklung“.

## Notizen für Pascal
- Nur Sprites, keine Screenshots, keine Zahlen (Panzer-Prozent, Schaden), weil sie sich beim Balancing ändern können.
