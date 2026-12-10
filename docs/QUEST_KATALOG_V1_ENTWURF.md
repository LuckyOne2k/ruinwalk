# Questkatalog v1 – Tages- und Wochenquests (Entwurf)

Stand 10.12.2026 · Zweig `quest/katalog-entwurf` (Basis Paket 3d, `c63d043`) · **Entwurf: nicht committet, nicht eingespielt, nicht live.**
Auftrag Pascal: „lass die Quests entwerfen“. Erstellt von `rw-welt-ki`. Belohnungen und Mengen von `rw-gamedesign` geprüft und angepasst (§12); Pascals Freigabe fehlt noch.
Grundlage: `supabase/schema.sql` (Quests Paket 2–3d), `docs/QUEST_PAKET3A_BERICHT.md` bis `docs/QUEST_PAKET3D_BERICHT.md`, `index.html` (Spieldaten per Export `ruinwalk-balancing`), Markenleitfaden `ruinwalk-marke`.

**Ergebnis kurz:** 24 Quests – **15 Tagesquests, 9 Wochenquests**, dazu je Quest ein Pooleintrag für die Rotation. Alle Ziele stehen in der Positivliste `quest_raten`, alle Belohnungen bestehen `quest_belohnung_ok`. Die Einspieldatei läuft lokal auf PG16 und PG17 fehlerfrei. Mit dem echten Katalog sind auf jeder Stufe 1–5 je 6 Quests aktivierbar und am Ziel abschließbar, die Gutschrift entspricht dem Katalog.

## 1. Grundlage aus Schema und Client (geprüft)

| Thema | Fundstelle | Für den Katalog heißt das |
|---|---|---|
| Format `quest_defs` | `quest_ziele_ok`, Tabelle `quest_defs` | `ziele` = Liste `{typ, basis, faktor?, text}`; `faktor` genau 5 Zahlen > 0; weitere Felder erlaubt. `texte` = Objekt; der Client liest `texte.titel`, `texte.text` und `ziele[].text` (`qsHTML`, `qsLabel`) |
| Zielmenge | `quest_menge` | `ceil(basis × faktor[stufe])`, mindestens 1; ohne `faktor` = `basis` |
| Queststufe | `quest_stufe`, `quest_aktivieren` | aus dem **bestätigten Level** (1/8/16/26/38), **nicht** aus dem Ort |
| Rotation | `quest_rotation_wahl` | je Periode **3** Quests, gewichtet, deterministisch, zuerst ohne die 3 der Vorperiode |
| Perioden | `quest_periode_datum` | Tag ab 09:00 Berliner Zeit, Woche ab Montag 09:00 |
| Positivliste | `quest_raten` | `kills`, `kt.*`, `nodes.*` (6), `col.*` (25), `crafted.{axt,spitzhacke,trank,rune0,rune1}`, `walk` mit Rate je Stunde |
| Belohnung | `quest_belohnung_grenzen`, `quest_belohnung_ok` | nur `xp`, `kupfer`, `items`; Zahl (gegen die Grenze der Stufe 1) oder 5er-Liste; Items nur aus fester Liste, Tag: Heiltrank ≤ 3; höchstens 3 Arten |
| Fortschritt | Paket 3a/3b | nur bestätigte Zähler minus Startstand bei Aktivierung; zählt erst nach dem Speichern in der Cloud |
| Gebietsstufe am Ort | `effBand`, `BAND_MIN` (index.html) | Heimat + Nachbarregionen immer Stufe 1. Elite erst ab Gebietsstufe 2, Boss ab 3, Gebietsboss ab 4 |

**Folge der letzten Zeile:** Ein Spieler mit Queststufe 5, der nur rund um die Heimat spielt, trifft nur Monster der Gebietsstufe 1 – also keine Elite und keine Bosse. Deshalb verwendet v1 **nur Ziele, die im Heimatring auf jeder Stufe vorkommen**: alle Siege, seltene Monster, Fundorte, Beute aus normalen und seltenen Monstern, Handwerk, Strecke. `kt.elite`, `kt.boss`, `kt.area` und die seltenen Materialien (Silberfell, Kristall, Herzen …) sind bewusst nicht enthalten.

## 2. Mindestanzahl aus der Rotation

- Je Periode werden 3 Quests gezogen, bevorzugt **ohne die 3 der Vorperiode**.
- Mit **6** Vorlagen bleiben jeweils genau die 3 anderen übrig → starrer Wechsel A, B, A, B. Ab **7** entsteht überhaupt Auswahl.
- Mit N Vorlagen kommt eine Quest im Mittel an 3/N der Perioden vor. Ziel „dieselbe Tagesquest höchstens etwa zweimal in der Woche“ ⇒ 3/N ≤ ~0,2 ⇒ **N ≥ 15**. Ziel „dieselbe Wochenquest höchstens jede dritte Woche“ ⇒ 3/N ≤ ~0,35 ⇒ **N ≥ 9**.
- Gewählt: **15 Tages- und 9 Wochenquests** (Richtwert 12–20 bzw. 6–10). Simulation über 364 Tage und 52 Wochen siehe §6.

## 3. Katalog

Spalten: Faktor in der Reihenfolge Stufe 1–5; Zahlen in Klammern hinter Titel und Text = Zeichenzahl (Ziel ≤ 24 bzw. ≤ 90). Mengen und Belohnungen je Stufe sind **aus der Datenbank** berechnet (`quest_menge`, `quest_belohnung_stufe`), nicht von Hand.
Die Zieltexte („Monster besiegen“ …) stehen als `ziele[].text` im Katalog und erscheinen im Questmenü.

### Tagesquests (15)

