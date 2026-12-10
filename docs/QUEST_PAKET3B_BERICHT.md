# Quest-System Paket 3b: Aktivieren und Abschließen

Stand 08.12.2026 · Zweig `quest/paket3b-aktivieren-abschliessen` (Basis Paket 3a, `4c31451`) · **nicht committet, nicht installiert, nicht live**.
Grundlage: `docs/QUEST_PAKET3A_BERICHT.md`, `docs/QUEST_PAKET2_BERICHT.md`, Plan `rw-architekt`, Belohnungsgrenzen `rw-gamedesign`, Entscheidungen Pascal 08.12.2026.

## 1. Was und warum
Paket 3a liefert bestätigte Werte (`character_confirmed`). Paket 3b nutzt sie: Tages- und Wochenquests lassen sich jetzt aktivieren und abschließen.
Alles Spielrelevante kommt vom Server: Stufe, Zielmenge, Startstand, Fortschritt, Frist und Belohnung. Der Client liefert nur Charakter, Quest und Instanz.

| Neu | Art | Zweck |
|---|---|---|
| `quest_aktivieren(p_character uuid)` | Client-RPC | Legt die Tages- und Wochenquests der aktuellen Rotation für den eigenen Charakter an |
| `quest_complete(p_character uuid, p_quest_key text, p_inst_key text)` | Client-RPC | Schließt eine Tages-/Wochenquest ab und legt genau eine Gutschrift an |
| `quest_defs_belohnung` | Tabellenregel | `check (quest_belohnung_ok(bereich, belohnung))` |
| `quest_belohnung_grenzen`, `quest_belohnung_ok`, `quest_belohnung_stufe`, `quest_menge` | reine Funktionen | Grenzen, Prüfung, Auflösung je Stufe, Zielmenge |

## 2. Entscheidungen
| | Entscheidung | Umsetzung |
|---|---|---|
| F4 (Pascal 08.12.) | Eigene RPC `quest_aktivieren`, nicht automatisch in `quest_state` | `quest_state` ist unverändert |
| Level-Schutz (Pascal 08.12.) | Bleibt wie in 3a, wird später mit der XP-Kurve neu bewertet | Bekannte Grenze, siehe §7 |
| E1-Startwerte (Pascal 08.12.) | Bleiben, vor Ranglisten/Handel nachschärfen | Bekannte Grenze, siehe §7 |
| Grenzen (rw-gamedesign) | Obergrenzen je Bereich und Stufe | Code in `quest_belohnung_grenzen` (nur per Migration änderbar, wie `quest_raten`) |

**Auslegungen (Claude, zur Bestätigung in §8):**
1. **Belohnungsformat:** Das bestehende Format (Client `QUESTS[].r`) ist flach: `{xp, kupfer, items}`. Eine Skalierung je Stufe gab es nicht. Neu und rückwärtsverträglich:
   - `xp` und `kupfer` sind entweder **eine ganze Zahl** (gilt für jede Stufe) oder **genau 5 ganze Zahlen** (je Gebietsstufe 1–5).
   - Eine einzelne Zahl muss die Grenze der **kleinsten** Stufe einhalten, weil die Quest bei jeder Stufe gutgeschrieben werden kann. Eine Liste wird je Stufe gegen die eigene Grenze geprüft. So gilt die Grenze immer für die tatsächlich gutgeschriebene Stufe.
   - `items` ist flach (die Grenzen hängen nicht von der Stufe ab).
   - Die Gutschrift (`quest_rewards.belohnung`) wird für die festgeschriebene Stufe aufgelöst und hat wieder die flache Client-Form.
2. **Zielmenge:** `basis × faktor[stufe]`, **aufgerundet**, mindestens 1; ohne `faktor` = `basis`. Mehrere Ziele auf demselben Zähler: das größte zählt.
3. **Umfang `quest_complete`:** nur Tages- und Wochenquests. Story, Neben, Prüfung und Event haben in 3b keinen Anlegeweg; ein Aufruf dafür liefert `not_found`.
4. **Fehlermeldungen:** fremd, unbekannt, gesperrt (Platz 3 ohne Berechtigung) und Testmodus ergeben einheitlich `not_found` (Plan). `quest_state` meldet für Platz 3 weiterhin `character_locked`.
5. **Periodenwechsel:** Die Perioden ergeben sich aus der Zeit **vor** den Sperren (dafür wird die Rotation gesichert). Angelegt wird nur, solange die Periode nach den Sperren (`clock_timestamp()`) noch läuft. Im Grenzfall um 09:00 legt der Aufruf nichts an (`neu = 0`), der nächste Aufruf schon.
6. **Abgelaufene Quest:** `quest_complete` liefert `{"quest_status":"verfallen"}` **ohne Fehler**, damit der Verfall gespeichert bleibt. „Ziel nicht erreicht“ ist dagegen ein Fehler (`quest_not_ready`); der Verfall anderer Zeilen wird dabei mit zurückgerollt und beim nächsten gelingenden Aufruf nachgeholt.

