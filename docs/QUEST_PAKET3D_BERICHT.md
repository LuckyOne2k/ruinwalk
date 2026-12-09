# Quest-System Paket 3d: Abgleich und Begrenzung

Stand 09.12.2026 · Zweig `quest/paket3d-abgleich` (Basis Paket 3c, `d49c2af`) · **nicht committet, nicht installiert, nicht live**.
Grundlage: `docs/QUEST_PAKET3C_BERICHT.md` (§6 Vorschlag 3d, §10 B4), `docs/QUEST_PAKET3B_BERICHT.md`, `docs/QUEST_PAKET3A_BERICHT.md`, Entscheidung Pascal (Abgleich auch im Testmodus).

## 1. Was und warum
Ohne 3d setzt kein Server-Pfad eine Gutschrift auf `im_spielstand`. Nach 14 Tagen wird deshalb jede Gutschrift `verfallen`, auch eine schon angewandte. Die Buchhaltung ist dann falsch (3c §6).
Außerdem wächst die Antwort von `quest_state` mit der Zeit (B4).

| Neu/geändert | Art | Zweck |
|---|---|---|
| `quest_qrid(p_data jsonb) → text[]` | reine Funktion, für keine Client-Rolle ausführbar | rid-Liste aus dem Spielstand: nur ein Array, davon die **letzten** 1000 Einträge; nur Strings bis 160 Byte. Alles andere ergibt eine leere Liste. Wirft nie |
| `quest_nach_speichern` (Q2) | intern, aus `save_character` | Abgleich `offen ⇄ im_spielstand` nach den bestätigten Werten und **vor** dem Fristblock |
| `quest_state` (Q1) | Client-RPC | Begrenzte Antwort (B4) und zutreffende Angabe `aktivierung` |

## 2. Entscheidungen und Auslegungen
| | Umsetzung |
|---|---|
| Testmodus (Pascal) | Der Abgleich läuft auch bei `test = true`. Bestätigte Werte werden dort weiterhin nicht übernommen (3a unverändert) |
| Abgleich | Gilt für eigene Gutschriften mit Status `offen`/`im_spielstand`, deren Frist noch **mindestens 1 s** läuft. Steht die rid in der Liste: `im_spielstand`, sonst `offen`. Nur Zeilen, deren Status sich ändert |
| 1-s-Abstand (Auslegung Claude) | Der Wächter `quest_rewards_guard` erlaubt `offen ⇄ im_spielstand` nur bis `gueltig_bis`, gemessen mit seiner eigenen `clock_timestamp()`. Ohne Abstand könnte eine Gutschrift genau zwischen Filter und Wächter ablaufen. Das Speichern bräche dann ab. Folge: In der letzten Sekunde vor Fristende wird nicht mehr abgeglichen |
| Welche 1000 (Auslegung Claude) | Die **letzten** 1000, weil der Client neue rids hinten anhängt und die neuesten 1000 behält (`S.qrid`, `slice(-QR_MAX)`). Die Arbeit ist auch bei 5000 Einträgen auf 1000 begrenzt |
| Reihenfolge | Abgleich vor dem Fristblock: Nach Fristende wird aus dem zuletzt abgeglichenen Status `endgueltig` bzw. `verfallen`. **Hinweis:** Innerhalb eines Speichervorgangs sind beide Mengen disjunkt (Frist läuft ≥ 1 s bzw. ist abgelaufen). Eine vertauschte Reihenfolge liefert deshalb dasselbe Ergebnis. Die Reihenfolge prüft nur ein statischer Test (§6, M1) |
| B4 `quests` | Nur Zeilen der laufenden Perioden (`inst_key` = `d:<tag>` bzw. `w:<woche>`). Zeilen ohne Periode (Story, Neben, Event, Prüfung) liefert `quest_state` nicht mehr. Heute gibt es dafür keinen Anlegeweg, und der Client nutzt sie nicht (siehe §8) |
| B4 `gutschriften` | Alle mit `gueltig_bis > Serverzeit − 14 Tage`: die laufenden zum Buchen, `endgueltig`/`verfallen` noch 14 Tage nach Fristende zum Bereinigen von `S.qrid`. Je Charakter sind das höchstens etwa 100 (≤ 3 Tages- und 3 Wochenquests je Periode über 28 Tage) |
| `aktivierung` | `{tag_woche, grund}`. `tag_woche` ist true bei bestätigtem Level ohne Testmodus. `grund` ist `null`, `level_unconfirmed` oder `testmodus`, also dieselbe Logik wie `quest_aktivieren`. Ersetzt `gesperrt_bis_paket_3` |
| Vorprüfung Q4 | Q3 ist vorhanden und Q4 nicht. Außerdem prüft sie `md5(prosrc)` von `quest_state` (Q1-Fassung) und `quest_nach_speichern` (Q2-Fassung), wie Q2 es für B4 tat. Weicht eine ab, bricht die Migration ab. Sonst stellte Rollback Q4 einen falschen Stand her |