| Schlüssel | Art · Gewicht | Titel | Text | Ziele (Basis × Faktor S1–S5) | Menge S1 / S2 / S3 / S4 / S5 | Belohnung S1 / S2 / S3 / S4 / S5 | Begründung |
|---|---|---|---|---|---|---|---|
| `tg:jagd_am_weg` | Kampf · 10 | Jagd am Wegrand (15) | Kreaturen streifen nah an deinen Wegen. Halte sie fern. (55) | `kills` 8 × [1; 1; 1,1; 1,1; 1,2] („Monster besiegen“) | `kills` 8 / 8 / 9 / 9 / 10 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 + 1× Heiltrank (`trank`) | Kern-Kampfquest. ~1 Ausflug (A1: ~10 Siege). Monster gibt es in jedem Lebensraum und auf jeder Stufe im Heimatring. |
| `tg:seltene_faehrte` | Kampf · 8 | Seltene Fährte (14) | Etwas Seltenes zieht durch die Wildnis. Finde es und stell dich ihm. (68) | `kt.rare` 1 („Seltenes Monster besiegen“) | `kt.rare` 1 / 1 / 1 / 1 / 1 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 | Seltene Monster ab Gebietsstufe 1 (`BAND_MIN.rare = 1`), 12 % je Zelle, in allen Lebensräumen. Erwartet ~2 in Reichweite je Ausflug. |
| `tg:felle` | Kampf · 8 | Warme Felle (11) | Fell wärmt und schützt. Hol es dir von den Kreaturen der Wildnis. (65) | `col.fell` 3 × [1; 1; 1; 1,15; 1,15] („Fell erbeuten“) | `col.fell` 3 / 3 / 3 / 4 / 4 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 | Fell ist die häufigste Beute (0,27–0,39 je Sieg in Wald/Wiese/Siedlung, Fels 0,18, **Sumpf 0**). 3–4 Felle ≈ 8–15 Siege; in reinem Sumpf nicht lösbar (rw-gamedesign). |
| `tg:streifzug` | Gemischt · 10 | Streifzug (9) | Geh deine Runde und stell dich dem, was dir begegnet. (53) | `walk` 800 × [1; 1; 1,1; 1,1; 1,2] („Meter gehen“)<br>`kills` 4 × [1; 1; 1,1; 1,1; 1,2] („Monster besiegen“) | `walk` 800 / 800 / 880 / 880 / 960<br>`kills` 4 / 4 / 5 / 5 / 5 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 | Gehen + kämpfen in einem kurzen Ausflug (≤ 1 km). Mischquest gegen reine Kampf- oder Sammeltage. |
| `tg:wegesrand` | Sammeln · 10 | Was am Weg liegt (16) | Äste und Steine – aus Kleinem wird Werkzeug. (44) | `nodes.stock` 4 × [1; 1; 1,25; 1,5; 1,5] („Äste sammeln“)<br>`nodes.stein` 3 × [1; 1; 1,25; 1,5; 1,5] („Kleine Steine sammeln“) | `nodes.stein` 3 / 3 / 4 / 5 / 5<br>`nodes.stock` 4 / 4 / 5 / 6 / 6 | XP 8 / 25 / 45 / 70 / 95<br>Kupfer 8 / 10 / 15 / 22 / 34 + 3× Ranke (`ranke`) | Ast und Stein kommen in allen Lebensräumen häufig vor (0,47–1,39 je Zelle). Leichteste Quest, gut für Einsteiger. |
| `tg:heilkraut` | Sammeln · 6 | Heilkraut (9) | Auf wilden Wiesen wächst Heilung. Pflück, was du findest. (57) | `nodes.kraut` 3 × [1; 1; 1; 1,3; 1,3] („Heilkraut pflücken“) | `nodes.kraut` 3 / 3 / 3 / 4 / 4 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 | Kraut stark in Wiese/Wald/Sumpf, schwach in Siedlung (0,26) und Fels (0,13) → geringeres Gewicht. |
| `tg:holzschlag` | Sammeln · 6 | Holzschlag (10) | Alte Bäume geben gutes Holz. Nimm deine Axt mit. (48) | `nodes.baum` 3 × [1; 1; 1; 1,3; 1,3] („Bäume fällen“) | `nodes.baum` 3 / 3 / 3 / 4 / 4 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 + 3× Kleiner Stein (`stein`) | Braucht Holzfälleraxt (Rezept billig, Story-Quest „Erste Schritte“). Baum stark im Wald, schwach in Fels/Wiese/Siedlung → geringeres Gewicht. |
| `tg:erzader` | Sammeln · 6 | Erzader (7) | Unter Fels und Trümmern liegt Eisen. Schlag es frei. (52) | `nodes.erz` 3 × [1; 1; 1; 1,3; 1,3] („Eisenerz abbauen“) | `nodes.erz` 3 / 3 / 3 / 4 / 4 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 + 3× Holz (`holz`) | Braucht Spitzhacke. Erz stark in Fels/Siedlung, schwach in Wald/Wiese/Sumpf → geringeres Gewicht. |
| `tg:ranken` | Sammeln · 6 | Ranken (6) | Ranken halten zusammen, was sonst zerfällt. Sammle sie. (55) | `nodes.ranke` 4 × [1; 1; 1,25; 1,5; 1,5] („Ranken sammeln“) | `nodes.ranke` 4 / 4 / 5 / 6 / 6 | XP 8 / 25 / 45 / 70 / 95<br>Kupfer 8 / 10 / 15 / 22 / 34 + 3× Stock (`stock`) | Ranke überall außer Fels (0,2) gut verfügbar. Liefert Material für Rune und Werkzeug. |
| `tg:heiltrank` | Handwerk · 8 | Trank für unterwegs (19) | Braue einen Heiltrank, bevor du ihn brauchst. (45) | `crafted.trank` 1 × [1; 1; 2; 2; 2] („Heiltrank herstellen“) | `crafted.trank` 1 / 1 / 2 / 2 / 2 | XP 8 / 25 / 45 / 70 / 95<br>Kupfer 8 / 10 / 15 / 22 / 34 + 3× Heilkraut (`kraut`) | Rezept: 3 Heilkraut je Trank (auch beim Händler kaufbar). Belohnung gibt das Kraut zurück. Ab Stufe 3 zwei Tränke. |
| `tg:schmiederune` | Handwerk · 8 | Runenarbeit (11) | Fertige eine Schmiederune. Sie stützt deine nächste Verbesserung. (65) | `crafted.rune0` 1 („Schmiederune herstellen“) | `crafted.rune0` 1 / 1 / 1 / 1 / 1 | XP 8 / 25 / 45 / 70 / 95<br>Kupfer 8 / 10 / 15 / 22 / 34 | Rezept: 4 Ranke, 3 Stein, 2 Heilkraut. Feste Menge 1 – Aufwand hängt nicht vom Level ab. Auch zu Hause aus dem Vorrat lösbar → Belohnung „leicht“ (rw-gamedesign). |
| `tg:kraeutersud` | Handwerk · 6 | Kräutersud (10) | Pflück Heilkraut und koch daraus einen Trank. (45) | `nodes.kraut` 2 („Heilkraut pflücken“)<br>`crafted.trank` 1 („Heiltrank herstellen“) | `nodes.kraut` 2 / 2 / 2 / 2 / 2<br>`crafted.trank` 1 / 1 / 1 / 1 / 1 | XP 8 / 25 / 45 / 70 / 95<br>Kupfer 8 / 10 / 15 / 22 / 34 | Sammeln + Herstellen verbunden. Feste kleine Mengen (≈ 0,3 Ausflüge) → Belohnung „leicht“ (rw-gamedesign). |
| `tg:ruhiger_gang` | Wandern · 8 | Ruhiger Gang (12) | Geh deinen Weg in Ruhe. Schau auf die Straße, nicht nur auf die Karte. (70) | `walk` 1500 × [1; 1; 1,1; 1,1; 1,2] („Meter gehen“) | `walk` 1.500 / 1.500 / 1.650 / 1.650 / 1.800 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 | 1,5–1,8 km ≈ 20–27 min Gehen. Text mit Sicherheitshinweis (Straße statt Karte). |
| `tg:pfadfinder` | Wandern · 8 | Pfadfinder (10) | Folge deinen Wegen und nimm mit, was am Rand wächst. (52) | `walk` 1000 × [1; 1; 1,1; 1,1; 1,2] („Meter gehen“)<br>`nodes.ranke` 2 („Ranken sammeln“)<br>`nodes.stock` 2 („Äste sammeln“) | `walk` 1.000 / 1.000 / 1.100 / 1.100 / 1.200<br>`nodes.ranke` 2 / 2 / 2 / 2 / 2<br>`nodes.stock` 2 / 2 / 2 / 2 / 2 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 | Gehen mit kleinem Sammelauftrag; Ranken/Äste fallen unterwegs an. |
| `tg:jaeger_sammler` | Gemischt · 10 | Jäger und Sammler (17) | Halte die Wildnis in Schach und sammle unterwegs Steine. (56) | `kills` 5 × [1; 1; 1,1; 1,1; 1,2] („Monster besiegen“)<br>`nodes.stein` 3 × [1; 1; 1,25; 1,5; 1,5] („Kleine Steine sammeln“) | `kills` 5 / 5 / 6 / 6 / 6<br>`nodes.stein` 3 / 3 / 4 / 5 / 5 | XP 10 / 35 / 60 / 90 / 125<br>Kupfer 10 / 12 / 20 / 30 / 45 | Kampf + Sammeln, beide häufig in jedem Lebensraum. |