### Grenzen (rw-gamedesign, Stufe 1–5) – überholt, gültig ist der Nachtrag „Grenzen gesenkt (Pascal 10.12.2026)“ am Ende
| Bereich | xp | kupfer |
|---|---|---|
| Tag | 140 / 300 / 500 / 740 / 980 | 200 / 400 / 900 / 1400 / 2000 |
| Woche | 560 / 1200 / 2000 / 2960 / 3920 | 700 / 1700 / 3600 / 5500 / 8000 |
| Story, Prüfung, Event | 280 / 600 / 1000 / 1480 / 1960 | 350 / 850 / 1800 / 2800 / 4200 |
| Neben (¼ Story, abgerundet) | 70 / 150 / 250 / 370 / 490 | 87 / 212 / 450 / 700 / 1050 |

Gegenstände: `trank` ≤ 5 (Tag ≤ 3), `rune0` ≤ 2, Grundmaterial (`stock, stein, ranke, holz, kraut, eisenerz, fell, kaefer, hauer, gift, knochen, haut, geist, horn, feder`) je ≤ 10, höchstens 3 Arten. Andere Schlüssel als `xp`, `kupfer`, `items` und andere Gegenstände sind nicht erlaubt.

## 3. Ablauf und Sperrfolge
**`quest_aktivieren`**
1. Rotation für Tag und Woche sichern (global, vor jeder Charaktersperre).
2. Profil `for key share`.
3. Charakterzeile `for no key update` (Eigentum `account_id = auth.uid()`, Platz 3, Testmodus).
4. `character_confirmed` `for share`. Ohne bestätigtes Level: `level_unconfirmed` (K1).
5. `t := clock_timestamp()` nach den Sperren.
6. Verfall abgelaufener Tages-/Wochenzeilen.
7. Anlegen: `stufe = quest_stufe(bestätigtes Level)`, `menge_soll = quest_menge(ziele, stufe)`, `start_stand` = bestätigte Zähler der Zielschlüssel (fehlend = 0), `on conflict do nothing`.

Ergebnis: `{server_zeit, stufe, neu, tag, woche}`.

**`quest_complete`**: Schritte 2–6 wie oben (ohne Rotation), dann Questzeile `for update`.
- `verfallen` → `{"quest_status":"verfallen","rid":…}`.
- `aktiv`/`abschlussbereit`: Ziel prüfen (bestätigte Zähler − `start_stand` ≥ `menge_soll` je Schlüssel), sonst `quest_not_ready`. Dann Status `abgeschlossen`.
- Gutschrift aus `quest_defs.belohnung` der festgeschriebenen Version, aufgelöst für die festgeschriebene Stufe, `offen`, gültig 14 Tage ab `t`, `on conflict (character_id, rid) do nothing`.
- Ergebnis aus der gespeicherten Gutschrift: `{quest_status, rid, belohnung, status, gueltig_bis}`. Jeder weitere Aufruf liefert dieselbe Gutschrift.

**Warum `for no key update` auf der Charakterzeile:** Es serialisiert mit `save_character` (for update), `delete_character` und parallelen Quest-Aufrufen, nicht aber mit `quest_state` (key share). Damit sind bestätigte Werte und Questzeilen während des Aufrufs stabil. Die Reihenfolge Profil → Charakter → `character_confirmed` → Questzeilen → Gutschriften ist dieselbe wie in Paket 2/3a und wie die Löschkaskade. Keine Beratungssperre.

Jede schreibende oder lesende Anweisung prüft das Eigentum (`account_id = uid`) erneut. Identität, Stufe, Menge, Startstand und Belohnung sind keine Parameter.