**Client-Verträglichkeit** (nur gelesen, `index.html`):
- `aktivierung` kommt im Client nicht vor (`grep` ergibt 0 Treffer).
- `quests` wertet der Client nur über `qsCur` aus (`inst_key` muss der laufenden Periode entsprechen) und über `qsNeedAkt` (Rotation der laufenden Periode). Ältere Zeilen hat er schon bisher ignoriert.
- `qsBook` bucht nur `offen`. Laufende Gutschriften werden immer geliefert.
- `qsBook` entfernt rids mit `endgueltig`/`verfallen` aus `S.qrid` und lässt unbekannte stehen.
- `qsHTML` braucht die Gutschrift erledigter Quests der laufenden Periode. Deren Frist (Abschluss + 14 Tage) läuft immer noch.
- Feldnamen oben, je Questzeile und je Gutschrift sind unverändert (Test 23f).
- Zusatzversuch: Die Attrappe wurde **vorübergehend** wie Q4 begrenzt. `ONLY=quests,datenfluss` ergab 29/29. Danach wurde die Attrappe byte-gleich zurückgesetzt.

## 3. Ablauf und Sperrfolge
In `save_character` → `quest_nach_speichern` ändert sich die Sperrfolge nicht (wie 3a):
Profil (key share) → Charakterzeile (for update) → Update → `character_confirmed` (for update, nicht im Testmodus) → `quest_audit` → `quest_rewards` (Abgleich, dann Fristblock).
- Der Abgleich prüft das Eigentum erneut (`exists … account_id = uid`).
- Keine Beratungssperre, kein `now()`.
- `quest_state` bleibt ohne schreibende Sperre.

## 4. Dateien
| Datei | Änderung |
|---|---|
| `supabase/migration_q4_quest_abgleich.sql` | neu. `begin; set local lock_timeout = '5s';` Vorprüfung vor jeder Änderung (Q3 vorhanden, Q4 nicht doppelt, Ausgangsfassungen per md5). Danach `quest_qrid` mit `revoke`, `quest_nach_speichern`, `quest_state`. Nur Funktionen, keine Tabellensperre |
| `supabase/rollback_q4_quest_abgleich.sql` | neu. Vorprüfung, dann `quest_nach_speichern` wörtlich in der Q2-Fassung, `quest_state` wörtlich in der Q1-Fassung, `drop quest_qrid`. Die Daten bleiben |
| `supabase/rollback_q3_quest_abschluss.sql` | Vorprüfung ergänzt: verweigert, solange Q4 eingespielt ist |
| `supabase/schema.sql` | Endstand: zwei Funktionen in place geändert, neuer Block „Quests – Paket 3d“ mit `quest_qrid` |
| `supabase/tests/10_tests.sql` | Abschnitt 23 neu. Sollwert-Nachzüge in 20h, 20l und in der Liste der reinen Funktionen (§5) |
| `server/instance/tests/quest-sperren.mjs` | QS-21a–c, QS-22. QS-10/14/20 auf die Kette Q1 → Q4 erweitert. Der Q3-Stand wird aus `schema.sql` abgeleitet; die Funktionstexte kommen dabei aus `migration_q1`/`migration_q2`, nicht aus dem Rollback |
| `server/instance/tests/installation.mjs` | **reiner Sollwert-Nachzug:** 68 statt 67 Funktionen in public |
| `supabase/dev/rollback_dev.sql` | Manifest mit `rollback-manifest.mjs` neu erzeugt: `quest_qrid` neu, 2 Fingerabdrücke geändert |
| `docs/DEV_INSTALLATIONSFREIGABE.md` | neuer Hash |
| `tests/fake_supabase.js` | Schalter `abgleich` wie `schema.sql`: standardmäßig **an**, letzte 1000 Einträge, nur Strings bis 160 Byte, 1-s-Abstand, auch im Testmodus. Begründung: Nach Q4 gleicht der echte Server immer ab. `abgleich=false` bildet weiterhin den Stand Q3 + 3c ab (Testschleifen in `quests.js`). **Nachtrag rw-qa:** `quest_state` der Attrappe ist jetzt ebenfalls wie Q4 begrenzt (nur laufende Perioden, Gutschriften mit `gueltig_bis` > Serverzeit − 14 Tage, `aktivierung` = `{tag_woche, grund}`); `abgleich=false` liefert weiter die Q3-Antwort |