### Wochenquests (9)

| Schlüssel | Art · Gewicht | Titel | Text | Ziele (Basis × Faktor S1–S5) | Menge S1 / S2 / S3 / S4 / S5 | Belohnung S1 / S2 / S3 / S4 / S5 | Begründung |
|---|---|---|---|---|---|---|---|
| `wo:grosse_jagd` | Kampf · 10 | Die große Jagd (14) | Eine Woche, viele Kreaturen. Zeig der Wildnis, wer hier wandert. (64) | `kills` 30 × [1; 1; 1,1; 1,1; 1,2] („Monster besiegen“) | `kills` 30 / 30 / 33 / 33 / 36 | XP 55 / 190 / 325 / 485 / 675<br>Kupfer 55 / 65 / 110 / 160 / 245 + 3× Heiltrank (`trank`) | 30–36 Siege ≈ 3–4 Ausflüge. Grenze ist die Monsterdichte, deshalb nur leicht skaliert. |
| `wo:seltene_beute` | Kampf · 8 | Seltene Beute (13) | Seltene Kreaturen verbergen sich gut. Spür sie auf und besiege sie. (67) | `kt.rare` 3 × [1; 1; 1; 1,3; 1,3] („Seltene Monster besiegen“) | `kt.rare` 3 / 3 / 3 / 4 / 4 | XP 55 / 190 / 325 / 485 / 675<br>Kupfer 55 / 65 / 110 / 160 / 245 + 1× Gewöhnliche Schmiederune (`rune0`) | 3–4 seltene Monster ≈ 3–4 Ausflüge. Einige fliehen (`ab:flucht`) → kleine Menge. |
| `wo:weite_wege` | Wandern · 8 | Weite Wege (10) | Viele kurze Wege ergeben einen langen. Geh sicher und bei Tageslicht. (69) | `walk` 6000 × [1; 1; 1,1; 1,2; 1,25] („Meter gehen“) | `walk` 6.000 / 6.000 / 6.600 / 7.200 / 7.500 | XP 40 / 140 / 240 / 360 / 500<br>Kupfer 40 / 48 / 80 / 120 / 180 + 2× Heiltrank (`trank`) | 6–7,5 km in 7 Tagen ≈ 0,9–1,1 km am Tag. Text: sicher und bei Tageslicht. |
| `wo:kraeuterkunde` | Handwerk · 6 | Kräuterkunde (12) | Sammle Heilkraut und braue Tränke für schwere Kämpfe. (53) | `nodes.kraut` 6 × [1; 1; 1,2; 1,2; 1,4] („Heilkraut pflücken“)<br>`crafted.trank` 3 × [1; 1; 1; 1,3; 1,3] („Heiltränke herstellen“) | `nodes.kraut` 6 / 6 / 8 / 8 / 9<br>`crafted.trank` 3 / 3 / 3 / 4 / 4 | XP 40 / 140 / 240 / 360 / 500<br>Kupfer 40 / 48 / 80 / 120 / 180 + 6× Heilkraut (`kraut`) | 6–9 Kraut aus Fundorten (Siedlung ~3 Ausflüge, reiner Fels deutlich mehr → Gewicht 6); Tränke auch aus gekauftem Kraut. Belohnung gibt 6 Kraut zurück. |
| `wo:holz_und_eisen` | Sammeln · 6 | Holz und Eisen (14) | Axt und Spitzhacke wollen Arbeit. Fäll Bäume, brich Erz. (56) | `nodes.baum` 5 × [1; 1; 1,2; 1,2; 1,4] („Bäume fällen“)<br>`nodes.erz` 5 × [1; 1; 1,2; 1,2; 1,4] („Eisenerz abbauen“) | `nodes.erz` 5 / 5 / 6 / 6 / 7<br>`nodes.baum` 5 / 5 / 6 / 6 / 7 | XP 40 / 140 / 240 / 360 / 500<br>Kupfer 40 / 48 / 80 / 120 / 180 + 1× Gewöhnliche Schmiederune (`rune0`) | Zwei Werkzeuge, zwei Lebensraum-Schwerpunkte (Baum: Wald, Erz: Fels/Siedlung). Wiese ist der ungünstigste Fall (~3–4 Ausflüge) → Gewicht 6. |
| `wo:werkstatt` | Handwerk · 8 | Die Werkstatt (13) | Werkzeug bricht, Runen helfen. Stell her, was du brauchst. (58) | `crafted.rune0` 2 („Schmiederunen herstellen“)<br>`crafted.axt` 1 („Holzfälleraxt herstellen“)<br>`crafted.spitzhacke` 1 („Spitzhacke herstellen“) | `crafted.axt` 1 / 1 / 1 / 1 / 1<br>`crafted.rune0` 2 / 2 / 2 / 2 / 2<br>`crafted.spitzhacke` 1 / 1 / 1 / 1 / 1 | XP 30 / 105 / 180 / 270 / 375<br>Kupfer 30 / 35 / 60 / 90 / 135 + 8× Ranke (`ranke`), 8× Kleiner Stein (`stein`) | Alle Rezepte aus Grundstoffen (kaufbar). Feste Mengen, ohne Gehen lösbar → Belohnung „Woche leicht“ (rw-gamedesign). Belohnung ersetzt Ranken und Steine. |
| `wo:trophaeen` | Kampf · 8 | Trophäen der Wildnis (20) | Fell und Feder erzählen von deinen Kämpfen. Aaskrähen ziehen überall umher. (75) | `col.fell` 6 × [1; 1; 1; 1,15; 1,15] („Fell erbeuten“)<br>`col.feder` 2 („Federn erbeuten“) | `col.fell` 6 / 6 / 6 / 7 / 7<br>`col.feder` 2 / 2 / 2 / 2 / 2 | XP 40 / 140 / 240 / 360 / 500<br>Kupfer 40 / 48 / 80 / 120 / 180 | 6–7 Fell; Feder (Aaskrähe, `hab:*`) in jedem Lebensraum, aber nur 0,05–0,09 je Sieg → feste Menge 2 (≈ 25–40 Siege, deckt sich mit Jagdquests). |
| `wo:fremde_pfade` | Lebensräume · 5 | Fremde Pfade (12) | Jede Wildnis gibt anderes. Verlass die bekannten Wege – bei Tag. (64) | `col.gift` 1 („Giftdrüse erbeuten“)<br>`col.knochen` 1 („Knochensplitter erbeuten“)<br>`col.haut` 1 („Schuppenhaut erbeuten“) | `col.gift` 1 / 1 / 1 / 1 / 1<br>`col.haut` 1 / 1 / 1 / 1 / 1<br>`col.knochen` 1 / 1 / 1 / 1 / 1 | XP 40 / 140 / 240 / 360 / 500<br>Kupfer 40 / 48 / 80 / 120 / 180 + 2× Heiltrank (`trank`) | Gebietsvielfalt: In der Siedlung gibt es weder Giftdrüse noch Schuppenhaut, im Sumpf keine Knochen – lockt in andere Lebensräume. Wiese hat alle drei. Kleinstes Gewicht. |
| `wo:volle_taschen` | Sammeln · 10 | Volle Taschen (13) | Wer viel geht, findet viel. Füll deine Taschen mit dem, was der Weg gibt. (73) | `nodes.stock` 12 × [1; 1; 1,2; 1,2; 1,4] („Äste sammeln“)<br>`nodes.stein` 12 × [1; 1; 1,2; 1,2; 1,4] („Kleine Steine sammeln“) | `nodes.stein` 12 / 12 / 15 / 15 / 17<br>`nodes.stock` 12 / 12 / 15 / 15 / 17 | XP 40 / 140 / 240 / 360 / 500<br>Kupfer 40 / 48 / 80 / 120 / 180 + 6× Heilkraut (`kraut`) | Ast und Stein in jedem Lebensraum (≥ 0,47 je Zelle). Einfache Wochenquest als Gegengewicht. |