## 4. Dateien
| Datei | Änderung |
|---|---|
| `supabase/migration_q3_quest_abschluss.sql` | neu. `begin; set local lock_timeout = '5s';` Vorprüfung (Q2 vorhanden, Q3 nicht doppelt), reine Funktionen, Katalog sperren und gegen die Regel prüfen (Abbruch mit Anzahl und Liste), Tabellenregel, RPCs, Rechte |
| `supabase/rollback_q3_quest_abschluss.sql` | neu. Vorprüfung, entfernt Regel und 6 Funktionen. Questzeilen und Gutschriften bleiben |
| `supabase/rollback_q2_quest_bestaetigung.sql` | Vorprüfung ergänzt: verweigert, solange Q3 eingespielt ist |
| `supabase/schema.sql` | Endstand (Block „Quests – Paket 3b“, 2 Grants, ein Kommentar im Paket-2-Kopf) |
| `supabase/tests/10_tests.sql` | Abschnitt 22 neu; Sollwerte in Abschnitt 10 und 20h (Liste der Client-Funktionen, reine Funktionen) |
| `server/instance/tests/quest-sperren.mjs` | QS-16 … QS-20; QS-10/QS-14 auf die Kette Q1 → Q2 → Q3 erweitert (neuer Q2-Stand aus `schema.sql`) |
| `server/instance/tests/installation.mjs` | Sollwert 67 statt 61 Funktionen in public |
| `server/instance/tests/rechte-audit.mjs` | Sollwert: 10 Client-Funktionen, 19 statt 17 für authenticated |
| `supabase/dev/rollback_dev.sql` | Manifest neu erzeugt (`rollback-manifest.mjs`): 6 neue `pfn`-Einträge |
| `docs/DEV_INSTALLATIONSFREIGABE.md` | neuer Hash |

## 5. Tests
| Suite | Ergebnis |
|---|---|
| `bash supabase/tests/run.sh` (beide Modi), PG17 und PG16 | **615/615 je Modus** (vorher 545; +70 Fälle Abschnitt 22, davon 2 Fristtests aus der QA-Prüfung und 1 Bereichstest aus dem QA-Befund) |
| `quest-sperren.mjs` (QS-1 … QS-20) | **83/83** (vorher 52). Je 5 Läufe auf PG16 (davon 1 mit `Q_MIX=200`) und PG17, alle 83/83, 0 × 40P01, kein Flackern |
| `run-all-db.sh` PG17 und PG16 | **alle 34 Suiten grün** („ALLES BESTANDEN“), u. a. `b2-sperren` 59/59, `installation` 273/273, `rechte-audit` 29/29, `konto-integration` 63/63, `produktion` 222/222, k2-compare ohne Deadlock, Dungeon-Läufe ohne Probleme |
| `npm test` (Browser, Attrappe) | 239/239 |

**Abschnitt 22** (`supabase/tests/10_tests.sql`). Die aktuelle Rotation ersetzt ein Testgerüst (Superuser, `session_replication_role`) durch bekannte Testvorlagen. Abgelaufene Perioden entstehen als vom Server angelegte Zeilen mit vergangenem Datum.
- 22a Belohnungsregel: Konstanten; gültige Belohnungen (leer, Einzelwert, Stufenliste, Grenzwerte); Überschreitung je Bereich und Stufe; Einzelwert gegen die kleinste Stufe; Gegenstände (Liste, Höchstmengen, Tag-Grenze für `trank`, höchstens 3 Arten); falsche Formen ohne Fehler; Tabellenregel lehnt ab; Auflösung je Stufe; Zielmenge mit Faktor, Aufrunden, Mindestwert, gleiche Zähler.
- 22b `quest_aktivieren`: anon; fremd, unbekannt, null, Platz 3, Testmodus, fremdes Konto → `not_found`; K1 ohne bestätigtes Level (`level_unconfirmed`, Spielstand meldet lv 30); keine Zeilen nach Ablehnung; 2 Tages- + 1 Wochenquest; Stufe aus bestätigtem Level 10 (→ 2), nicht aus lv 49; Menge mit Faktor; Startstand aus bestätigten Zählern, nicht aus dem Spielstand; Instanzschlüssel; zweiter Aufruf legt nichts an und ändert nichts, auch wenn das bestätigte Level inzwischen steigt; READ COMMITTED.
- 22c `quest_complete`: vor dem Ziel und knapp davor abgelehnt; Spielstandwerte zählen nicht; am Ziel: Gutschrift für Stufe 2, `offen`, 14 Tage; doppelter Aufruf = identische Antwort, genau eine Gutschrift; vorhandene Gutschrift bleibt (on conflict); Woche mit zwei Zielen; nicht aktivierte Quest, Story-Quest, fremdes Konto, Platz 3 und Testmodus (je mit abschlussreifer Zeile) → `not_found`, keine Gutschrift.
- 22d Periode und Verfall: abgelaufene Quest → `verfallen` ohne Gutschrift; Verfall aller abgelaufenen Zeilen durch `quest_complete` und `quest_aktivieren`; abgeschlossene Zeilen alter Perioden bleiben abgeschlossen und liefern ihre Gutschrift; abgelehnter Aufruf rollt den Verfall zurück; fremder Aufruf ändert nichts; Frist je Bereich (QA): Tagesquest von gestern verfällt, Wochenquest der laufenden Woche nicht.
- 22e Struktur: SECURITY DEFINER, search_path, Rechte; reine Funktionen; Tabellenregel; Sperrfolge statisch (beide RPCs); Parameterliste.
- 22f Kaskade: Charakter und Konto löschen entfernen Questzeilen, Gutschriften und bestätigte Werte.