Unverändert: `index.html`, `rwi`, Engine. Nachtrag rw-qa: `tests/cases/quests.js` (+1 Test „QA Paket 3d: begrenzte Antwort“), `supabase/tests/10_tests.sql` (+4 Fälle 23f2/23f3), `quest-sperren.mjs` (+2 Fälle QS-22, md5-Vorprüfung `quest_nach_speichern`).

## 5. Tests
| Suite | Ergebnis |
|---|---|
| `bash supabase/tests/run.sh`, PG17 und PG16, beide Modi | **695/695 je Modus** (vorher 615; +80 Fälle Abschnitt 23) |
| `quest-sperren.mjs` (QS-1 … QS-22) | **109/109** (vorher 83). 6 Läufe: 3 × PG17, 2 × PG16, 1 × PG16 mit `Q_MIX=200` (dazu der Lauf in `run-all-db`); alle 109/109, 0 × 40P01, kein Flackern |
| `run-all-db.sh` PG17 | **alle 34 Suiten grün** („ALLES BESTANDEN“), u. a. `quest-sperren` 109/109, `installation` 273/273, `rechte-audit` 29/29, `b2-sperren` 59/59, `produktion` 222/222, `supabase-schema` 695, k2-compare ohne Deadlock, Dungeon-Läufe ohne Probleme. PG16: nur SQL-Suite und `quest-sperren`, nicht `run-all-db` als Ganzes |
| `npm test` (Browser, Attrappe) | **257/257** in zwei vollständigen Läufen mit der angeglichenen Attrappe (vor und nach den Mutationsproben). Dazu `ONLY=quests` 24/24 und der B4-Zusatzversuch 29/29 |

**Sollwert-Nachzüge** in Bestandstests (bewusste Verhaltensänderung):
- 20h `aktivierung`: jetzt `{tag_woche: true, grund: null}`.
- 20h Questzeilen: 0 statt 2, weil die Story-Zeile und die Tageszeile vom 24.11. nicht zur laufenden Periode gehören. Gutschriften weiterhin 2.
- 20l `st:test.4`: Der Spielstand führt die rid nicht in `qrid`. Die Gutschrift wird deshalb `offen` statt `im_spielstand`, an zwei Stellen. Die Clientangabe „endgueltig“ wird weiterhin ignoriert.
- Liste der reinen Funktionen um `quest_qrid` ergänzt.

**Abschnitt 23:**
- 23a `quest_qrid`:
  - leer bei null, Nicht-Objekt, ohne `qrid`, Objekt, Zahl, JSON-null, String, Wahrheitswert;
  - gemischte Liste: nur Strings;
  - 5000 Einträge: die letzten 1000; genau 1000: alle;
  - Strings über 160 Byte, darunter 300.000 Zeichen: ignoriert;
  - immutable, kein SECURITY DEFINER, für anon/authenticated nicht ausführbar.
- 23b Abgleich:
  - in beide Richtungen;
  - nach Fristende `offen` → `verfallen` trotz rid, `im_spielstand` → `endgueltig`;
  - **Rücksetzen** auf einen alten Stand ohne die rids: wieder `offen`, `quest_state` meldet `offen`;
  - Stand ganz ohne `qrid`: alles laufende `offen`;
  - `endgueltig`/`verfallen` bleiben, mit und ohne rid;
  - veraltete Version: `version_conflict`, nichts geändert;
  - Grenzfall Restfrist 0,5 s: kein Abgleich, Speichern gelingt.