## 4. Belohnungen

Zwei bzw. drei Stufen je Bereich, alle als 5er-Liste (je Gebietsstufe). Prüfung gegen `quest_belohnung_ok`: **24 von 24 bestanden** (Tabellenregel und Einzelaufruf). **Nach der Balancing-Prüfung (§12) neu festgelegt.** Erster Entwurf (S1–S5): Tag leicht 30–400 XP / 50–700 Kupfer, Tag mittel 40–530 / 70–950, Woche mittel 150–1.960 / 250–3.800, Woche schwer 200–2.650 / 320–5.000.

| Stufe 1 / 2 / 3 / 4 / 5 | XP | Kupfer | Anteil an der Grenze (S2–S5) |
|---|---|---|---|
| Tag leicht (5 Quests) | 8 / 25 / 45 / 70 / 95 | 8 / 10 / 15 / 22 / 34 | XP 8–10 %, Kupfer 2–3 % |
| Tag mittel (10 Quests) | 10 / 35 / 60 / 90 / 125 | 10 / 12 / 20 / 30 / 45 | XP 12–13 %, Kupfer 2–3 % |
| **Grenze Tag** | 140 / 300 / 500 / 740 / 980 | 200 / 400 / 900 / 1400 / 2000 | |
| Woche leicht (1 Quest) | 30 / 105 / 180 / 270 / 375 | 30 / 35 / 60 / 90 / 135 | XP 9–10 %, Kupfer 2 % |
| Woche mittel (6 Quests) | 40 / 140 / 240 / 360 / 500 | 40 / 48 / 80 / 120 / 180 | XP 12–13 %, Kupfer 2–3 % |
| Woche schwer (2 Quests) | 55 / 190 / 325 / 485 / 675 | 55 / 65 / 110 / 160 / 245 | XP 16–17 %, Kupfer 3–4 % |
| **Grenze Woche** | 560 / 1200 / 2000 / 2960 / 3920 | 700 / 1700 / 3600 / 5500 / 8000 | |

- **Gegenstände** (alle aus der erlaubten Liste, höchstens 1 Art je Quest, also ≤ 3): Heiltrank 1 (Tag) bzw. 2–3 (Woche; Tag-Grenze 3, Woche 5), Gewöhnliche Schmiederune 1 (Grenze 2), Grundstoffe 3–8 (Grenze 10). Ausnahme `wo:werkstatt`: 2 Arten (8 Ranke, 8 Kleiner Stein).
- **Maßstab (rw-gamedesign, §12):** Alle Quests einer Woche erledigt ≈ **25 %** zusätzliche XP zum normalen Spielen (Stufe 1 ≈ 30 %) und ≈ **40 %** zusätzliches Kupfer zur Kupfer-Beute (Stufe 1 ≈ 55 %). Stufe 5, alles erledigt: ≈ **4.000 XP und ≈ 1.450 Kupfer je Woche** (vorher ≈ 17.000 XP und ≈ 31.000 Kupfer).
- Die Grenzen im Schema sind Sicherheitsdeckel gegen manipulierte Clients (Paket 3b §7), **keine Zielwerte**; der Katalog nutzt sie nur zu 2–17 %.
- Kupferwerte sind ganzzahlig; die Gutschrift löst `quest_belohnung_stufe` auf die festgeschriebene Stufe auf (E2E-Test, §8).

## 5. Machbarkeit

### 5.1 Ratenbegrenzung (exakt aus `quest_raten`)
Der Server übernimmt einen Zähler höchstens mit R je Stunde (Token-Bucket, bis 12 h ansparbar). Die Zeit, die das Budget für eine Zielmenge n braucht, ist höchstens n/R:

| Größter Fall (Stufe 5) | Menge | Rate/h | Budgetzeit |
|---|---|---|---|
| `wo:grosse_jagd` – `kills` | 36 | 150 | 0,24 h |
| `wo:weite_wege` – `walk` | 7.500 m | 25.000 | 0,30 h |
| alle anderen Ziele | – | – | < 0,2 h |

Bezogen auf die Periode (24 h bzw. 168 h) braucht kein Ziel mehr als **0,30 %** des Budgets (Abfrage P4b). Die Ratenbegrenzung bremst ehrliches Spiel also nie; nur in den letzten Minuten vor dem Periodenwechsel kann Fortschritt fehlen, weil er erst nach dem Speichern (≤ 60 s) und mit dem Budget bestätigt wird.

### 5.2 Spielaufwand (Annahmen aus dem Code, nicht gemessen)
- **A1 Ausflug** = 30 min Gehen ≈ 2 km ≈ 20 Zellen (165 × 165 m) in Reichweite (`RANGE` 40 m plus kurze Abstecher).
- **A2 Je Zelle** (`cellEnts`): 3–5 Fundorte, 70 % ein normales Monster, 12 % ein seltenes (ab Gebietsstufe 1). Respawn: normal 15 min, selten 30 min, Fundorte 8–15 min.
- **A3 Genutzt je Ausflug:** ~10 Siege, ~1 seltenes Monster, die Hälfte der Fundorte in Reichweite.
- **A4 Fundorte je Zelle** hängen vom Lebensraum ab (`HABW`): z. B. Heilkraut 1,25 (Wiese) bis 0,13 (Fels), Erz 1,44 (Fels) bis 0,19 (Wiese). Beute je Sieg aus `MOBS[*].drops`: Fell 0,18–0,39, Feder 0,05–0,09.
- **A5 Gelegenheitsspieler:** Tag = 1 Ausflug, Woche = 4 Ausflüge (~2 h, ~8 km).
- **A6 Handwerk:** Grundstoffe gibt es auch beim Händler (`BUY`: Heilkraut 10, Ranke 5, Stein 3 Kupfer; jeder Händler führt Heiltrank + 3 von 6 Grundstoffen).

Geschätzter Aufwand in Ausflügen (günstigster–ungünstigster Lebensraum):

