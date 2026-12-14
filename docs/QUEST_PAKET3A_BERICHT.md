# Quest-System Paket 3a: bestätigte Werte

Stand 08.12.2026 · Zweig `quest/paket3a-bestaetigte-werte` (Basis `origin/main` `7ed3010`) · **nicht committet, nicht installiert, nicht live**.
Grundlage: `docs/QUEST_PAKET2_BERICHT.md` (§1 K2, §6, §8), Fachregeln `rw-gamedesign`, Plan `rw-architekt`.

## 1. Was und warum
`save_character` pflegt jetzt nach jedem erfolgreichen Speichern den serverseitig anerkannten Stand `character_confirmed` (Level und Zähler).
Bisher hat niemand diese Tabelle geschrieben (K2). Ohne bestätigte Werte kann Paket 3b weder die Queststufe (K1) noch Startstände für Tages- und Wochenquests festschreiben.

Die Clientwerte bleiben Meldungen des Clients. Der Server übernimmt sie nur aus einer Positivliste und nur mit Ratenbegrenzung je Schlüssel.
Außerdem schreibt das Speichern abgelaufene Gutschriften fest. Das ergibt sich allein aus dem gespeicherten Status und der Serverzeit:
- `im_spielstand` → `endgueltig`
- `offen` → `verfallen`

## 2. Entscheidungen
Alle: **entschieden von Claude im Auftrag Pascal 07.12.2026** (freie Hand). Fachregeln von `rw-gamedesign`.

| | Entscheidung | Umsetzung |
|---|---|---|
| F1 | `character_confirmed` ist der anerkannte Stand, keine zweite Tabelle | Neue Spalte `zeit` statt neuer Tabelle |
| F2 | Level nur mit Ratenbegrenzung. Start „unbestätigt“, erste Bestätigung ab Level 1, Bucket beginnt bei `characters.created_at` | Der Schritt L → L+1 kostet `L·40 / XPH(Stufe von L)` Stunden (`quest_level_sekunden`). XPH je Stufe 1–5: 9000 / 16000 / 25000 / 37000 / 40000. Stufengrenzen über `quest_stufe` (BAND_LO 1/8/16/26/38), XP je Level `S.lv*40`, Obergrenze 50 (LV_CAP), alles aus `index.html` |
| F3 | Unplausible Werte werden gekürzt (also verzögert) und protokolliert. Speichern gelingt immer | Kein Fehler bei Clientdaten. Der Spielstand wird unverändert gespeichert. Protokoll in `quest_audit` (s. u.) |
| F6 (b) | B4 ist live nicht eingespielt | Die Migration prüft vor jeder Änderung `md5(prosrc)` von `save_character` gegen die B4-Fassung `c8d0c1d9…`. Weicht sie ab: Abbruch mit „B4 zuerst einspielen“, nichts geändert. Rollback Q2 stellt die B4-Fassung wörtlich wieder her |
| E1 (A) | Einmaliger Startstand aus dem gültigen Clientwert, danach nur Ratenwachstum. Level ist ausgenommen | **Auslegung, siehe §6, Entscheidung 1:** Der Startstand gilt beim Anlegen der Zeile für alle 43 Schlüssel (fehlend oder ungültig = 0). Ein Schlüssel, der in einer bestehenden Zeile fehlt, beginnt bei 0 |
| E2 | Zeitbezug je Schlüssel | `character_confirmed.zeit jsonb`: Schlüssel → Unix-Sekunden (≤ 6 Nachkommastellen), `level` für das Level. Prüfung über `quest_zeit_ok`. Der Wächter lässt die Werte nur steigen |
| E3 | walk höchstens 25.000 m/h | In `quest_raten` |
| Testmodus | Bei `test = true` wird nichts übernommen, die Zeitbezüge bleiben stehen | Frühes Überspringen. Das Budget spart in dieser Zeit weiter an, höchstens 12 h |

**Positivliste und Raten** liegen als Code in der immutable Funktion `quest_raten()`, nicht als Tabelle. Gründe:
- Änderungen gehen nur über eine geprüfte Migration.
- Kein Betriebsweg (service_role, Dashboard) kann die Grenzen still lockern.
- Es braucht keine weiteren RLS-Regeln oder Rechte.