**Angepasste Sollwerte** (bewusste Änderung): Abschnitt 10 (Liste der Funktionen für authenticated) und 20h (reine Funktionen, Client-RPCs).

**quest-sperren.mjs:**
- QS-16: `quest_complete` ∥ `quest_complete` mit Haltepunkt (zweiter wartet, identische Antwort, 1 Gutschrift); QS-16b: 6 gleichzeitige Aufrufe ohne Tor.
- QS-17a/b: `quest_aktivieren` ∥ `save_character`, das das bestätigte Level 15 → 20 hebt (Stufe 2 → 3), beide Reihenfolgen. Festgeschrieben wird immer die Stufe des bestätigten Levels zum Zeitpunkt der Aktivierung (3 bzw. 2).
- QS-18a–f: `quest_complete` ∥ `delete_account`, `delete_character`, Mehrzeilen-DELETE, je beide Reihenfolgen.
- QS-19: Mischlast (2 × `quest_complete`, `quest_aktivieren`, `save_character`, `quest_state` auf Charakter 1; `quest_complete` auf Charakter 2; Löschen). 0 × 40P01, nur erwartete Meldungen (`not_found`, `version_conflict`, `email_not_verified` wie QS-13i), je Quest höchstens 1 Gutschrift, gleiche Antworten.
- QS-20: Katalogvergleich beide Modi (altes Schema + Q1 + Q2 = `schema.sql` ohne 3b; + Q3 = `schema.sql`; Rollback Q3 = Q2-Stand; erneut einspielbar; Rollback Q3 + Q2 + Q1 = altes Schema). `lock_timeout` von Migration und Rollback hinter einem **Leser** von `quest_defs` (5,0 s, PG16 und PG17). Vorprüfungen: ohne Q2, doppelt, Katalog mit 2 ungültigen Zeilen (Abbruch mit Anzahl und Liste), Rollback Q3 ohne Q3, Rollback Q2 verweigert bei Q3. Daten bleiben beim Rollback Q3 erhalten.

**Laufzeit** (lokal, ohne Netz, je Aufruf gemittelt über 299 Charaktere, PG17 / PG16):

| Aufruf | PG17 | PG16 |
|---|---|---|
| erste Aktivierung des Tages (legt Rotation an) | 9,1 ms | 7,4 ms |
| `quest_aktivieren`, 4 neue Zeilen | 0,90 ms | 0,75 ms |
| `quest_aktivieren`, wiederholt | 0,86 ms | 0,71 ms |
| `quest_complete`, erster Abschluss | 0,42 ms | 0,35 ms |
| `quest_complete`, wiederholt | 0,19 ms | 0,15 ms |

## 6. Mutationsproben
Je Schutz absichtlich entfernt (SQL-Suite Modus „neu“, wo angegeben quest-sperren), danach wiederhergestellt. Alle erkannt.

| Probe | erkannt durch |
|---|---|
| M1 ohne `on conflict` bei der Gutschrift | Abbruch (doppelter Schlüssel beim zweiten Aufruf) |
| M2 Stufe aus `characters.level` | Abbruch (`level_unconfirmed` durch den K1-Wächter) |
| M3 ohne Sperre auf `character_confirmed` (beide RPCs) | 2 (statisch) |
| M4 `start_stand` aus Clientdaten | 1 + Abbruch |
| M5 Abschluss ohne Periodenprüfung (Verfall in `quest_complete` entfernt) | 4 |
| M6 ohne Belohnungsregel | 3 |
| M7 `grant` an anon | 3 |
| M8 Testmodus nicht geprüft (`quest_aktivieren`) | 2 |
| M9 Platz-3-Sperre fehlt (`quest_complete`) | 2 (erst nach Testverschärfung, siehe unten) |
| M10 Fortschritt ohne `start_stand` | 4 + Abbruch |
| M11 Menge ohne Faktor | 4 |
| M12 Gutschrift immer Stufe 5 | 2 |
| M13 Charakter ohne `account_id = uid` | 3 |
| M14 `now()` statt `clock_timestamp()` | 1 (statisch) |
| M15 Tag-Grenze für `trank` fehlt | 1 |
| M16 Testmodus nicht geprüft (`quest_complete`) | 3 |
| M17 Charakterzeile ohne Sperre (beide RPCs) | 2 (statisch) |
| M3 + M17 zusammen | quest-sperren: QS-17a und QS-19 rot (Verhalten; dazu 4 × QS-20, weil Migration und `schema.sql` dann abweichen) |
| Migration ohne `revoke` | QS-20, 4 (beide Modi) |

