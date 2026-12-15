# Q5 – Levelbremse an XP-Kurve v2 angleichen (Prüfbericht)

Stand 14.12.2026, `rw-backend-security`. Zweig `balance/xp-kurve-v2` (Basis `origin/main` `b831e1d`). **Vorbereitet, NICHT eingespielt** (weder Dev noch Live), nicht committet.
Anlass: Pascal hat am 14.12.2026 die XP-Kurve v2 beschlossen (Client: `rw-gamedesign`, `docs/balancing/`). Die Server-Levelbremse soll dazu passen.

## Änderung

| | vorher (Q2) | nachher (Q5) |
|---|---|---|
| Bedarf je Level `need(L)` | `40·L` | 30 / 50 / 70 / 90 für L 1–4, ab L 5 `40·L + 4·L·max(0, L−7)` |
| Sekunden je Schritt | `need(L)·3600 / XPH(Stufe von L)` | gleich |
| XPH je Stufe 1–5 | 9.000 / 16.000 / 25.000 / 37.000 / 40.000 | unverändert |
| Summe Level 1 → 50 | 5.807,14 s (≈ 1,6 h) | **18.365,6302702… s (≈ 5,10 h)** |
| XP-Summe 1 → 50 | 49.000 | 176.464 |

Nur der Funktionstext von `public.quest_level_sekunden(int)` ändert sich. Gleich bleiben Signatur, Rückgabe `numeric`, `language sql immutable`, `set search_path = public, pg_temp`, Eigentümer und Rechte (nur `postgres` und `service_role` dürfen ausführen, keine Client-Rolle; das `revoke` in Migration und Rollback ist nur ausdrücklich gesetzt). Keine Tabelle, kein Index, keine Daten.

Exakte Summe: Stufe 1 (L 1–7) 384 s · Stufe 2 (L 8–15) 1.238,4 s · Stufe 3 (L 16–25) 2.822,4 s · Stufe 4 (L 26–37) 1.898.496/370 = 5.131,0702702… s · Stufe 5 (L 38–49) 8.789,76 s.
Stichwerte (s): L1 12 · L4 36 · L5 80 · L7 112 · L8 79,2 · L15 243 · L16 175,104 · L25 403,2 · L26 293,4486… · L37 576 · L38 560,88 · L49 917,28.

## Dateien

- `supabase/migration_q5_level_kurve.sql` (neu): `begin` → `set local lock_timeout = '5s'` → Vorprüfung → `create or replace` → `revoke` → `commit`.
  Vorprüfung vor jeder Änderung: Q4 eingespielt (`quest_qrid(jsonb)` vorhanden), Q5 noch nicht (md5 ≠ Q5-Fassung), Ausgangsfassung = Q2 (md5 von `prosrc`).
- `supabase/rollback_q5_level_kurve.sql` (neu): stellt die Q2-Fassung wörtlich wieder her; Vorprüfung „Q5 eingespielt“ per md5, sonst Abbruch.
- `supabase/rollback_q4_quest_abgleich.sql`: neuer Wächter – verweigert, solange `quest_level_sekunden` nicht die Q2-Fassung ist („zuerst rollback_q5“). Gleiches Muster wie `rollback_q3` bei Q4.
- `supabase/schema.sql`: Endstand (Q5-Fassung).
- `supabase/dev/rollback_dev.sql`: Manifest-Fingerabdruck `quest_level_sekunden` neu (`42636c2d…` → `6af664e775732ba4108a60d67d148c44`, erzeugt mit `rollback-manifest.mjs`; sonst keine Abweichung).
- Tests: `supabase/tests/10_tests.sql` (21a, 21d), `server/instance/tests/quest-sperren.mjs` (QS-10 erweitert, neu QS-23).

| md5 von `prosrc` | Wert |
|---|---|
| Q2-Fassung (heute Live und Dev, lesend geprüft 14.12.) | `a55bdf010751c7d5b46cebf9dad34bef` |
| Q5-Fassung | `c0fe0f58fe3ebab701f0e04b3f9850cd` |

## Tests (lokal, temporäres PostgreSQL mit Attrappe)

| Suite | Ergebnis |
|---|---|
| `bash supabase/tests/run.sh` (neu + legacy, PG17) | 706 / 706 grün je Modus (vorher 703; +3 Fälle) |
| `node server/instance/tests/quest-sperren.mjs` PG17 / PG16 | 141 / 141 grün / 141 / 141 grün |
| `node server/instance/tests/installation.mjs` | 273 grün |
| `node server/instance/tests/rechte-audit.mjs` | 29 grün |

