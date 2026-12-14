# XP-Kurve V2

**Entscheidung Pascal, 14.12.2026:** Empfehlungspaket aus der XP-Analyse (rw-gamedesign) umsetzen.
Zweig `balance/xp-kurve-v2`. Code: `xpNeed(L)`, `lvUp()`, `lvMsg()` in `index.html` (Bereich `addXP`).

## Formel

| | Vorher (V1) | Nachher (V2) |
|---|---|---|
| Bedarf Level L → L+1 | `40·L` | L1–4: **30 / 50 / 70 / 90**; ab L5: **`40·L + 4·L·max(0, L−7)`** |
| Summe bis Level 5 (Klassenwahl) | 400 | 240 |
| Summe bis Level 50 (`LV_CAP`) | 49.000 | 176.464 (V2 ohne Einstieg 176.624 − 400 + 240) |
| Ohnmacht-Verlust | 5 % / 10 % (Elite, Boss, Gebietsboss) von `40·L` | **unverändert** von `40·L` (bewusst, Kommentar in `faint`) |
| Höchststufe | XP verfallen ab Level 50 | unverändert |

## Vorher/Nachher je Level

| Level | Bedarf vorher | Bedarf nachher | XP bis Level erreicht vorher | nachher | Faktor Bedarf |
|---|---|---|---|---|---|
| 1 | 40 | 30 | 0 | 0 | 0,75 |
| 2 | 80 | 50 | 40 | 30 | 0,63 |
| 3 | 120 | 70 | 120 | 80 | 0,58 |
| 4 | 160 | 90 | 240 | 150 | 0,56 |
| 5 | 200 | 200 | 400 | 240 | 1,00 |
| 8 | 320 | 352 | 1.120 | 960 | 1,10 |
| 10 | 400 | 520 | 1.800 | 1.744 | 1,30 |
| 15 | 600 | 1.080 | 4.200 | 5.384 | 1,80 |
| 20 | 800 | 1.840 | 7.600 | 12.224 | 2,30 |
| 25 | 1.000 | 2.800 | 12.000 | 23.264 | 2,80 |
| 30 | 1.200 | 3.960 | 17.400 | 39.504 | 3,30 |
| 40 | 1.600 | 6.880 | 31.200 | 91.584 | 4,30 |
| 49 | 1.960 | 10.192 | 47.040 | 166.272 | 5,20 |
| 50 | – | – | 49.000 | 176.464 | – |

## Erwartetes Tempo (Schätzung aus der Analyse, nicht gemessen)

Annahmen und Profile stammen aus der XP-Analyse vom 14.12.2026 (Profil M = Gelegenheitsspieler mit ⅔ der Quests,
E30 = täglich 30 min im passenden Gebiet ohne Quests). Werte für V2 **ohne** Einstieg; der Einstieg verkürzt nur den Weg bis Level 5.

| Profil | Lv 5 | Lv 15 | Lv 30 | Lv 50 | Spielzeit bis 50 |
|---|---|---|---|---|---|
| M vorher | 2,1 d | 12,7 d | 29,7 d | 55 d | 31 h |
| M nachher | 2,1 d (mit Einstieg schneller) | 13,8 d | 55,9 d | 164 d (≈ 5,4 Mon.) | 94 h |
| E30 nachher | 2,6 d | 14,5 d | 41,8 d | 107 d | 54 h |

Einstieg: Level 5 nach ≈ 46 Spielminuten ohne Quests (≈ 40 min mit Story-Quests) statt 2–3 Ausflügen.

## Alte Spielstände

- Level und XP werden **nicht umgerechnet**. Ab Level 5 gilt neuer Bedarf ≥ alter Bedarf → `xp < Bedarf` bleibt wahr, kein Sprung (z. B. Lv 30 / 1.100 XP bleibt Lv 30 / 1.100, Balken 1.100 / 3.960).
- Level 1–4: Bedarf sinkt, `xp ≥ Bedarf` ist möglich. Beim Start (Ladeweg nach `sanitize`, direkt nach der Definition von `addXP`) läuft **einmal** `lvUp()` – dieselbe Schleife wie in `addXP`.
- **Entscheidung zur Lade-Schleife:**
  - Gleiche Nebenwirkungen wie ein normaler Aufstieg: Level +1, XP − Bedarf, volle Heilung (`S.hp = maxHP()`), XP = 0 ab `LV_CAP`.
  - Meldung: statt einer Meldung pro Level genau **ein** Hinweis beim Start über `loadNote` („Die Erfahrungskurve wurde angepasst – Level X erreicht!“, als Wanderer ab Level 5 mit Hinweis auf die Klassenwahl). Die Klassenwahl selbst bleibt manuell (Button erscheint wie gewohnt).
  - Nicht in `sanitize()`: `sanitize` wird auch für Cloud-Abgleich, Hash und Zwischenspeicher benutzt und soll nur bereinigen, keine Spiellogik ausführen. Der Aufstieg wird wie jede normale Änderung gespeichert und synchronisiert.
  - Kein Migrationsmarker nötig: die Schleife ist idempotent (danach gilt `xp < Bedarf`).
  - Schlimmster Fall: Lv 4 / 159 XP → Lv 5 / 69 XP. Höchstens 4 Level, nur unterhalb von Level 5.

## Nicht Teil dieser Änderung

- Server-Levelbremse `quest_level_sekunden` (Migration durch rw-backend-security, parallel).
- Heimspieler-Frage (Fortschritt nur im Heimatring).
- Questwerte und Server-Belohnungsgrenzen.

## Tests

`tests/cases/combat.js`: Stichwerte und Summe, Aufstieg genau am Bedarf, Charakterbogen, Ohnmacht-Verlust,
alter Stand Lv 30 ohne Sprung, alter Lv-3- bzw. Lv-4-Stand steigt beim Laden einmal auf. Der bestehende Test
„Mehrfach-Levelaufstieg“ wurde auf die neuen Einstiegswerte umgestellt (Startwert 29 statt 39, weil 39 ≥ 30 schon beim Laden aufsteigen würde).