- **M9 überlebte zunächst:** Der Platz-3-Test lief gegen einen Charakter ohne aktivierte Quest, also kam `not_found` ohnehin. Platz 3 und Testmodus haben jetzt eine abschlussreife Zeile; danach erkannt.
- **M3, M14 und M17 einzeln nur statisch:** Die Charaktersperre allein serialisiert schon gegen `save_character`; ebenso reicht die Sperre auf `character_confirmed` allein. Erst ohne beide wird es verhaltensseitig rot (QS-17a: Stufe 2 statt 3). `now()` statt `clock_timestamp()` fällt in einer Ein-Anweisungs-Transaktion nicht auf.
- Nicht als Mutation geprüft: Migration ohne Katalog-Vorprüfung (dann bricht die Tabellenregel mit allgemeiner Meldung ab), Rollback Q2 ohne neue Vorprüfung (QS-20 deckt die Weigerung positiv ab).

## 7. Sicherheitsbefunde und Risiken
**Kein kritischer oder hoher Befund.**

**behoben (QA-Befund rw-qa, 08.12.) – Grenzschlüssel als Bereich:** `quest_belohnung_ok` hat die internen Schlüssel `items_tag` und `items_arten` als Bereich angenommen. Zum Beispiel lieferte `quest_belohnung_ok('items_tag','{"xp":999999}')` true. Ursache: Die Prüfung `g ? p_bereich` schloss nur `items` aus. Jetzt sind nur die Bereiche `tag, woche, story, pruefung, event, neben` erlaubt, alle anderen werden abgelehnt (`schema.sql` und Migration gleich). Ausnutzbar war das nicht, weil die Tabellenregel `bereich` übergibt und `bereich` nur Questbereiche zulässt. Neuer Test in 22a; die Mutationsprobe mit der alten Bedingung ist rot (1).

**mittel – Gutschriften verfallen, solange der Client fehlt.** `quest_complete` legt Gutschriften als `offen` an. Der Abgleich `offen → im_spielstand` (3c) und der Client sind nicht gebaut. `save_character` (3a) schreibt `offen` nach 14 Tagen auf `verfallen`. **Q3 darf deshalb nicht vor 3c live gehen**, sonst verlieren Spieler Belohnungen. Fundstelle: `quest_nach_speichern` (Q2), `quest_complete` Schritt 6.

**mittel – Questfortschritt ohne Spielen (bekannte Grenze aus 3a).** Bestätigte Zähler sind gedeckelte Client-Meldungen. Ein manipulierter Client bekommt bis zu R/h ohne zu spielen (z. B. 150 kills/h), damit sind Tages- und Wochenziele in Minuten erfüllbar. Die Belohnung ist durch die Grenzen gedeckelt: höchstens 3 Tages- und 3 Wochenquests je Periode (bei Stufe 5 je Tag ≤ 2.940 xp und 6.000 kupfer, je Woche ≤ 11.760 xp und 24.000 kupfer). Vor Ranglisten oder Handel neu bewerten.

**mittel – Level-Schutz wirkt nur ~1,6 h (bekannte Grenze, Entscheidung Pascal 08.12.: bleibt, später mit der XP-Kurve).** Ein Charakter, der älter als ~1,6 h ist, erreicht beim ersten Speichern bestätigtes Level 50 und damit Stufe 5. Folge in 3b: Aktivierung mit Stufe 5, also Belohnungen der Stufe 5 (bei größeren Zielmengen durch den Faktor).

**niedrig – E1-Startwerte (bekannte Grenze, Entscheidung Pascal 08.12.: bleiben, vor Ranglisten/Handel nachschärfen).** Für Quests wirkungslos, weil nur die Differenz zum festgeschriebenen Startstand zählt.

**niedrig – kein Rate-Limit** auf `quest_aktivieren`/`quest_complete` (wie `quest_state`; bekannte Lücke `username_available`). Je Aufruf wenige Zeilensperren, lokal < 1 ms. Missbrauch erzeugt Last, keinen Vorteil.