- **21a:** Stichwerte, null außerhalb 1–49, zurückgerechneter XP-Bedarf = 176.464, streng steigend je Stufe und Sägezahn an 7/15/25/37, Summe = 18.365,630270 s.
- **21d:** 100 s nach Erstellung → Level 5 (12+20+28+36 s), 80 s später genau ein Level (Kosten L5), alter Charakter bis Level 40 (~3 h) und Level 50 im 12-h-Puffer (bekannte Grenze).
- **QS-10:** Katalogvergleich in beiden Rechte-Modi: Migrationskette … Q4 = schema.sql ohne Q5; + Q5 = schema.sql; Rollback Q5 = Q4-Stand; Q5 erneut einspielbar; Rollback bis zum alten Schema.
- **QS-23:** `lock_timeout` direkt nach `begin`, Vorprüfung vor erster Änderung (Migration und Rollback), Migration/Rollback wörtlich wie schema.sql bzw. Q2; Abbrüche ohne Änderung bei fehlendem Q4, abweichender Ausgangsfassung, doppeltem Einspielen, abweichender Q5-Fassung, Rollback ohne Q5; `rollback_q4` verweigert bei Q5; Q5 läuft neben offener Lese- und Schreibtransaktion in < 3 s durch; Daten unverändert; Rechte für `anon`/`authenticated` weiter nein; Wirkung beim Speichern (100 s Budget: vorher Level 4, mit Q5 Level 5, nach Rollback wieder 4).
- **Mutationsproben (alle rot, danach wiederhergestellt, Prüfsumme verglichen):** Faktor 4 → 5 in schema.sql (3 rot in 21a); need(1) 30 → 40 (3 rot); md5-Vorprüfung der Migration entfernt (QS-23 rot); Wächter in `rollback_q4` entfernt (QS-23 rot).
- **Live-Nachbau** (main `b831e1d` + Katalog v1, Fingerabdruck `supabase/tests/fingerprint.sql`): Legacy-Modus = Live exakt (474 Einträge, `c91151baafdd61ac4f1a4720c3766b0e`, lesend am 14.12. abgefragt). Nach Q5 = frisches schema.sql + Katalog (`549785482adb92b420ecc1b711df7911`), Rollback Q5 = wieder `c91151ba…`, erneut Q5 = `549785…`; bestätigte Testzeile unverändert. Modus „neu“ ebenso (428 Einträge, `8ffb7e68…` ⇄ `f4bbe0d0…`).

## Dev-Installation

`install_dev.sql` (erzeugt, nicht eingecheckt) ändert sich durch schema.sql: SHA-256 `cc8ee76fe3ff0ed1c1acf24d4496e14a53ef907a40fd71ff6c9f858518afdda0` (3013 Zeilen, zwei Builds identisch), `rollback_dev.sql` `1dd99e3874a433ce10b19d4ca13d29b7c666b476641a54ed62c47ddb6bf1cb21`. Eingetragen in `docs/DEV_INSTALLATIONSFREIGABE.md` (gilt erst nach Merge).

## Sicherheit und Risiken

- Keine neue Angriffsfläche: reine Funktion, nur intern aus `quest_nach_speichern` aufgerufen, keine Clientrolle darf sie ausführen. Fehlermeldungen unverändert.
- Ehrliche Spieler werden nicht gebremst: Die Bremse bleibt um Größenordnungen schneller als echtes Spiel (Analyse `rw-gamedesign`: 5,1 h gegenüber ≈ 94 h Spielzeit bis Level 50).
- Wirkung erst beim nächsten Speichern. Bereits bestätigte Level bleiben (auch nach Rollback); niemand verliert ein Level.
- Reihenfolge Client/Server unabhängig: Geht der Client zuerst live, ist die Bremse ab Level 5 nie strenger als die neue Kurve; für Level 1–4 rechnet die alte Bremse 16/32/48/64 s statt 12/20/28/36 s (zusammen höchstens 64 s strenger, praktisch ohne Wirkung). Befund rw-qa 14.12.2026.
- **Bekannte Grenze (unverändert, nur dokumentiert):** Der 12-h-Puffer ist größer als die Summe (5,1 h). Ein Charakter, der älter als ≈ 5,1 h ist, bekommt beim ersten Speichern mit beliebigem `lv` sofort Level 50 bestätigt (Test 21d hält das fest). Q5 verkleinert die Lücke nur (vorher ab 1,6 h). Eine echte Bremse bräuchte kleineren Puffer oder kleinere XPH – Entscheidung Pascal, nicht Teil von Q5.

## Nicht geprüft

- Nicht gegen echtes Supabase eingespielt (weder Dev noch Live); keine Advisors nach Änderung (nur lesend: Ausgangs-md5 und ACL auf Live/Dev, Live-Fingerabdruck).
- Kein `npm test` (Client gehört `rw-gamedesign`); Zusammenspiel mit der neuen Client-Kurve nur über die gemeinsame Formel belegt.

## Für einen Livegang nötig

1. Abgleich `rw-gamedesign` (Formel identisch zum Client) und `rw-qa`; Commit mit Abgleichzeile; PR, CI grün.
2. Freigabe Pascal: „Q5 auf Dev/Live einspielen“.
3. Dev: `psql -X -v ON_ERROR_STOP=1 -f supabase/migration_q5_level_kurve.sql` (Port 5432), danach md5 = `c0fe0f58…` und Fingerabdruck prüfen.
4. Live: vorher md5 = `a55bdf01…` lesend prüfen, dann dieselbe Datei; danach md5, ACL (`postgres`, `service_role`) und Fingerabdruck = `549785…` (Legacy) prüfen; Advisors lesen; Testkonto speichern lassen. Ergebnis hier und in `docs/QUEST_LIVEGANG.md` nachtragen.
5. Rücknahme bei Bedarf: `supabase/rollback_q5_level_kurve.sql` (Daten bleiben).

## Livegang (15.12.2026)
Auf Auftrag Pascal zuerst auf Dev, dann auf Produktion eingespielt; Prüfwerte und Fingerabdrücke wie erwartet (Details `docs/QUEST_LIVEGANG.md` §8).