Inhalt der Liste (43 Schlüssel, Rate je Stunde):

| Schlüssel | Rate/h |
|---|---|
| kills, kt.normal | 150 |
| kt.rare | 40 |
| kt.elite | 15 |
| kt.boss | 6 |
| kt.area | 4 |
| nodes.* (6) | 300 |
| col.* (15 Grundstoffe) | 1500 |
| col.* (10 seltene) | 200 |
| crafted.{axt, spitzhacke, trank, rune0, rune1} | 300 |
| walk (Meter) | 25000 |

Ausrüstungs-IDs mit `|` stehen nicht in der Liste und werden deshalb nie übernommen.

**Token-Bucket je Schlüssel** (`quest_nach_speichern`), mit R = Rate je Stunde:
- `t_eff = max(t_k, jetzt − 12 h)`
- `Übernahme = min(Client − bestätigt, floor(R·(jetzt − t_eff)))`
- `t_k := t_eff + Übernahme/R`

Eigenschaften:
- **Auslegung, siehe §6, Entscheidung 2:** Der 12-h-Puffer wird schon vor der Budgetberechnung angewendet. So gilt die Obergrenze R·12 h je Speichern.
- Der Rest bleibt in `t_k` erhalten, häufiges Speichern bringt deshalb nichts zusätzlich.
- „jetzt“ ist `clock_timestamp()` **nach** der Sperre von `character_confirmed`.
- Ein sinkender Clientwert ändert nichts.
- Clientwerte werden verworfen, wenn sie keine JSON-Zahl, negativ, nicht ganzzahlig (außer walk: abgerundet) oder ≥ 10¹² sind, oder wenn `stats` kein Objekt ist (`quest_clientwert`).

**Protokoll:** Nur wenn der Rückstand nach dem Speichern größer als R·1 h ist (beim Level: mehr als 1 h Levelzeit). Grund `bestaetigung_rueckstand`, höchstens 1 Eintrag je Charakter, Schlüssel und Stunde. Neuer Index `quest_audit_zeit (character_id, at)`.

**quest_state:** unverändert (Signatur, `aktivierung.tag_woche = false`, Grund weiterhin `gesperrt_bis_paket_3`).

## 3. Objekte und Sperrfolge
Dateien:
- Migration: `supabase/migration_q2_quest_bestaetigung.sql`
- Rücknahme: `supabase/rollback_q2_quest_bestaetigung.sql`
- `supabase/schema.sql` auf Endstand

Neu bzw. geändert:
- Spalte `character_confirmed.zeit`
- `character_confirmed_guard` (Zeitbezüge steigen nur)
- Index `quest_audit_zeit`
- Funktionen `quest_zeit_ok`, `quest_raten`, `quest_level_sekunden`, `quest_clientwert` (rein) und `quest_nach_speichern`. Letztere ist `SECURITY DEFINER` mit festem search_path und für keine Rolle ausführbar, auch nicht für service_role (beide Rechte-Modi).
- `save_character`: eine Zeile mehr, der Aufruf nach Update und Versionsprüfung

`quest_nach_speichern` nimmt die Identität nur aus `auth.uid()`. Für einen fremden Charakter liefert es `not_found`.

Sperrfolge:
1. Profil (key share, wie B4)
2. Charakterzeile (for update)
3. Update
4. `character_confirmed` (for update)
5. `quest_audit` (nur Einfügen)
6. `quest_rewards`

Keine Beratungssperre. Das entspricht der Quest-Sperrfolge aus Paket 2.

