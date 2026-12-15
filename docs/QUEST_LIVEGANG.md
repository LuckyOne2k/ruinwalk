# Quest-System: Livegang (11.12.2026)

Auftrag Pascal (11.12.2026): „Erst probe, wenn grün dann direkt einspielen, mergen am Ende.“
Eingespielt auf Produktion `malbiahllucctiafzydv`: **B4 → Q1 → Q2 → Q3 + Q4 → Katalog v1**, danach am selben Tag **B2** (Abschnitt 7). **`rwi` (Instanzkampf) ist nicht eingespielt.**

## 1. Ausgangslage (lesend geprüft)
- Live waren nur die Migrationen `ruinwalk_schema_phase1`, `ruinwalk_perf_fixes`, `ruinwalk_s1_backup_thinning`, `d3_konto_loeschen`: 6 Tabellen, 19 Funktionen, kein `rwi`, 2 Konten, 2 Charaktere.
- Damit fehlten außer Q2–Q4 auch **B4 und Q1** (Annahme „Q1 live“ war falsch). Q1 ist Voraussetzung von Q2, daher mit eingespielt.
- Fingerabdruck (`supabase/tests/fingerprint.sql`) live: 181 Zeilen.

## 2. Probe
1. **Lokal (PG17):** `schema.sql` + Rollbacks Q4, Q3, Q2, Q1, B4, B2 = Live-Nachbau. Im Modus „ältere Projekte“ (automatische Rechte für `service_role`) **zeilengleich mit live**. Danach die Kette: fehlerfrei; Endstand = frisches `schema.sql` + Katalog bis auf `delete_character` (B2). `10_tests.sql` auf dem Endstand ohne Katalog: 700/703, die 3 roten sind die B2-Prüfungen (247–249). Mit Katalog zusätzlich 4 Rotationsfälle rot (297, 306, 308, 309) – erwartet, weil diese Tests einen leeren Katalog voraussetzen (gleich auf frischem `schema.sql` + Katalog).
2. **Dev (`jlkqktmvqxibqdcobbhf`, durch rw-backend-security):** Live-Nachbau → Fingerabdruck = lokal (`fp_basis_legacy`); Kette einzeln, alle eingebauten Vorprüfungen bestanden; Fingerabdruck = lokal (`fp_kette_legacy`, 474 Zeilen). Rauchtest mit 5 Testkonten (Stufe 1–5): je 6 Quests aktiviert, Abschluss ohne Fortschritt 30/30 abgelehnt (`quest_not_ready`), am Ziel 30/30 mit Gutschrift = Katalog der Stufe; fremder Charakter `not_found`, anon `permission denied`. Testkonten und Testschemas danach entfernt. Jeder Schreibaufruf mit Schutzblock auf die Dev-Datenbankkennung.

## 3. Einspielen (Produktion)
- Vorher: Fingerabdruck unverändert (md5 identisch), keine aktiven Sitzungen.
- Weg: Supabase-Connector (`execute_sql`), Dateiinhalt ab `begin;` unverändert (nur Kopfkommentare gekürzt, Funktionskörper wörtlich). Q3 und Q4 in einem Aufruf (zwei Transaktionen nacheinander).
- Zwischenprüfungen: `save_character` nach B4 md5 `c8d0c1d9…` ✓, `quest_state` nach Q1 `4409049c…` ✓, `quest_nach_speichern` nach Q2 `41ede53b…` ✓ (= Vorprüfwerte von Q2/Q4).
- Nachher: Fingerabdruck live **= Dev-Probe = lokale Kette** (474 Zeilen, md5 `69e5808b…`), `quest_defs` 24, `quest_pools` 24, Rotation entsteht beim ersten Aufruf.
- Advisors: keine neuen Befunde. Gemeldet werden nur die gewollten Client-RPCs (`authenticated` darf SECURITY-DEFINER-Funktionen aufrufen), Tabellen mit RLS ohne Richtlinie (`quest_pools`, `quest_audit`, `npc_seed` – bewusst keine Clientrechte) und Altpunkte (Schutz vor geleakten Passwörtern aus, `audit_log`-Fremdschlüssel ohne Index).
- Die Migrationsliste des Projekts (`supabase_migrations`) enthält diese Schritte **nicht** (eingespielt per SQL, nicht per `apply_migration`); Nachweis ist dieses Dokument.

## 4. Nicht geprüft
- Aufruf über die REST-Schnittstelle mit echtem Konto (Netz der Sitzung sperrt den Host). Erster echter Test: im Spiel mit einem Cloud-Charakter die Quests öffnen.
- Nebenläufigkeit, Fristablauf und der `qrid`-Abgleich auf echtem Supabase (lokal und in der CI getestet).

## 5. Rücknahme
In umgekehrter Reihenfolge, nur nach Freigabe: Katalog (`delete … version = 1`, nur solange keine Rotation ihn nennt, sonst `aktiv = false`), `rollback_q4…`, `rollback_q3…`, `rollback_q2…`, `rollback_q1…`, `rollback_b4…`.

## 6. Offen
- Dev ist nicht mehr leer (spiegelt Produktion); `install_dev.sh` bricht dort im Preflight ab, bis Dev geleert ist.

## 7. Nachtrag B2 (11.12.2026, Auftrag Pascal)
- B2 (`delete_character`: Profil zuerst sperren, dann Charakter – keine Verklemmung mit der Kontolöschung mehr) zuerst auf Dev, dann live.
- Dev: Rauchtest in einer zurückgerollten Transaktion (Charakter angelegt und gelöscht, unbekannter Charakter `not_found`, Protokolleintrag vorhanden).
- Live: Vorprüfung auf die erwartete Fassung (Fingerabdruck `cef84b4d…`), keine aktiven Sitzungen. Danach Fingerabdruck live (474 Zeilen, md5 `c91151ba…`) **= frisches `schema.sql` + Katalog v1** (lokal, Modus mit automatischen Rechten). Produktion entspricht damit vollständig dem getesteten Stand von `main` (ohne `rwi`).
- Rücknahme: `supabase/rollback_b2_loeschreihenfolge.sql`.

## 8. Nachtrag Q5 Levelkurve (15.12.2026, Auftrag Pascal)
- Q5 (`quest_level_sekunden` auf XP-Kurve V2, `docs/QUEST_Q5_LEVELKURVE.md`) zuerst auf Dev, dann live; Client-Kurve seit PR #26 (14./15.12.) live.
- Dev: Vorprüfung bestanden, danach Prüfwert `c0fe0f58…`, Fingerabdruck `549785…` (474 Zeilen), Summe 1→50 = 18.365,63 s; Rauchtest in zurückgerollter Transaktion (Charakter anlegen, mit `lv 50` speichern → bestätigtes Level 1).
- Live: vorher Fingerabdruck `c91151ba…`, Prüfwert `a55bdf01…`, keine aktiven Sitzungen; danach Prüfwert `c0fe0f58…`, Fingerabdruck `549785…` = Dev = lokaler Endstand (frisches `schema.sql` + Katalog v1), Summe 18.365,63 s.
- Rücknahme: `supabase/rollback_q5_level_kurve.sql` (vor `rollback_q4…`).