| Quest | S1 | S5 | | Quest | S1 | S5 |
|---|---|---|---|---|---|---|
| `tg:jagd_am_weg` | 0,8 | 1,0 | | `tg:heiltrank` | 0,3 | 0,3 |
| `tg:seltene_faehrte` | 1,0 | 1,0 | | `tg:schmiederune` | 0,3 | 0,3 |
| `tg:felle` | 0,9–1,7 | 1,2–2,2 | | `tg:kraeutersud` | 0,3–1,5 | 0,3–1,5 |
| `tg:streifzug` | 0,4 | 0,5 | | `tg:ruhiger_gang` | 0,8 | 0,9 |
| `tg:wegesrand` | 0,4–0,6 | 0,6–1,1 | | `tg:pfadfinder` | 0,5–1,0 | 0,6–1,0 |
| `tg:heilkraut` | 0,2–2,3 | 0,3–3,1 | | `tg:jaeger_sammler` | 0,5–0,6 | 0,6–1,1 |
| `tg:holzschlag` | 0,3–2,3 | 0,4–3,1 | | `wo:grosse_jagd` | 3,0 | 3,6 |
| `tg:erzader` | 0,2–1,6 | 0,3–2,1 | | `wo:seltene_beute` | 3,0 | 4,0 |
| `tg:ranken` | 0,3–2,0 | 0,5–3,0 | | `wo:weite_wege` | 3,0 | 3,8 |
| `wo:kraeuterkunde` | 0,5–4,6 | 0,7–6,9 | | `wo:werkstatt` | 0,3 | 0,3 |
| `wo:holz_und_eisen` | 0,4–3,8 | 0,6–5,4 | | `wo:trophaeen` | 2,9–3,3 | 2,9–3,9 |
| `wo:volle_taschen` | 1,2–2,6 | 1,7–3,6 | | `wo:fremde_pfade` | 1,7–2,5 | 1,7–2,5 |

- Alle **Tagesquests** liegen im günstigen Fall bei ≤ 1,2 Ausflügen, die universellen (Kampf, Ast/Stein, Strecke, Handwerk) auch im ungünstigen Fall.
- Ungünstige Fälle sind **reine Ein-Lebensraum-Umgebungen** (z. B. nur Fels für Kraut/Baum/Ranke, nur Wiese für Erz). Auf 2 km wechseln Lebensräume meist; diese Quests haben deshalb das kleinere Gewicht 6.
- Die Mengen steigen mit der Stufe nur leicht (Faktor ≤ 1,4, Kampf/Strecke/Fell nach §12 ≤ 1,2, Ausnahme Heiltrank am Tag ×2), weil die Monster- und Fundortdichte nicht mit dem Level wächst.
- **Sumpf:** Normale Sumpfmonster lassen kein Fell fallen (`MOBS[*].drops`, Fell 0 je Sieg) – `tg:felle` und `wo:trophaeen` sind in reinem Sumpf nicht lösbar (§12.5).
- `wo:fremde_pfade`: Auf Wiesen gibt es alle drei Beuteteile; in reiner Siedlung keines außer Knochen. Das ist gewollt (Gebietsvielfalt), deshalb Gewicht 5.

## 6. Abdeckung und Rotation

| Art | Tag | Woche | Zähler |
|---|---|---|---|
| Kampf | 3 (`jagd_am_weg`, `seltene_faehrte`, `felle`) | 3 (`grosse_jagd`, `seltene_beute`, `trophaeen`) | `kills`, `kt.rare`, `col.fell`, `col.feder` |
| Sammeln | 5 (`wegesrand`, `heilkraut`, `holzschlag`, `erzader`, `ranken`) | 2 (`holz_und_eisen`, `volle_taschen`) | `nodes.stock/stein/ranke/kraut/baum/erz` (alle 6) |
| Handwerk | 3 (`heiltrank`, `schmiederune`, `kraeutersud`) | 2 (`kraeuterkunde`, `werkstatt`) | `crafted.trank/rune0/axt/spitzhacke` |
| Wandern | 2 (`ruhiger_gang`, `pfadfinder`) | 1 (`weite_wege`) | `walk` |
| Gemischt / Lebensräume | 2 (`streifzug`, `jaeger_sammler`) | 1 (`fremde_pfade`) | `walk`+`kills`, `kills`+`nodes`, `col.gift/knochen/haut` |

- **Lebensräume:** Wald, Wiese, Siedlung, Fels und Sumpf liefern für alle universellen Quests genug. Gezielte Vielfalt über Beute, die es nur in bestimmten Lebensräumen gibt (`wo:fremde_pfade`, Feder überall). Es gibt keinen Zähler je Lebensraum.
- **Gebietsstufen:** Mengen und Belohnungen je Stufe 1–5. Kein Ziel braucht eine höhere Gebietsstufe am Ort (siehe §1).
- **Nicht verwendet:** `kt.normal` (fast gleich `kills`), `kt.elite/boss/area` (nicht im Heimatring), seltene `col.*` (an Lebensraum und seltene Monster gebunden), `col.trank` (Zufallsbeute), `crafted.rune1` (braucht Kristallsplitter).

**Rotationssimulation** (lokal, `quest_rotation_sichern` für 364 Tage und 52 Wochen ab 04.01.2027):
- jede Periode 3 verschiedene Quests, **keine Wiederholung aus der Vorperiode** (0 Fälle);
- Tag: jede Quest an 16–27 % der Tage, längste Pause 14–24 Tage; Woche: 23–40 % der Wochen, längste Pause 4–7 Wochen;
- Tagesmischung: 198 Tage mit 3 verschiedenen Arten, 158 mit 2, **8 Tage (2 %) mit 3 × derselben Art** (meist Sammeln, 5 von 15 Vorlagen). Woche: nie 3 × dieselbe Art.

## 7. Texte und Sicherheit

- Deutsch, Du-Form, ruhig und knapp. Titel 6–20 Zeichen, Texte 44–75 Zeichen. Nur Spielbegriffe aus `index.html` (Heilkraut, Ast, Kleiner Stein, Ranke, Eisenerz, Holz, Fell, Feder, Aaskrähe, Giftdrüse, Knochensplitter, Schuppenhaut, Holzfälleraxt, Spitzhacke, Heiltrank, Schmiederune). Keine echten Orte, Personen oder Marken, keine Links.
- **Keine Echtzeittermine, kein Zeitdruck** („nur heute“ o. Ä. fehlt bewusst), kein Echtgeld.
- **Strecken:** höchstens 1,8 km am Tag bzw. 7,5 km in 7 Tagen. Hinweise im Text: „Schau auf die Straße, nicht nur auf die Karte“, „Geh sicher und bei Tageslicht“, „bei Tag“. Kein Ziel nutzt den vorhandenen Nachtzähler (`stats.night`, nicht in der Positivliste). Der Client zählt Strecke nur bei GPS-Genauigkeit ≤ 60 m und Sprüngen < 150 m (`countWalk`) – Fahrten im Auto zählen nicht.
- „Verlass die bekannten Wege“ ist das Leitmotiv der Marke; in `wo:fremde_pfade` steht deshalb „bei Tag“ dabei.

## 8. Validierung

Lokal, temporäres Postgres (wie `supabase/tests/run.sh`: `00_stub.sql` + `schema.sql`), **PG17 (Modus neu) und PG16 (Modus ältere Projekte)**, ohne Netz, keine Verbindung zu Live oder Dev.