- 23c Testmodus: Abgleich in beide Richtungen, keine bestätigten Werte.
- 23d kaputte `qrid`: Objekt, Zahl, null, gemischte/verschachtelte Einträge, falsche Schreibweise, 5000 Einträge, 2 × 300.000 Zeichen. Das Speichern gelingt jedes Mal, nur exakte rids wirken.
- 23e fremd:
  - gleiche rid bei B: ohne Wirkung;
  - A speichert den Charakter von B: `version_conflict`, nichts geändert;
  - B gleicht nur eigene ab;
  - zweiter Charakter desselben Kontos unberührt (nach M8 verschärft);
  - `quest_nach_speichern` nicht direkt aufrufbar;
  - anon: `save_character`, `quest_qrid` und `quest_state` verweigert.
- 23f Begrenzung:
  - laufende Tages-/Wochenzeile ja; gestern, Vorwoche, 300 alte Zeilen und Story nein;
  - Gutschriften: laufende ja, Fristende vor 6 und 13 Tagen ja, vor 15 Tagen nein, 300 alte nein;
  - verzögerter Status (`verfallen`/`endgueltig`) stimmt;
  - Felder unverändert;
  - `aktivierung` in allen drei Fällen;
  - B sieht nur Eigenes; fremd: `not_found`;
  - die Datenbank behält alle Zeilen.
- 23g statisch: Abgleich nach dem Protokoll und vor dem Fristblock, Abstand 1 s, Eigentum, kein `now()`, keine Beratungssperre. `quest_state`: Begrenzung im Text, keine `for update`, nur `p_character`. Kaskade beim Löschen.

**quest-sperren.mjs:**
- QS-21a: `quest_complete` hält ∥ `save_character` mit der rid. Das Speichern wartet und gleicht danach ab (`im_spielstand`).
- QS-21b: umgekehrte Reihenfolge. Der Abschluss wartet und legt `offen` an. Das nächste Speichern mit rid ergibt `im_spielstand`, ohne rid `offen`.
- QS-21c: Mischlast (2 × `quest_complete`, 2 × Speichern mit/ohne rid, `quest_state`). 0 × 40P01, nur `version_conflict`, genau eine Gutschrift.
- QS-22, Katalogvergleich in beiden Modi:
  - altes Schema + Q1 … Q3 = Q3-Stand, + Q4 = `schema.sql`;
  - Rollback Q4 = Q3-Stand;
  - Q4 lässt sich erneut einspielen;
  - Rollback Q4 → Q3 → Q2 → Q1 = altes Schema.
- QS-22, Migration und Rollback:
  - `lock_timeout` direkt nach `begin`, Ende mit `commit`;
  - Vorprüfung vor der ersten Änderung;
  - ohne Q3: Abbruch; mit geänderter `quest_state`: Abbruch; doppelt: Abbruch;
  - Q4 läuft neben offener Lesetransaktion (`quest_rewards`) und Schreibtransaktion (`characters`) in 0,0 s durch;
  - vor Q4 kein Abgleich, nach Q4 Abgleich;
  - `rollback_q3` verweigert bei Q4;
  - Rollback Q4 hinterlässt keine Reste, die Daten bleiben, danach kein Abgleich mehr;
  - Rollback Q4 ohne Q4: Abbruch;
  - danach ist `rollback_q3` möglich.

**Laufzeit** `save_character` (lokal, ohne Netz, 200 Aufrufe nach 100 Aufwärmläufen, 100 laufende Gutschriften, `VACUUM` zwischen den Fällen; Mittelwert in ms):

| Fall | PG17 Q4 | PG17 Q3 | PG16 Q4 | PG16 Q3 |
|---|---|---|---|---|
| ohne `qrid` | 0,79 | 0,79 | 0,66 | 0,57 |
| 1000 rids, Status stabil | 2,04 | 1,34 | 1,61 | 1,24 |
| 1000 rids, jedes 2. Speichern ohne Liste (50 Zeilen kippen je Aufruf) | 5,14 | 1,31 | 4,55 | 0,91 |

Die erste Fassung verglich mit `= any(ql)`: 1000 rids kosteten +3,5 ms. Mit `in (select unnest(ql))` (Hash) sind es +0,7 ms. Der Rest ist `quest_qrid` (0,7 ms für 1000 Einträge). Der Wechselfall ist ein Extremfall: Ein ehrlicher Client kippt Zeilen nur nach einem Rücksetzen.

## 6. Mutationsproben
Jede Probe wurde danach zurückgesetzt und byte-gleich geprüft. Die SQL-Proben liefen im Modus „neu“, die Rollback-Proben mit `quest-sperren`.