**niedrig – unlösbare Quests durch Inhaltsfehler.** Ein Zielschlüssel außerhalb der Positivliste (`quest_raten`) bleibt bestätigt immer 0; die Quest ist dann nie abschließbar. Kein Sicherheitsproblem. Vorschlag: Katalogregel „Ziele von Tag/Woche nur aus der Positivliste“ (siehe §8).

**niedrig – Bestand Paket 2, neu entdeckt: service_role kann im Modus „neu“ keine Katalogzeile anlegen.** Die Prüffunktionen der CHECK-Regeln (`quest_bereich`, `quest_ziele_ok`, jetzt auch `quest_belohnung_ok`) sind für service_role nicht ausführbar: `permission denied for function quest_bereich`. Der Katalog lässt sich damit nur als Eigentümer (`postgres`, Migration/SQL-Editor) pflegen. Nicht geändert.

**Info – veraltetes Feld:** `quest_state` meldet weiter `aktivierung = {tag_woche: false, grund: gesperrt_bis_paket_3}`. Der Client wertet es noch nicht aus (siehe §8).

**Info – Meldungen:** Platz 3 ohne Berechtigung ergibt in den neuen RPCs `not_found` (Plan), in `quest_state` weiterhin `character_locked`. Beides verrät nichts über fremde Daten; `level_unconfirmed` und `quest_not_ready` erscheinen nur nach der Eigentumsprüfung.

Geprüft und in Ordnung: RLS unverändert (Clients lesen nur eigene Zeilen, keine Schreibrechte); beide RPCs SECURITY DEFINER mit `set search_path = public, pg_temp`, `revoke … from public, anon, authenticated` und nur `grant … to authenticated`; Identität nur aus `auth.uid()`, Eigentum in jeder Anweisung; keine Clientwerte für Stufe, Menge, Startstand, Fortschritt oder Belohnung; Fristen mit `clock_timestamp()` nach den Sperren; Idempotenz über den Primärschlüssel `(character_id, rid)`; Löschkaskade vollständig. Advisors: nicht geprüft (keine Verbindung erlaubt).

## 8. Für Pascal zu entscheiden / zu bestätigen
1. **Auslegungen in §2 bestätigen:** Belohnungsformat (Einzelwert oder 5er-Liste, Einzelwert gegen die kleinste Stufe), Aufrunden der Zielmenge, nur Tag/Woche in `quest_complete`, `not_found` für Platz 3, Verhalten am Periodenwechsel, `verfallen` als Ergebnis statt Fehler.
2. **Reihenfolge Live:** Q3 erst zusammen mit 3c (Abgleich der Gutschriften und Client), sonst verfallen Gutschriften (§7).
3. **`quest_state.aktivierung`:** auf den neuen Stand bringen (z. B. `tag_woche = bestätigtes Level vorhanden`, Grund `level_unconfirmed`) – ändert eine Q1-Funktion, deshalb nicht ohne Auftrag.
4. **Katalogregel Positivliste** für Ziele von Tages-/Wochenquests (§7, niedrig).
5. **Katalogpflege durch service_role** (Bestand Paket 2): so lassen (Katalog nur per Migration) oder `grant execute` der Prüffunktionen an service_role.
6. **Bekannte Grenzen** (entschieden 08.12.): Level-Schutz ~1,6 h und E1-Startwerte bleiben; Neubewertung mit der XP-Kurve bzw. vor Ranglisten/Handel.

## 9. Einspielen und Rollback
**Reihenfolge:** B4 → Q1 → Q2 → Q3, jeweils `psql -X -v ON_ERROR_STOP=1 -f <datei>`, ohne `-1`, über Port 5432.
- Q3 braucht ACCESS EXCLUSIVE auf `quest_defs` (schon ein Leser blockiert, höchstens 5 s, dann Abbruch ohne Rückstände). Andere Tabellen werden nicht gesperrt.
- **Rollback Q3:** entfernt Regel und Funktionen. Aktivierte Zeilen und Gutschriften bleiben; Q2 schreibt Gutschriften weiter nach Fristende fest. Offene Zeilen bleiben bis zu einem erneuten Einspielen stehen (dann Verfall beim nächsten Aufruf).
- **Rollback Q2** verweigert, solange Q3 eingespielt ist. **Rollback Q1** verweigert weiterhin, solange Q2 eingespielt ist.