| Prüfung | Ergebnis |
|---|---|
| Einspielen `supabase/quest_katalog_v1.sql` | fehlerfrei; zweites Einspielen ohne Wirkung (on conflict) |
| Tabellenregeln `quest_ziele_ok`, `quest_defs_belohnung`, `quest_defs_praefix`, `quest_pools_guard` | alle 24 + 24 Zeilen angenommen |
| Ziele ⊆ `quest_raten` | 0 Abweichungen |
| `quest_belohnung_ok` je Zeile | 24/24 true |
| Ende-zu-Ende (`quest_aktivieren`/`quest_complete`, je ein Charakter mit bestätigtem Level 1/8/16/26/38) | Stufe 1–5 je 6 Quests aktiviert; ohne Fortschritt 30/30 `quest_not_ready`; am Ziel 30/30 abgeschlossen, Gutschrift = Katalog der Stufe |
| Rotation 364 Tage / 52 Wochen | je 3 Quests, keine Wiederholung aus der Vorperiode |
| Negativproben | xp 141 und Heiltrank 4 am Tag → Tabellenregel lehnt ab; Bestand mit anderem Inhalt unter `tg:jagd_am_weg` → Abbruch „quest_defs weicht ab“, nichts eingespielt; Ziel außerhalb der Positivliste → Abbruch, nichts eingespielt |
| Prüfskript `ruinwalk-ki-inhalte/scripts/inhalt-pruefen.js` (120 Fälle = 24 Quests × 5 Stufen, Ziele umgesetzt auf `sammeln`/`herstellen`/`item_besitzen`) | IDs, Textlängen und verbotene Inhalte: **0 Fehler**. Belohnungen: Fehler nur gegen die **Platzhalter-Obergrenzen des Skripts** (XP ≤ 60 × Stufe, Münzen ≤ 120 × Stufe, ≤ 5 je Gegenstand), die älter sind als die Grenzen im Schema. `kills`, `kt.rare`, `walk` hat das Skript nicht als Zieltyp → dort nicht geprüft |

Die Prüfskripte liegen nur im Arbeitsordner der Sitzung (keine Testdatei im Repo geändert oder angelegt).

## 9. Auffälligkeiten und was technisch fehlt

1. **Queststufe aus dem Level, Gebietsstufe aus dem Ort.** Elite-, Boss- und Gebietsboss-Ziele wären für Heimspieler unerreichbar. Für solche Quests fehlt (a) ein Filter „ab Gebietsstufe/Queststufe“ in Pool oder Rotation und (b) ein Zähler je Gebietsstufe in der Positivliste – der Client zählt schon `stats.kb` (Siege je Gebietsstufe, `kbInc`), `quest_raten` kennt ihn nicht.
2. **Keine Rotation nach Art:** Die Ziehung kennt keine Kategorien; 2 % der Tage haben 3 Quests derselben Art. Abhilfe nur per Code (z. B. Art-Feld + Regel in `quest_rotation_wahl`) oder durch weniger Sammelquests.
3. **Texte ungeprüft auf dem Server:** `quest_defs.texte` und `ziele[].text` haben keine Regel für Länge oder Inhalt (nur „Objekt“). Laut KI-Grundsatz sollen Inhalte serverseitig geprüft werden. Vorschlag: Tabellenregel (Länge, keine URL/HTML) mit `rw-backend-security`. Der Client escaped die Texte (`escH`).
4. **Prüfskript veraltet:** `inhalt-pruefen.js` kennt die Zählerschlüssel (`kills`, `kt.*`, `walk`, `col.*`) und die Schemagrenzen nicht. Sollte an `quest_raten` und `quest_belohnung_grenzen` angeglichen werden (nicht geändert, Auftrag).
5. **Werkzeug nötig:** `tg:holzschlag`, `tg:erzader`, `wo:holz_und_eisen` brauchen Axt bzw. Spitzhacke. Rezepte sind billig und in der Story-Kette eingeführt; wer sie nicht hat, verliert einen Tag.
6. **Einspielen nur als Eigentümer:** `service_role` darf die Prüffunktionen der Tabellenregeln nicht ausführen (Paket 3b §7) → Einspielen per SQL-Editor/psql als `postgres`.
7. **Fortschritt vor dem Öffnen des Spiels zählt nicht:** Der Startstand wird bei `quest_aktivieren` gesetzt (beim Laden des Spiels). Wer morgens offline läuft und erst abends öffnet, bekommt das Morgen-Laufen nicht angerechnet (Bestand Paket 3b/3c, kein Katalogfehler).
8. Zieltext „Meter gehen“ im Katalog; der Client-Ersatz ohne Katalogtext lautet „Meter laufen“ – mit Katalog egal.

## 10. Offene Fragen an Pascal

1. **Freigabe des Katalogs** (Ton, Titel, Texte) – Änderungswünsche gern je Schlüssel.
2. **Belohnungshöhe:** von `rw-gamedesign` geprüft und gesenkt (§12): ≈ 25 % Zusatz-XP, ≈ 40 % Zusatzkupfer. Offene Punkte dazu in §12.7.
3. **Elite/Boss-Quests** später gewünscht? Dann braucht es Filter und Zähler je Gebietsstufe (§9.1, Migration).
4. **Lebensraum-Fairness:** Kraut-, Baum-, Erz- und Rankenquests sind in reinen Fels- oder Wiesengegenden mühsam. So lassen (Gewicht 6) oder weglassen?
5. **Art-Mischung:** 2 % Tage mit dreimal derselben Art hinnehmen, oder Rotation nach Art (Code) bzw. eine Sammelquest weniger?
6. **Sicherheitshinweise in Questtexten** („bei Tageslicht“, „Schau auf die Straße“) passend, oder lieber allgemein in der Oberfläche?
7. **`texte`-Format** bestätigen (`titel`, `text`, `ziele[].text`; Paket 3c §8.2) und ob eine Server-Regel für Textlänge/Inhalt kommen soll (§9.3).
8. **Pooleinträge:** Bei vorhandenem abweichendem Eintrag bricht die Datei ab (statt zu überschreiben). Gewünscht?

## 11. Dateien

| Datei | Inhalt |
|---|---|
| `docs/QUEST_KATALOG_V1_ENTWURF.md` | diese Beschreibung |
| `supabase/quest_katalog_v1.sql` | Einspieldatei (Entwurf): Sollstand als temporäre Tabelle, Vorprüfung Positivliste, `insert … on conflict do nothing` in `quest_defs` (Version 1) und `quest_pools`, Nachprüfung auf abweichenden Bestand, eine Transaktion, `lock_timeout` 5 s |

**Nicht geändert:** Code, Schema, Tests, Migrationen. Nichts committet, nichts eingespielt.
**Rücknahme** (solange keine Rotation die Quests nennt): `delete from quest_pools …; delete from quest_defs … where version = 1`. Danach nur noch `aktiv = false` (`quest_defs_guard`).

## 12. Balancing-Prüfung rw-gamedesign

Stand 10.12.2026. Grundlage: Export `ruinwalk-balancing/scripts/spieldaten-export.js` (echtes `index.html` im Testmodus) und `index.html` (`mobOf`, `cellEnts`, `effBand`, `addXP`, `COIN`, `BCOIN`, `BUY`/`SELL`, `UPFEE`/`UPCH`, `countWalk`). Rechenskripte nur im Sitzungsordner, nichts im Repo.

### 12.1 Normales Spielen als Maßstab (berechnet, nicht gemessen)
Ein Ausflug (A1/A3): 10 normale Siege + 1 seltener Sieg + 20 Fundorte (je ≈ 1,9 XP, gewichtet nach `NODES.w`). Monster gemittelt über die Lebensraum-Mischung der Ersatzkarte (`fbHab`: Wald 35 %, Wiese 30 %, Sumpf 13 %, Fels 12 %, Siedlung 10 %), Malus ab 7 Level über dem Monster (`addXP`-Aufruf im Kampf). Woche = 7 Ausflüge (wer alle Tagesquests macht, geht täglich). Ohne Elite/Boss (sonst Maßstab ≈ 10–20 % höher, Quest-Anteil entsprechend kleiner).