| Probe | erkannt durch |
|---|---|
| M1 Abgleich nach dem Fristblock | 1 (nur statisch, 23g; verhaltensgleich, siehe §2) |
| M2 `quest_qrid` ohne 1000er-Grenze | 2 |
| M3 `endgueltig`/`verfallen` zurück auf offen erlaubt (Abgleich + Wächter) | 27 |
| M3a nur der Abgleich erfasst `endgueltig`/`verfallen`, Wächter intakt | Abbruch: Speichern scheitert an `reward_status_transition` |
| M4 Testmodus vom Abgleich ausgeschlossen | 3 |
| M5 `quest_state` ohne Begrenzung | 5 |
| M5b nur die Gutschriften unbegrenzt | 2 |
| M5c `quest_state` ohne `endgueltig`/`verfallen` | 8 |
| M6 1-s-Abstand entfernt | 2 (Grenzfall 23b, statisch) |
| M7 nur Richtung offen → im_spielstand | 19 |
| M8 Abgleich ohne Charakterbezug (alle Charaktere des Kontos) | **überlebte zuerst (0)**; nach Verschärfung von 23e: 1 |
| M9 `quest_qrid` ohne Typprüfung | 1 |
| M10 `aktivierung` wie vor Q4 | 2 |
| M11 `grant execute quest_qrid` an authenticated | 3 |
| M12 Rollback Q4 lässt `quest_qrid` übrig | quest-sperren 5 (QS-10, QS-22) |
| M13 Rollback Q3 ohne Q4-Vorprüfung | quest-sperren 4 |
| M14 Migration Q4 ohne `revoke` für `quest_qrid` | quest-sperren 4 (beide Modi) |

**Zu M8:** Die Probe überlebte, weil der zweite Charakter desselben Kontos beim Prüfen schon in dem Zustand war, den die Mutation erzeugt hätte. 23e hat jetzt einen abweichenden Stand auf dem zweiten Charakter.

## 7. Sicherheitsbefunde und Risiken
**Kein kritischer oder hoher Befund.**

- **niedrig – Status folgt einer Clientangabe.** Ein manipulierter Client kann laufende eigene Gutschriften beliebig zwischen `offen` und `im_spielstand` kippen. Er gewinnt nichts:
  - Die Belohnung wendet ohnehin der Client an (kein Anti-Cheat für Solo-Fortschritt, bekannt).
  - Fremde Charaktere und `endgueltig`/`verfallen` sind nicht erreichbar.
  - Folge: Die Auswertung „angewandt (`endgueltig`) vs. `verfallen`“ ist eine Clientaussage. Vor Handel oder Ranglisten neu bewerten.
- **niedrig – Schreiblast:** Je Speichern kippen höchstens die laufenden Gutschriften des Charakters (≤ ~48) und erzeugen tote Zeilen. `save_character` hat kein Rate-Limit (bekannte Lücke, wie `username_available`). Gemessen: ≤ 5 ms je Aufruf im Extremfall.
- **niedrig – Scan je Speichern:** Abgleich und Fristblock (schon seit 3a) lesen alle Gutschriften des Charakters über den Primärschlüssel-Präfix. Das wächst mit etwa 4 Zeilen je Tag. Ein Teilindex `(character_id, gueltig_bis) where status in ('offen','im_spielstand')` wäre möglich; nicht gebaut, weil keine Messung ihn heute rechtfertigt.
- **niedrig – alte rids im Client:** Ist ein Gerät länger als 28 Tage nicht synchron, liefert `quest_state` die beendeten Gutschriften nicht mehr. Ihre rids bleiben in `S.qrid`, bis die 1000er-Grenze sie verdrängt. Ohne Wirkung auf den Server.
- **Info – Grenzfall 1 s:** In der letzten Sekunde vor Fristende wird nicht abgeglichen (§2).

Geprüft und in Ordnung:
- RLS und Tabellenrechte unverändert.
- `quest_qrid`: `revoke` von public, anon, authenticated; in beiden Modi nicht ausführbar.
- Geänderte Funktionen: SECURITY DEFINER, `search_path` fest, Rechte unverändert (create or replace).
- Identität nur aus `auth.uid()`; der Abgleich prüft das Eigentum.
- Fehlermeldungen unverändert (fremd: `not_found` bzw. `version_conflict`).
- `quest_state` liest das Testmodus-Flag nur am eigenen Charakter.
- Löschkaskade unverändert und getestet.
- Advisors: nicht geprüft (keine Verbindung erlaubt).