## 4. Tests
| Suite | Ergebnis |
|---|---|
| `bash supabase/tests/run.sh` (beide Modi), PG17 und PG16 | **545/545 je Modus** (vorher 473; +68 Fälle Umsetzung, +4 Fälle QA-Prüfung `rw-qa`: Uhr zurückgestellt, schräge Clientdaten, Drosselung je Schlüssel) |
| `quest-sperren.mjs` (QS-1 … QS-15) | **52/52** (vorher 21). Nach der letzten Korrektur: 3 × PG16, 1 × PG16 mit `Q_MIX=200`, 3 × PG17, alle 52/52. Vorher siehe „Fehlschlag untersucht“ |
| `b2-sperren.mjs` | 59/59 (PG16, PG17); 2 bekannte Fehler wie bisher bestätigt (B-6b, B-4c) |
| `installation.mjs` | 273/273 (PG16, PG17) |
| `rechte-audit.mjs` | 29/29 (PG16, PG17) |
| `konto-integration.mjs` | 63/63 (PG16, PG17) |
| weitere DB-Suiten aus `run-all-db.sh`, einzeln auf PG17 (run, fenster, gruppe, eventende, semantik, produktion, dev-umgebung, konto-regel, loesch-trigger, slot3-f9, profil-ableitung, worker, worker-a1, stuck, hotfix-resume, operatoren, operator-edge, operator-korrekturen, operatoren-limit, operatoren-parallel, sa-untersuchung, diagnose-test) | alle grün, 0 rot |
| `npm test` (Browser, Attrappe) | 239/239 |

**Abschnitt 21** (`supabase/tests/10_tests.sql`). Den Zeitablauf simulieren die Tests, indem sie die gespeicherten Zeitbezüge zurücksetzen. Das geschieht über ein Testgerüst als Superuser (`session_replication_role`).
- Konstanten: Positivliste, Level-Kosten, Clientwert-Prüfung.
- E1: Startstand, unbekannte und ungültige Werte, Ausrüstungs-IDs; ein später auftauchender Schlüssel beginnt bei 0.
- Rate: +150 je Stunde, sinkender Wert, 12-h-Puffer, walk 25.000 m/h.
- `clock_timestamp` statt `now()`: Zeitmessung innerhalb einer Transaktion.
- Level-Bucket: frischer Charakter (Level 4 nach 100 s), Schritt +1, Level 50 nach 12 h, alter Charakter sofort Level 40.
- Testmodus.
- 360 Speichervorgänge im 10-s-Takt über 1 h: Betrug bleibt bei ~150 kills; ehrliches Spiel (120 kills/h, 5 km/h, 360 Holz/h) wird vollständig übernommen, Rückstand nie größer als 1, kein Protokolleintrag.
- Protokoll und Drosselung.
- Rechte: authenticated, anon und service_role können die interne Funktion nicht aufrufen; fremder Charakter; Platz 3 gesperrt; Identität aus `auth.uid()`.
- Wächter, Format.
- Statische Reihenfolge in `save_character` und `quest_nach_speichern`.
- Kaskade beim Löschen des Kontos.

**Angepasste Paket-2-Fälle**, weil sich das Verhalten bewusst geändert hat:
- 20l: Speichern schreibt abgelaufene Gutschriften fest.
- 20l: Speichern legt bestätigte Werte an, aber nur aus der Positivliste.
- Die Liste der reinen Rechenfunktionen ist um die 4 neuen ergänzt.

**quest-sperren.mjs:**
- QS-13a–h: `save_character` mit Bestätigung gegen `delete_account`, `delete_character`, Mehrzeilen-DELETE und `quest_state`, je beide Reihenfolgen, mit Haltepunkt nach dem Speichern.
- QS-13i: Mischlast. Ergebnis 0 × 40P01, keine verwaisten Daten.
- QS-14: Katalogvergleich (beide Modi):
  - altes Schema + Q1 = `schema.sql` ohne 3a
  - der Q1-Stand enthält `save_character` wörtlich in B4-Fassung
  - altes Schema + Q1 + Q2 = `schema.sql`
  - Rollback Q2 = Q1-Stand
  - erneutes Einspielen gelingt
  - Rollback Q2 + Q1 = altes Schema
- QS-15: `lock_timeout`. Migration und Rollback brechen hinter einer offenen **Lese**transaktion auf `character_confirmed` nach 5,0 s ab (PG16 und PG17), ohne Rückstände.
- QS-15: Vorprüfungen:
  - Fassung vor B4 → „B4 zuerst einspielen“
  - ohne Q1 → Abbruch
  - Q2 doppelt → Abbruch
  - Rollback Q2 ohne Q2 → Abbruch
  - `rollback_q1` verweigert, solange Q2 eingespielt ist
  - Reihenfolge B4 → Q1 → Q2 ergibt den Q2-Stand