| Stufe (Level) | XP je Ausflug im Gebiet der eigenen Stufe | XP je Ausflug nur im Heimatring (Gebietsstufe 1) | Kupfer-Beute je Ausflug (eigene Stufe) | XPH (Serverdeckel, `quest_level_sekunden`) |
|---|---|---|---|---|
| 1 (1–7) | 157 | 157 | 83 | 9.000 |
| 2 (8–15) | 665 | 124 (Lv 12) | 132 | 16.000 |
| 3 (16–25) | 1.132 | 70 (Lv 21) | 215 | 25.000 |
| 4 (26–37) | 1.700 | 70 | 330 | 37.000 |
| 5 (38–49) | 2.321 | 70 | 495 | 40.000 |

Realistisch sind ≈ 2 Ausflüge je Stunde, also 4–12 % von XPH. **XPH ist ein Betrugsdeckel, kein Spieltempo** – er bremst weder normales Spielen noch Quests und taugt nicht als Maßstab für den Quest-Anteil.

### 12.2 Punkt 1 – XP (vorher / nachher)

| Stufe | normale XP/Woche (eigene Stufe) | Quest-XP/Woche vorher | Anteil vorher | Quest-XP/Woche nachher | Anteil nachher |
|---|---|---|---|---|---|
| 1 | 1.096 | 1.286 | 117 % | 325 | 30 % |
| 2 | 4.655 | 5.161 | 111 % | 1.114 | 24 % |
| 3 | 7.924 | 8.653 | 109 % | 1.924 | 24 % |
| 4 | 11.900 | 12.820 | 108 % | 2.901 | 24 % |
| 5 | 16.247 | 16.995 | 105 % | 4.016 | 25 % |

Erwartungswert nach Poolgewicht, alle 21 Tages- und 3 Wochenquests erledigt (Höchstfall). Zeit bis Level 50 bei 30 min am Tag:

| Spielweise | ohne Quests | Entwurf vorher | nachher |
|---|---|---|---|
| im Gebiet der eigenen Stufe | 5,4 Wochen | 2,6 Wochen | 4,3 Wochen |
| nur im Heimatring | 94,8 Wochen | **4,3 Wochen** | 15,1 Wochen |

**Bewertung:** Der Entwurf hat die XP **verdoppelt** und war damit kein Zusatz, sondern ein zweites Hauptspiel. Schwerer wiegt: Wer nur im Heimatring spielt, wäre mit den alten Werten so schnell auf Level 50 gekommen wie jemand, der in die Fernen Gebiete geht (4,3 Wochen). Die Gebietsstufen und der Anreiz, weiter hinauszugehen, wären ausgehebelt. Nachher: ≈ 25 % Zuschlag (Stufe 1 ≈ 30 %, siehe 12.6); Heimatspieler kommen deutlich voran (15 statt 95 Wochen), bleiben aber ≈ 3,5-mal langsamer als Spieler im passenden Gebiet. Weil die Queststufe vom Level abhängt und nicht vom Ort, bestehen die XP von Heimatspielern ab Stufe 3 trotzdem zu 80–89 % aus Quests (12.7, Frage 1).

### 12.3 Punkt 2 – Kupfer
- **Quellen je Woche (Stufe 5):** Beute ≈ 3.465 (`COIN` × `BCOIN`), dazu Verkauf von Material. Der Entwurf brachte ≈ 31.200 = **9-mal so viel wie die Beute** (Stufe 2–4: 7- bis 9-mal).
- **Senken:** Upgrade-Gebühr `UPFEE` × [1; 1,5; 2] (Erwartung mit `UPCH` +0→+8: ≈ 6.600 je Teil, ×2 für Stufe 3, ab +3 zusätzlich an Kristall, Steinherz usw. gebunden), Kauf (Heiltrank 40, Schmiederune 80, Grundstoffe 3–10, gewöhnliche Ausrüstung), Reparatur (3 je Haltbarkeitspunkt), Erschöpfung beenden (`S.lv`×20, Lv 44 = 880), Diebstahl (`dieb`: 6 % des Bestands).
- **Bewertung:** Mit den alten Werten **Inflation**: Kupfer bremst nichts mehr. Schmiederunen (+5 % Upgrade-Chance) könnte man immer kaufen, und das Beenden der Erschöpfung (Strafe nach Ohnmacht) wäre immer bezahlbar. Diebe (Aaskrähe, Goblin, Wegelagerer) nähmen bei großen Beständen sehr viel auf einmal (6 % von 30.000 = 1.800). `wo:trophaeen` schickt außerdem gezielt zu Aaskrähen. Einen Kreislauf (kaufen < verkaufen) gibt es nicht: Heiltrank 40/15, Rune 80/20, Heilkraut 10/4.
- **Nachher:** ≈ 40 % der Kupfer-Beute (Stufe 1 ≈ 56 %), Stufe 5 ≈ 1.450 Kupfer/Woche. Senke dafür: die vorhandenen Upgrade-Gebühren +0→+8 (Material bremst dort ohnehin stärker als Kupfer) und Kauf von Trank und Rune. Kupfer darf einen höheren Anteil haben als XP, weil es ausgegeben wird; XP bleiben im Level stecken.

### 12.4 Punkt 3 – Gegenstände (unverändert)
Erwartung je Woche: 4,2 Heiltränke, 0,6 Gewöhnliche Schmiederunen, ≈ 29 Grundstoffe (8 Ranke, 8 Heilkraut, 6 Stein, 3 Holz, 3 Stock). Gegenwert ≈ 390 Kupfer zum Kaufpreis bzw. ≈ 145 Kupfer zum Verkaufspreis.
- Alle sind beim Händler zu festen Preisen kaufbar (`BUY`). Die Quests verschieben also nur Kupfer und schaffen keine Knappheit ab.
- Runen: 0,6 je Woche, so viel wie aus Beute (`RDROPCH` ≈ 0,1 je Ausflug ≈ 0,7 je Woche). Keine höheren Runen und kein Eisenerz: Upgrades bleiben an Kampf und Material gebunden.
- Grundstoffe: ≈ 14 % dessen, was 7 Ausflüge an Fundorten bringen. Rückgabe-Belohnungen (`tg:heiltrank`, `wo:kraeuterkunde`, `wo:werkstatt`) machen die Handwerksquests kostenneutral, wirken aber nur einmal je Periode und bilden keinen Kreislauf.
- **Bewertung:** stört das Handwerk nicht. Die Menge ist auf jeder Stufe gleich. Auf Stufe 1 ist sie spürbar (Tränke helfen Neulingen), ab Stufe 3 kaum noch.