**Installationsdatei** (`supabase/dev/build.sh`): SHA-256 `824eb782845f1aeea85e824cbac64b1fd93f8b6a6eda2187c082004621e4ac50` (2973 Zeilen, zweimal identisch). Gilt erst nach Merge und Freigabe.

## 10. Nicht live geprüft
- Echtes Supabase: `auth.uid()`, PostgREST (`/rpc/quest_aktivieren`, `/rpc/quest_complete` als POST), Standardrechte, Advisors.
- Laufzeit unter echter Last und Netzlatenz.
- Der Client (`index.html`) ist unverändert und ruft die neuen RPCs noch nicht auf. `npm test` lief gegen die Attrappe, die die RPCs nicht nachbildet.

## Nachtrag: Grenzen gesenkt (Pascal 10.12.2026)
**Entscheidung Pascal 10.12.2026:** Die Obergrenzen für Quest-Belohnungen werden gesenkt. Q3 war noch nirgends eingespielt (weder Dev noch live). Deshalb wurde Q3 direkt geändert und keine neue Migration angelegt. Geändert ist nur der Inhalt von `quest_belohnung_grenzen` (in `migration_q3_quest_abschluss.sql` und `schema.sql` gleich). `quest_belohnung_ok` bleibt unverändert, siehe unten.

**Alt (rw-gamedesign 08.12.2026), Stufe 1–5:**
| Bereich | xp | kupfer |
|---|---|---|
| Tag | 140 / 300 / 500 / 740 / 980 | 200 / 400 / 900 / 1400 / 2000 |
| Woche | 560 / 1200 / 2000 / 2960 / 3920 | 700 / 1700 / 3600 / 5500 / 8000 |
| Story, Prüfung, Event | 280 / 600 / 1000 / 1480 / 1960 | 350 / 850 / 1800 / 2800 / 4200 |
| Neben | 70 / 150 / 250 / 370 / 490 | 87 / 212 / 450 / 700 / 1050 |

Gegenstände alt: `trank` ≤ 5 (Tag ≤ 3), `rune0` ≤ 2, alle 15 Materialien je ≤ 10; höchstens 3 Arten.

**Neu (Pascal 10.12.2026), Stufe 1–5:**
| Bereich | xp | kupfer |
|---|---|---|
| Tag | 20 / 70 / 120 / 180 / 250 | 20 / 24 / 40 / 60 / 90 |
| Woche | 110 / 380 / 650 / 970 / 1350 | 110 / 130 / 220 / 320 / 490 |
| Story | 50 / 165 / 280 / 420 / 585 | 300 / 300 / 300 / 300 / 300 |
| Prüfung, Event | 50 / 165 / 280 / 420 / 585 | 50 / 60 / 95 / 140 / 210 |
| Neben (¼ von Story-xp bzw. Prüfung-kupfer, abgerundet) | 12 / 41 / 70 / 105 / 146 | 12 / 15 / 23 / 35 / 52 |

| Gegenstand | Grenze | im Bereich Tag (`items_tag`) |
|---|---|---|
| `trank` | 5 | 2 |
| `rune0` | 2 | 1 |
| `stock`, `stein`, `ranke`, `holz`, `kraut` | je 12 | je 6 |
| `eisenerz`, `fell`, `kaefer`, `hauer`, `gift`, `knochen`, `haut`, `geist`, `horn`, `feder` | je 5 | je 5 (kein eigener Tag-Wert) |

Höchstens 3 Arten je Belohnung (unverändert).

**Höchstwert pro Woche** (Stufe 5, je Periode 3 Tages- und 3 Wochenquests, 7 Tage): **9.300 xp und 3.360 kupfer** (21 × 250 + 3 × 1350 bzw. 21 × 90 + 3 × 490) statt bisher **32.340 xp und 66.000 kupfer** (21 × 980 + 3 × 3920 bzw. 21 × 2000 + 3 × 8000). Je Tag aus Tagesquests höchstens 750 xp und 270 kupfer (bisher 2.940 und 6.000). Die Angaben in §7 („mittel – Questfortschritt ohne Spielen“) gelten damit mit diesen kleineren Zahlen.

**`items_tag` mit mehreren Schlüsseln (geprüft, keine Codeänderung):** `quest_belohnung_ok` bestimmt die Grenze je Gegenstand mit `coalesce(case when p_bereich = 'tag' then items_tag[Schlüssel] end, items[Schlüssel])`. Das wirkt für jeden Schlüssel einzeln: Im Bereich `tag` gilt der `items_tag`-Wert, fehlt der Schlüssel dort (z. B. `eisenerz`), die `items`-Grenze; in allen anderen Bereichen gilt nie `items_tag`. Die Regel war nie auf `trank` beschränkt, nur die Tabelle enthielt bisher nur `trank`. Eine Änderung war nicht nötig.