**Ein Fehlschlag untersucht:** In einem PG16-Lauf meldete QS-13i eine unerwartete Meldung, `email_not_verified`. Mit 200 Runden ließ sie sich nachstellen.
- Ursache ist bestehendes B4-Verhalten: `save_character` prüft `is_verified` vor der Profilsperre. Ist das Konto in dem Moment schon gelöscht, kommt diese Meldung statt `version_conflict`.
- Das ist keine Verklemmung und keine Folge von 3a. `b2-sperren` lässt die Meldung in seiner Mischlast ebenfalls zu.
- QS-13i erlaubt sie jetzt mit Begründung.
- Vor dieser Korrektur waren von 9 Läufen 2 rot: einmal 1 Fehler (QS-13i, wie oben) und im allerersten PG16-Lauf 2 Fehler.
- Für den allerersten Lauf wurde die Fehlerzeile nicht mitgeschrieben. Die Ursache ist dort **nicht belegt**; vermutlich dieselbe.
- `run-all-db.sh` lief nicht als Ganzes, die Suiten liefen einzeln.

**Nachgezogen:**
- `installation.mjs`: 61 statt 56 Funktionen in public.
- `supabase/dev/rollback_dev.sql`: Manifest neu erzeugt mit `rollback-manifest.mjs`.
- `b2-sperren.mjs` V6-15: Ziel ist die B4-Fassung = `schema.sql` ohne den Q2-Aufruf.
- `docs/DEV_INSTALLATIONSFREIGABE.md`: neuer Hash, siehe unten.

## 5. Mutationsproben
Je Schutz absichtlich entfernt, alle rot:

| Probe | erkannt durch |
|---|---|
| Testmodus entfernt | 2 SQL-Fälle |
| Positivliste + `night` | 5 |
| Clientwert ohne Prüfung | 1 + Abbruch (Prüfregel der Tabelle) |
| Ratenbegrenzung entfernt | 16 |
| ohne 12-h-Puffer | 4 |
| Level ohne Bucket | 6 |
| `now()` statt `clock_timestamp()` | 2 |
| Aufruf vor dem Update | 1 (statisch) |
| `for update` auf `character_confirmed` entfernt | 1 (statisch) |
| `grant execute … to authenticated` | 4 |
| `service_role`-Revoke fehlt (legacy) | 2 |
| `service_role`-Revoke fehlt nur in der Migration | QS-14 legacy, 2 |
| Drosselung entfernt | 4 |
| E1 auch für bestehende Zeilen | 2 |
| Wächter `zeit` entfernt | 4 |
| Identität ohne `account_id = uid` | 1 |
| Gutschriften ohne Fristprüfung | Abbruch (Wächter verweigert, Speichern scheitert) |
| B4-Vorprüfung entfernt | QS-15, 2 |

Die Proben „Aufruf vor dem Update“ und „Sperre entfernt“ fallen nur statisch auf, weil die Charakterzeile das Speichern ohnehin serialisiert. Verhaltensseitig deckt QS-13 die Sperrfolge ab.

## 6. Für Pascal / Auftraggeber zu bestätigen
1. **Auslegung E1:** Der Startstand gilt nur beim **Anlegen** der Zeile. Wörtlich „je Schlüssel“ hätte eine Lücke für Paket 3b:
   - Ein Client hält einen Schlüssel zurück, etwa `kills`, bis eine Quest aktiviert ist.
   - Danach meldet er einen beliebigen Wert und bekäme ihn als Startstand ungebremst.

   Ehrlichen Spielern geht nichts verloren: Fehlende Werte holen mit der Rate auf, sie werden also nur verzögert.
2. **Auslegung 12-h-Puffer:** Der Puffer wirkt auch vor der Budgetberechnung, als Bucket-Kapazität. Sonst bekäme der erste Speichervorgang nach langer Pause mehr als R·12 h.
3. **Gutschriften:** Das Festschreiben nach Fristende läuft auch im Testmodus, weil es nur von Serverzeit und gespeichertem Status abhängt. Der Abgleich `offen ⇄ im_spielstand` über die rid-Liste bleibt für 3b/3c **offen** und ist nicht gebaut.