## 8. Für Pascal zu entscheiden / zu bestätigen
1. **1-s-Abstand** vor Fristende (§2) und **„die letzten 1000“** bestätigen.
2. **`quest_state` ohne Zeilen ohne Periode:** Story-, Neben-, Event- und Prüfungszeilen liefert `quest_state` nicht mehr. Heute folgenlos. Bekommen diese Bereiche einen Anlegeweg, muss `quest_state` (oder eine eigene RPC) sie wieder liefern.
3. **Fenster 14 Tage** nach Fristende für `endgueltig`/`verfallen` bestätigen.
4. **Reihenfolge Live:** B4 → Q1 → Q2 → Q3 → Q4. Q3 + 3c ohne Q4 ist spielbar, aber die Buchhaltung ist falsch (3c §6). Empfehlung: Q4 zusammen mit Q3.
5. Offen aus 3b: Katalogregel „Positivliste für Ziele“, Katalogpflege durch `service_role`.

## 9. Einspielen und Rollback
- **Reihenfolge:** … → Q3 → Q4, jeweils `psql -X -v ON_ERROR_STOP=1 -f <datei>`, ohne `-1`, über Port 5432.
- Q4 sperrt keine Tabelle. Laufende Speichervorgänge beenden sich mit der alten Fassung.
- **Rollback Q4:**
  - stellt Q2-/Q1-Fassung wörtlich wieder her;
  - die Gutschriften behalten ihren letzten Status, danach gleicht niemand mehr ab;
  - nach Fristende schreibt Q2 wie bisher fest;
  - `quest_state` liefert wieder alles.
- **Rollback Q3** verweigert, solange Q4 eingespielt ist.

**Installationsdatei** (`supabase/dev/build.sh`): SHA-256 `d4f9887f7e88750027f29e87f55a2893197ffa6ea42f93825ed09520a9ed780f` (3009 Zeilen, dreimal identisch erzeugt). Gilt erst nach Merge und Freigabe.

## 10. Nicht live geprüft
- Echtes Supabase: `auth.uid()`, PostgREST, Standardrechte, Advisors, Laufzeit unter Last und mit Netz.
- Die Attrappe bildet `quest_state` seit der QA-Prüfung wie Q4 nach (Begrenzung, `aktivierung`); die Clientverträglichkeit ist damit gegen die Attrappe getestet, nicht gegen echtes PostgREST.
- Echte Geräte.

## 11. Unabhängige QA-Prüfung (rw-qa, 09.12.2026)
- Nachgeprüft: `run.sh` PG16 und PG17 je **699/699** in beiden Modi (695 + 4 neue Fälle); `quest-sperren` 5 × PG17 109/109 (vor den neuen Fällen), danach PG17 **111/111**; `run-all-db.sh` **PG16: ALLES BESTANDEN** (alle Suiten, `quest-sperren` 109, `installation` 273, `supabase-schema` 695); `npm test` 3 × grün (257 vor, 2 × **258** nach der Attrappen-Angleichung); `team-check` 522/0; Hash `install_dev.sql` `d4f9887f…` zweimal reproduziert.
- Ergänzte Tests: Fensterrand im Verhalten (14 Tage ± 1 min; vorher nur statisch geprüft, Fenster 13–15 Tage war nicht festgelegt), „nur Zeilen mit Statuswechsel“ (xmin), md5-Vorprüfung von `quest_nach_speichern` in der Migration (vorher ungetestet), Client gegen begrenzte Antwort.
- Flackern (nicht Paket 3d): QS-9 einmal rot (`andere=2`) unter Parallellast auf PG16; Ursache aus dem Code: Wird `delete_account` vor dem Start von `save_character` festgeschrieben, meldet dieses `email_not_verified` (Prüfung `is_verified` vor der Profilsperre); QS-9 erlaubt nur `not_found|version_conflict`. In 750 weiteren Runden (davon 300 unter Parallellast) nicht reproduziert.
- Hinweis: `interval '14 days'` (Frist in `quest_complete`, Fenster in `quest_state`) rechnet in der Sitzungszeitzone; nur mit UTC (Supabase-Standard) sind es genau 336 h, mit Europe/Berlin über einen Zeitumstellungstag 335/337 h.