**Tests (lokal, temporäres Postgres):**
| Suite | Ergebnis |
|---|---|
| `bash supabase/tests/run.sh` PG16 und PG17, beide Modi | **703/703** je Modus und Version |
| `quest-sperren.mjs` (PG17) | 3 Läufe, je **111/111** |
| `run-all-db.sh` PG16 | **alle 34 Suiten grün** („ALLES BESTANDEN“), u. a. `installation` 273/273 (Manifest), `quest-sperren` 111/111, `supabase-schema` 703 |
| `npm test` (Browser, Attrappe) | **258/258** |
| Katalog v1 (`quest_katalog_v1.sql`, Prüfskript + Ende-zu-Ende) PG16 und PG17 | `quest_belohnung_ok` false: **0 von 24**; Ende-zu-Ende 30/30 abgelehnt ohne Fortschritt, 30/30 Gutschrift = Katalog der Stufe; Negativproben xp 21 (Tag) und trank 3 (Tag) von der Tabellenregel abgelehnt |

Angepasst in `supabase/tests/10_tests.sql`, Abschnitt 22a: genaue Gleichheit mit der Tabelle oben (unabhängige Sollkonstante `t22.grenzen_soll()`), Ableitungen (neben = ¼, story-kupfer 300, Prüfung = Event), **300 erzeugte Randfälle** (6 Bereiche × xp/kupfer je Stufe, Liste an der Grenze, Einzelwert = kleinste Stufe und +1; 17 Gegenstände × 6 Bereiche, Grenze und +1; im Bereich Tag mit `items_tag`), gemischte `items_tag`-Fälle, alte Grenzen jetzt abgelehnt. Testvorlagen in 22a–22d auf gültige Werte gesenkt (Gutschrift Stufe 2: xp 70, kupfer 20; Woche kupfer 130). `quest-sperren.mjs` brauchte keine Änderung (Werte liegen unter den neuen Grenzen). `tests/fake_supabase.js` enthält keine Grenzen und blieb unverändert.

**Mutationsproben** (SQL-Suite Modus „neu“, PG17; danach wiederhergestellt, Dateien byte-gleich):
| Probe | rot |
|---|---|
| G1 eine Grenze + 1 (Tag xp Stufe 1: 21) | 3 |
| G2 `items_tag` ohne `ranke` | 3 |
| G3 story-kupfer abgeleitet (50/60/95/140/210) statt 300 | 4 |
| G4 Code: `items_tag` in allen Bereichen | 4 |
| G5 Code: `items_tag` ignoriert | 3 |
| G6 Woche kupfer Stufe 5 + 1 (491) | 3 |
| G1 nur in der Migration (schema.sql unverändert) | quest-sperren: 6 (QS-20 und QS-22, beide Modi) |

**Dev-Installation:** `install_dev.sql` neu gebaut, SHA-256 `ac561b4d0e171e405ca77b7ff9801eb1cc65471161c19fbce85543f5884eadd8` (3011 Zeilen, zweimal identisch). Manifest in `supabase/dev/rollback_dev.sql` mit `rollback-manifest.mjs` neu erzeugt; geändert ist nur der Fingerabdruck von `quest_belohnung_grenzen()`. Nicht eingespielt, nicht committet.

**Nicht geprüft / offen:** nichts gegen echtes Supabase. Die Attrappe in `tests/fake_supabase.js` hat einen Testkatalog mit Belohnungen über den neuen Grenzen (z. B. `tg:jagd` xp bis 900). Die Attrappe prüft keine Grenzen, deshalb bleiben die Clienttests grün. Der Katalog bildet aber keinen Stand ab, den der Server annehmen würde. Die Clientgrenze `QR_LIM` in `index.html` (xp 5000, kupfer 10000, je Gegenstand 20) ist weiter als die Servergrenzen. Das ist unschädlich, weil der Server entscheidet.
*Überholt (rw-qa, 10.12.2026):* Attrappe und `QR_LIM` wurden in derselben Runde nachgezogen (`docs/QUEST_PAKET3C_BERICHT.md` §11: Attrappenkatalog innerhalb der Grenzen, `QR_LIM` xp 1.350 / kupfer 490 / je Gegenstand 12). Die Angaben oben „`tests/fake_supabase.js` … blieb unverändert“ und `npm test` 258/258 beziehen sich auf den Stand vor diesem Nachzug.