### 12.5 Punkt 4 – Mengen (Annahmen gegen den Code)
Annahmen A2/A4 stimmen mit dem Code: 3–5 Fundorte je Zelle, 70 % normales und 12 % seltenes Monster, Respawn 15/30 min, Fundorte 8–15 min, Fundort- und Beuteraten (nachgerechnet aus `HABW`, `NODES.w`, `MOBS.drops`). Korrekturen und Ergänzungen:
- **Sumpf hat kein Fell** (0 je Sieg). `tg:felle`/`wo:trophaeen` sind in reinem Sumpf unlösbar. Bleibt bei Gewicht 8, Hinweis in §5.2. Alternative: Gewicht 6 (ändert die Rotation in §6, deshalb nicht ohne Pascal).
- **Die Welt ist fest je Zelle** (`cellEnts` per Hash): Seltene Monster und Fundortarten stehen auf derselben Runde jeden Tag gleich. Ein ungünstiger Lebensraum ist also für eine feste Runde dauerhaft ungünstig, kein Zufall. Das stützt das kleinere Gewicht der Lebensraum-Quests.
- Im Wald fliehen 3 von 5 seltenen Monstern (`flucht`). `tg:seltene_faehrte` ist dort zäher, aber über 2 km lösbar.
- `countWalk` zählt Strecke nur bei GPS-Genauigkeit ≤ 60 m, als Luftlinie zwischen Messpunkten und ohne Sprünge ≥ 150 m. Die gezählte Strecke liegt also unter der gegangenen. 2,1 km gezählt bedeuten mehr als 30 min.
- A5 ist widersprüchlich („Woche = 4 Ausflüge“, aber alle Tagesquests = 7 Ausflüge). Für den XP-Maßstab gilt 7 (12.1). Wochenziele sind auf 4 Ausflüge ausgelegt und passen damit sicher.

**Geändert (zu schwer auf hohen Stufen bzw. zu leicht für die Belohnung):**

| Änderung | vorher | nachher | Grund |
|---|---|---|---|
| Faktor `kampf` | 1 / 1,1 / 1,2 / 1,3 / 1,4 | 1 / 1 / 1,1 / 1,1 / 1,2 | Monsterdichte auf jeder Stufe gleich (~10 Siege je Ausflug). `tg:jagd_am_weg` S5 12 → 10, `wo:grosse_jagd` 42 → 36 |
| Faktor `gehen` | 1 / 1 / 1,2 / 1,2 / 1,4 | 1 / 1 / 1,1 / 1,1 / 1,2 | Tagesbudget 2 km gezählt. `tg:ruhiger_gang` S5 2.100 → 1.800 m |
| Faktor `drop` | 1 / 1 / 1,1 / 1,2 / 1,3 | 1 / 1 / 1 / 1,15 / 1,15 | Fell hängt an der Siegzahl. `tg:felle` 3/3/3/4/4, `wo:trophaeen` Fell 6/6/6/7/7 |
| `tg:schmiederune`, `tg:kraeutersud` | Tag mittel | Tag leicht | ≈ 0,3 Ausflüge, Rune auch zu Hause aus dem Vorrat |
| `wo:werkstatt` | Woche mittel | Woche leicht (neu) | ganz ohne Gehen lösbar (nur Herstellen, Material kaufbar) |

Danach liegen alle universellen Tagesquests auf jeder Stufe bei ≤ 1,1 Ausflügen. Zu leicht ist keine mehr für ihre Belohnung: Die drei Handwerks-Tagesquests und `wo:werkstatt` belohnen „leicht“.

### 12.6 Punkt 5 – Stufe 1
- Stufe 1 = Level 1–7 = 1.120 XP. Vorher hätten Quests das Tempo verdoppelt (0,5 Wochen), nachher dauert Stufe 1 0,8 statt 1,0 Wochen. Klassenwahl mit Level 5 kommt etwas früher, der Tutorial-Charakter der Stufe bleibt.
- Tagesquest 10 XP passt zur Story-Kette (`QUESTS`: 10/20/30 XP). Vorher lagen 40 XP über jeder Story-Quest.
- Kampfziele sind machbar: Ein Wanderer auf Level 1 (100 Leben, 12 Angriff) besiegt normale Monster der Gebietsstufe 1 sicher. Gegen ein seltenes Monster verliert er ohne Fähigkeiten und Ausrüstung ≈ 40–75 % seines Lebens (Level 3: 25–47 %). Das ist knapp, aber lösbar, und der Heiltrank aus `tg:jagd_am_weg` hilft.
- Werkzeug: `tg:holzschlag`/`tg:erzader` erscheinen an 34 % der Tage (Rotationssimulation, mindestens eine der beiden). Wer die Story-Quests „Erste Schritte“ und „Bergmann“ noch nicht hat, braucht zuerst Axt bzw. Spitzhacke (Material ≈ 25 bzw. 35 Kupfer beim Händler). Das ist hinnehmbar, ein Filter nach Stufe fehlt (§9.1).
- Kupfer auf Stufe 1 bewusst etwas höher (≈ 56 % der Beute), damit Neulinge Trank und Werkzeugmaterial kaufen können. Absolut ist das klein (≈ 325 Kupfer/Woche).

### 12.7 Offene Entscheidungen für Pascal
1. **Heimatspieler:** Die Queststufe kommt vom Level, nicht vom Ort. Wer nur im Heimatring spielt, bekommt ab Stufe 3 ≈ 80–89 % seiner XP aus Quests (Level 50 in ≈ 15 Wochen statt ≈ 95). (a) So lassen: Quests als Fortschritt für Spieler, die nicht weit gehen können. (b) Später Belohnung nach der Gebietsstufe am Ort des Abschlusses (Server-Code und Zähler je Gebietsstufe nötig, vgl. §9.1). (c) Quest-XP noch kleiner (≈ 15 %).
2. **Zielanteil:** 25 % XP und 40 % Kupfer gewählt. Gewünscht eher 15 % oder 30 %? Faustregel: XP-Werte × 0,6 bzw. × 1,2.
3. **Schemagrenzen** (`quest_belohnung_grenzen`): Der Katalog nutzt sie nur zu 2–17 %. Als Sicherheitsdeckel lassen sie für einen manipulierten Client (Paket 3b §7) bis zu 7 × 2.940 + 11.760 = 32.340 XP und 7 × 6.000 + 24.000 = 66.000 Kupfer je Woche zu (Stufe 5). Das ist das Doppelte der normalen Wochen-XP und das 19-Fache der Kupfer-Beute. Senken (eigene Migration mit `rw-backend-security`) oder bis zu Handel und Ranglisten so lassen?
4. **Sumpf ohne Fell:** `tg:felle`/`wo:trophaeen` auf Gewicht 6 senken (Rotation ändert sich) oder so lassen?
5. **Spieltempo allgemein (außerhalb des Katalogs):** Auch ohne Quests erreicht ein Spieler, der täglich 30 min im passenden Gebiet spielt, Level 50 in ≈ 5,4 Wochen. Die XP-Kurve (`S.lv*40`) ist für ein Langzeitspiel kurz. Bewerten, bevor Quests live gehen?

**Prüfung nach der Änderung:** `quest_katalog_v1.sql` aus der Katalogliste neu erzeugt und lokal auf PG17 (Modus neu) und PG16 (Modus ältere Projekte) geprüft: Einspielen 2× ok, P1–P4b ok (24/24 `quest_belohnung_ok`, 0 Ziele außerhalb `quest_raten`, größtes Budget 0,24 h bzw. 0,30 %), Ende-zu-Ende Stufe 1–5 je 6 Quests: 30/30 `quest_not_ready` ohne Fortschritt, 30/30 abgeschlossen mit Gutschrift = Katalog, Rotation 365 Tage / 53 Wochen ohne Wiederholung aus der Vorperiode, alle Negativproben greifen. Gewichte und Schlüssel sind unverändert, die Rotation in §6 gilt weiter.