## 7. Risiken und Sicherheitsbefunde
- **mittel – Zähler bleiben Client-Meldungen**, nur gedeckelt. Ein Cheater bekommt dauerhaft bis zu R/h, ohne zu spielen, zum Beispiel 6 Bosse/h.
  - Für Quests vertretbar: Der Fortschritt zählt als Differenz zum festgeschriebenen Startstand.
  - Vor Ranglisten oder Handel neu bewerten.
- **mittel – E1** übernimmt beim ersten Speichern beliebige gültige Werte (< 10¹²). Für Quests wirkungslos (Differenz), für Ranglisten nicht.
- **mittel – Level-Schutz wirkt nur ~1,6 h.** Level 1 → 50 kostet insgesamt ~5.800 s. Bei Charakteren, die älter als ~1,6 h sind, gibt der angesparte Puffer (höchstens 12 h) beim ersten Speichern sofort Level 50 frei. Test 21d hält das als bekanntes Risiko fest.
  *Nachtrag 14.12.2026 (Q5, vorbereitet, nicht eingespielt):* Mit der XP-Kurve v2 kostet Level 1 → 50 insgesamt 18.365,63 s (~5,1 h); die Grenze bleibt bestehen (Summe < 12-h-Puffer). Details: `docs/QUEST_Q5_LEVELKURVE.md`.
- **niedrig – `quest_audit` wächst** bei Dauer-Cheatern um höchstens 44 Einträge je Charakter und Stunde (43 Schlüssel + Level). Eine Aufbewahrungsregel fehlt; beim Löschen werden die Einträge per Kaskade entfernt.
- **niedrig – `email_not_verified`** statt `version_conflict` bei gleichzeitiger Kontolöschung. Bestehendes Verhalten, verrät nichts Fremdes.
- **behoben – Rollback Q1 nach Q2:** `save_character` hätte danach eine verwaiste Funktion aufgerufen, jedes Speichern wäre gescheitert. `rollback_q1` verweigert jetzt mit Vorprüfung.
- **Laufzeit:** Je Speichern kommen hinzu: 1 Zeilensperre, eine Schleife über 43 Schlüssel, höchstens 1 Update von `character_confirmed`, 1 Update auf `quest_rewards` (nur abgelaufene) und bei Rückstand 1 Einfügen ins Protokoll. Nicht gemessen gegen echtes Supabase.

## 8. Einspielen und Rollback
**Reihenfolge:** B4 (`migration_b4_speichern_reihenfolge.sql`, eigene Freigabe) → Q1 → Q2.

Einspielen jeweils mit `psql -X -v ON_ERROR_STOP=1 -f <datei>`, ohne `-1`, über Port 5432.

`lock_timeout` ist 5 s:
- Die Migration braucht ACCESS EXCLUSIVE auf `character_confirmed`; schon ein Leser wie `quest_state` blockiert.
- `characters` wird nicht gesperrt.
- Laufende Speichervorgänge benutzen bis zu ihrem Ende die alte Fassung.

**Rollback Q2:**
- Verloren gehen nur die Zeitbezüge (`zeit`).
- Erhalten bleiben bestätigte Level und Zähler, Protokolleinträge und festgeschriebene Gutschriften (`endgueltig`/`verfallen` sind bewusst endgültig).
- Danach schreibt niemand mehr in `character_confirmed`.
- Wird Q2 erneut eingespielt, beginnen die Buckets neu. Es gibt keine zweite E1-Übernahme, weil die Zeile schon existiert.

**Installationsdatei** (`supabase/dev/build.sh`): SHA-256 `c520f9598254c2f797df2b5025611981f260e322105fd981cbb0215cf6b3e544` (2794 Zeilen, zweimal identisch). Gilt erst nach Merge und Freigabe.

## 9. Nicht live geprüft
- Echtes Supabase: `auth.uid()`, PostgREST, Standardrechte, Advisors.
- Laufzeit unter Last.
- Live-Fassung von `save_character`: Die Vorprüfung ist nur lokal gegen die Dateien B4 bzw. „vor B4“ getestet.
- Der Client (`index.html`) ist unverändert. `npm test` lief gegen die Attrappe, die `quest_nach_speichern` nicht nachbildet.
