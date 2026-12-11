# Quest-System Paket 3c: Client-Anbindung

Stand 08.12.2026 · Zweig `quest/paket3c-client` (Basis Paket 3b, `170f77a`) · **nicht committet, nicht live, nur gegen die Attrappe geprüft**.
Grundlage: `docs/QUEST_PAKET3B_BERICHT.md`, `docs/QUEST_PAKET3A_BERICHT.md`, `docs/QUEST_PAKET2_BERICHT.md`, Plan `rw-architekt`, Funktionen in `supabase/schema.sql`.
`supabase/` und `server/` sind unverändert (keine SQL-, keine Schemaänderung).

## 1. Was und warum
Paket 3b liefert `quest_aktivieren` und `quest_complete`, der Client rief sie noch nicht auf. Ohne Client verfallen Gutschriften nach 14 Tagen (3b §7).
Paket 3c bindet Tages- und Wochenquests im Spiel an – nur für Cloud-Charaktere ohne Testmodus.

| Schritt | Ablauf im Client (`index.html`, Block „Tages- und Wochenquests vom Server“) |
|---|---|
| Laden | Nach dem Start eines Cloud-Charakters (`qsTick`, 1,5 s nach Sync-Start) `quest_state`. Fehlen Questzeilen der laufenden Rotation und gibt es ein bestätigtes Level, einmal je Periode `quest_aktivieren`, danach erneut `quest_state`. Katalogtexte einmal aus `quest_defs` (nur Anzeige). |
| Auffrischen | Beim Öffnen des Questmenüs (gedrosselt 10 s), nach erfolgreichem Speichern, solange Quests offen sind oder auf das bestätigte Level gewartet wird (frühestens 20 s nach dem letzten Abruf), sonst alle 5 min; nach Fehlern nach 1 min. |
| Anzeige | Fortschritt = bestätigter Zähler − festgeschriebener Startstand, gedeckelt auf die Menge (`qsProg`). **Keine Clientwerte.** „Abschließen“ erscheint nur, wenn das Ziel laut Server erreicht ist. Abzeichen am Questknopf zählt diese Quests mit. |
| Abschluss | `quest_complete(Charakter, quest_key, inst_key)`. Antwort `abgeschlossen` → Gutschrift verbuchen; `verfallen` → „⌛ Diese Quest ist abgelaufen.“ |
| Gutschrift | `qsBook` ist der einzige Weg in den Spielstand: nur für den aktiven Charakter, nur Status `offen`, nur wenn die `rid` noch nicht in `S.qrid` steht, nur in der Form `{xp, kupfer, items}`. Gegenstände müssen **eigene** Schlüssel von `ITEMS` sein (`hasOwnProperty`, keine Namen aus `Object.prototype` wie `constructor`/`__proto__`), Mengen innerhalb der Client-Obergrenzen (seit 10.12.2026: xp ≤ 1.350, kupfer ≤ 490, je Gegenstand ≤ 12 = höchste Werte der Serverregel, siehe §11). Anwendung über `giveReward` (dieselbe Funktion wie Paket 1: `addXP` → `add` → `earn`), dann `save()` und Sync. |
| Aufräumen | Zuerst fallen rids mit Status `endgueltig` oder `verfallen` aus `S.qrid`, danach werden neue angehängt und auf die neuesten 1000 gekürzt. Unbekannte rids bleiben. Beim Hochladen eines lokalen Charakters als **neuer** Cloud-Charakter (`acUpload`) wird `qrid` nicht mitgeschickt (die rid enthält keinen Charakter). |

**Warum keine doppelte Anwendung möglich ist:** Belohnung und `rid` stehen im selben Spielstand-Dokument. Wird der Stand gespeichert, geladen, im Konflikt ersetzt oder auf eine Sicherung zurückgesetzt, wandern beide gemeinsam. Ein Stand enthält eine Gutschrift also höchstens einmal. Endgültige/verfallene Gutschriften werden nie wieder `offen` (Tabellenregel `quest_rewards_guard`), deshalb ist das Entfernen aus der Liste sicher.

## 2. Entscheidungen und Auslegungen (Claude, zur Bestätigung)
| | Auslegung | Folge |
|---|---|---|
| F5 Feldname | `S.qrid` (Array, neueste 1000, Format `^[a-z0-9_:.|-]{1,160}$`). Fehlt das Feld, bleibt es weg (wie `stats.kb`) | Alte Spielstände ändern weder Inhalt noch Sync-Fingerabdruck, kein Zwangs-Upload nach dem Update |
| Nur `offen` buchen | `im_spielstand` ohne eigene rid wird **nicht** gebucht | Mit dem Abgleich aus §5 wartet ein älterer Stand, bis sein Speichern die Gutschrift wieder auf `offen` setzt (Test „Zurücksetzen“) |
| Sync-Zustand | Bei `conflict`, `locked`, `rej`, `auth` wird nichts gebucht und nichts abgeschlossen; Hinweis „Belohnung wird übernommen, sobald die Cloud synchron ist.“ | Kein Schreiben in einen Stand, dessen Schicksal offen ist |
| Fehler | Offline/5xx/429: still, Hinweis im Questmenü, neuer Versuch nach 1 min. Server ohne Quest-Funktionen (`PGRST202`, heutiges Live): Bereich ausgeblendet, nächster Versuch nach 30 min. `not_found`/`character_locked`: Bereich aus. Toasts nur nach eigener Aktion (Abschließen) | Keine Meldungsflut |
| Texte | `quest_defs.texte.titel`, `.text`, Zieltext `ziele[].text`. Fallback: „Tagesquest“/„Wochenquest“ und Zieltext aus dem Zählerschlüssel (bestehende Spielwörter wie „Monster besiegen“, „Meter laufen“, Item-/Fundort-Namen) | Format von `texte` ist im Schema nicht festgelegt – mit den Inhalten (`rw-welt-ki`) bestätigen |
| Belohnungsanzeige | Vor dem Abschluss aus dem Katalog für die festgeschriebene Stufe (wie `quest_belohnung_stufe`); gebucht wird nur die Antwort von `quest_complete`/`quest_state` | Anzeige und Gutschrift können nicht auseinanderlaufen, weil Versionen unveränderlich sind |
| `quest_state.aktivierung` | wird ignoriert (meldet weiter `gesperrt_bis_paket_3`, 3b §8.3) | Client entscheidet nur „bestätigtes Level vorhanden“ und überlässt den Rest dem Server |

Keine Spielzahlen erfunden: Belohnungen, Mengen und Stufen kommen nur vom Server. Katalog und Rotation in `tests/fake_supabase.js` sind ausdrücklich **Testwerte der Attrappe** (innerhalb der 3b-Grenzen), keine Spielinhalte.

## 3. Dateien
| Datei | Änderung |
|---|---|
| `index.html` | Neuer Block nach `claimQuest` (~120 Zeilen): `qsSync`, `qsComplete`, `qsBook`, `qsReward`, `qsTick`, `qsHTML` u. a.; Konstanten `QR_RE/QR_MAX/QS/QS_T` neben `QID_RE`; `sanitize` für `qrid`; `syKey` um `qrid` (schnelles Speichern nach einer Gutschrift); Abzeichen und Tab-Zähler; Sekundentakt ruft `qsTick`; Aktion `qsdone`; CSS `.qsn`; Testschnittstelle (`QS, qsSync, qsComplete, qsBook, qsTick, qsOn, qsHTML`) |
| `tests/fake_supabase.js` | `quest_state`, `quest_aktivieren`, `quest_complete`, `GET quest_defs` nach `schema.sql` (Eigentum, Platz 3, Testmodus → `not_found`, `level_unconfirmed`, `quest_not_ready`, Verfall, Stufe aus bestätigtem Level, Menge mit Faktor und Aufrunden, Startstand aus bestätigten Zählern, idempotente Gutschrift, Frist 14 Tage, verzögerter Status); vereinfachtes `quest_nach_speichern` (ohne Ratenbegrenzung); Schalter `abgleich` simuliert den Vorschlag aus §5; `qMissing`, `qFail`; Kontolöschung entfernt Questdaten |
| `tests/cases/quests.js` | 10 neue Fälle (siehe §4), 4 Fälle von `rw-qa` (Präfix „QA Server-Quests“), 4 Fälle zu den Korrekturen (§10) |
| `tests/cases/datenfluss.js` | Positivliste der Supabase-Endpunkte um `quest_state`, `quest_aktivieren`, `quest_complete` und `GET quest_defs` ergänzt (bewusste Erweiterung, der Test bleibt eine Positivliste) |

## 4. Tests
| Suite | Ergebnis |
|---|---|
| `npm test` (Browser, Attrappe) | **257/257** (vorher 239; +10 Umsetzung, +4 `rw-qa`, +4 Korrekturen). Endstand drei vollständige Läufe: 257/257, 256/257, 257/257. Der eine rote Fall war `cloudlock` „Verschieben: Platz inzwischen belegt oder offline“ (Zeitüberschreitung „offline“): Bestandsflackern ohne Quest-Bezug (lokaler Charakter aktiv, keine Quest-Aufrufe; der Test tippt das zweite `acmove`, während `acLoad` nach der ersten Meldung `acCloud='loading'` setzt und `acMove` deshalb still abbricht). `cloudlock` danach 4× einzeln grün. Nicht geändert, an `rw-qa` gemeldet |
| Mobile-Prüfung `mobile-check.js` (Testmodus, 320–412 px) | 24 Ansichten, 0 Befunde |
| Eigene Mobile-Prüfung Questmenü mit Server-Quests (320/360/390/412 px) | kein Überlauf, keine JS-Fehler, „Abschließen“ 44 px hoch (266–358 px breit) |

Neue Fälle in `tests/cases/quests.js`:
1. Aktivierung nach dem Laden (`quest_state` → `quest_aktivieren` → `quest_state` → `quest_defs`); RPC-Körper nur `p_character`; Stufe 2 aus bestätigtem Level 12; lokal 999 Siege, Anzeige „0/5“, kein Abschließen, kein Abzeichen.
2. Abschluss: Belohnung exakt (Stufe 2: 200 XP, 300 Kupfer; zweite Quest 120 Kupfer + 2 Heiltränke), `quest_complete` nur mit Charakter/Quest/Instanz; erneuter Abschluss und Neuladen buchen nichts doppelt; Abzeichen.
3. Zweites Gerät, ohne und mit Abgleich: Server-Stand genau einmal; B bucht in seinen älteren Stand höchstens einmal und läuft in den Versionskonflikt (kein Überschreiben); im Konflikt keine weitere Buchung, Hinweis statt Buchung. Mit Abgleich bucht B gar nicht.
4. Zurücksetzen auf einen alten Spielstand (ohne/mit Abgleich): genau einmal angewandt, nach Neuladen unverändert; mit Abgleich erst nach dem Speichern des alten Stands.
5. Fristen: verfallene `offen` nie gebucht; `offen` und schon in der Liste nicht erneut; unbekannte Belohnungsform nicht gebucht; endgültige rid entfernt, unbekannte rid bleibt.
6. Spielstand: `qrid` nur gültige, entdoppelt, neueste 1000; fehlt sie, bleibt sie weg; Fingerabdruck alter Stände unverändert.
7. Fehlerantworten: `quest_not_ready` (Hinweis), `not_found` (still), `verfallen` (Hinweis, nichts gebucht, neue Tagesquests aktiviert), ohne bestätigtes Level kein Aktivierungsversuch → nach dem ersten Speichern aktiviert, `level_unconfirmed` vom Server (still, Hinweis).
8. Offline und 5xx: Speichern läuft weiter, Hinweis, kein Toast, danach normal; Server ohne Quest-Funktionen: genau ein Versuch, Bereich ausgeblendet, Story-Quests unverändert.
9. Testmodus (Cloud) und lokaler Charakter (angemeldet): keine Quest-Aufrufe, kein `qrid`, Questmenü wie bisher.
10. Kontolöschung: danach keine Quest-Aufrufe, lokaler Zwischenspeicher mit `qrid` unverändert.

**Gefunden beim Testen:** Ohne bestätigtes Level wurde nach dem ersten Speichern erst nach 5 min erneut abgefragt. Jetzt nach 20 s (`QS.wait`).

## 5. Mutationsproben
Je Schutz in `index.html` entfernt, `ONLY=quests npm test`, danach wiederhergestellt (Datei byte-gleich geprüft). Alle erkannt.

| Probe | rot |
|---|---|
| M1 rid-Prüfung entfernt | 4 (Abschluss, zweites Gerät, Zurücksetzen, Fristen) |
| M2 Testmodus nicht ausgeschlossen | 1 |
| M3 Fortschritt aus Clientwert statt bestätigtem Zähler | 2 |
| M4 Status `offen` nicht geprüft | 3 |
| M5 Sync-Konflikt nicht geprüft | 1 (überlebte zuerst: B hatte schon vor dem Konflikt gebucht; Test um eine zweite Gutschrift während des Konflikts verschärft) |
| M6 endgültige/verfallene rids nicht entfernt | 1 |
| M7 kein Nachladen nach dem ersten Speichern | 1 |
| M8 Belohnungsform nicht geprüft | 1 |

## 6. Serverseitig fehlt: Abgleich `offen ⇄ im_spielstand` (Vorschlag Paket 3d)
**Befund:** `save_character` → `quest_nach_speichern` liest **keine** rid-Liste aus `p_data`. Es schreibt nur nach Fristende `im_spielstand → endgueltig` und `offen → verfallen` (`schema.sql`, Ende von `quest_nach_speichern`; Kommentar „folgt mit Paket 3b/3c“). Kein Server-Pfad setzt heute `im_spielstand`. Der Client schickt `qrid` bereits im Spielstand mit.

**Vorschlag 3d (nicht gebaut, eigene Migration + Rollback + Tests nach `ruinwalk-db-aenderung`):** In `quest_nach_speichern`, vor dem Fristblock, für den eigenen Charakter:
- `p_data->'qrid'` nur als Array von Strings lesen (sonst leer), höchstens 1000 Einträge;
- Gutschriften mit Status `offen`/`im_spielstand` und `gueltig_bis >= clock_timestamp()`: `im_spielstand`, wenn die rid in der Liste steht, sonst `offen`;
- nur Zeilen ändern, deren Status sich ändert; Sperrfolge bleibt (Charakter ist gesperrt, `quest_rewards` zuletzt); `quest_rewards_guard` erlaubt genau diese Übergänge schon.
- Offene Frage für 3d: auch im Testmodus abgleichen? (Empfehlung: ja, der Status folgt nur dem gespeicherten Dokument.)

**Folgen ohne 3d** (vom Client her geprüft):
| Fall | ohne 3d | mit 3d |
|---|---|---|
| Doppelte Anwendung | nie (rid-Liste im Dokument) | nie |
| Angewandte Gutschrift nach 14 Tagen | Server: `verfallen` statt `endgueltig` (Buchhaltung falsch, Spieler hat die Belohnung) | `endgueltig` |
| Abgeschlossen, aber nicht gebucht (Konflikt, Absturz vor `save()`) und 14 Tage nicht synchron | Belohnung verloren | ebenso verloren (Frist) |
| Zweites Gerät mit älterem Stand | bucht in seinen Stand, dann Versionskonflikt; jede Konfliktlösung enthält die Belohnung einmal | bucht nicht (Server meldet `im_spielstand`) |
| Rücksetzen auf alte Sicherung (< 14 Tage) | sofort erneut gebucht (korrekt, der alte Stand hatte sie nicht) | nach dem ersten Speichern des alten Stands |
| Auswertungen „wer hat was bekommen“ | nicht möglich | möglich |

**Empfehlung:** 3d vor oder zusammen mit Q3 live einspielen. Ohne 3d ist Q3 + 3c spielbar und ohne Verdopplung, aber die Serverbuchhaltung ist falsch.

## 7. Grenzen und Risiken
- **niedrig – Kopien bei Konflikten:** „Cloud-Stand laden“ legt den Gerätestand als *lokalen* Charakter ab; der kann (wie jeder Fortschritt) als neuer Cloud-Charakter hochgeladen werden. Bestehendes Verhalten, nicht questspezifisch; ein neuer Charakter hat eigene Questzeilen.
- **niedrig – Fortschritt nur nach dem Speichern:** Der Server zählt erst bestätigte Werte. Hinweis im Menü: „Fortschritt zählt, sobald er in der Cloud gespeichert ist.“ Normales Speichern alle ≤ 60 s.
- **niedrig – Katalogabruf** lädt alle Tages-/Wochenvorlagen (klein). Bei großem Katalog auf `quest_key=in.(…)` umstellen oder Texte in `quest_state` liefern.
- **Info – Obergrenze 1000 rids:** behält die neuesten. Bei höchstens 3 Tages- + 3 Wochenquests (3b) entstehen in 14 Tagen < 50 Gutschriften; die Grenze wird praktisch nie erreicht.
- **Info – bestehende Tippflächen:** Tabs `qtab` 38 px und „Belohnung abholen“ der Story-Quests 40 px (vorhanden, nicht geändert). Neuer Knopf „Abschließen“ 44 px.

## 8. Für Pascal zu entscheiden
1. **Paket 3d** (§6) beauftragen – Empfehlung: ja, vor bzw. mit Q3 live.
2. Auslegungen in §2 bestätigen (Feldname `qrid`, nur `offen` buchen, nichts buchen im Konflikt, Format `texte.titel/text`, `ziele[].text`).
3. 3b §8.3 (`quest_state.aktivierung` aktualisieren) bleibt offen; der Client braucht es nicht.

## 9. Nicht live geprüft
- Echtes Supabase/PostgREST: Fehlerformat (`PT404`, `PT409`, `PGRST202`), `in.(tag,woche)`-Filter, `auth.uid()`, Laufzeiten. Alles nur gegen `tests/fake_supabase.js`.
- **Abweichungen der Attrappe** von `schema.sql` (`quest_nach_speichern`): (a) Das bestätigte Level wird beim Speichern sofort übernommen; im Schema beginnt es bei 1 und steigt gedrosselt (`quest_level_sekunden`). (b) Später auftauchende Zähler und alle `col.*`/`nodes.*`/`crafted.*`-Schlüssel werden ohne Positivliste und ohne Ratenbegrenzung übernommen; im Schema gelten Positivliste (`quest_raten`), Token-Bucket und Startstand nur beim Anlegen (E1). Die Client-Tests prüfen deshalb die Anbindung, nicht die Bestätigungsregeln (die prüft die SQL-Suite).
- Echte Geräte (iOS Safari, Android Chrome), echtes GPS. Screenshots aus Chromium mit Touch-Emulation.
- Kein Inhalt im Katalog: Texte, Mengen und Belohnungen der echten Quests fehlen noch.

## 10. Nachtrag: Korrekturen nach rw-qa und rw-mobile-ux (08.12.2026)
**rw-qa**
| | Befund | Behebung | Test |
|---|---|---|---|
| B1 mittel | `qsReward` ließ Namen aus `Object.prototype` (`constructor`, `toString`, `hasOwnProperty`, `__proto__`) als Gegenstand durch | `Object.prototype.hasOwnProperty.call(ITEMS, i)` | QA-Test (war rot, jetzt grün) |
| B2 niedrig | `acUpload` nahm `S.qrid` in den neuen Cloud-Charakter mit; dessen Gutschriften mit gleicher rid wären nie gebucht worden | `delete data.qrid` vor `create_character`; der lokale Stand bleibt unverändert | „Hochladen als neuer Cloud-Charakter“ |
| B3 niedrig | `qsBook` kürzte vor dem Entfernen endgültiger rids | erst entfernen, dann anhängen und auf die neuesten 1000 kürzen | „rid-Liste: erst endgültige entfernen …“ (X10) |
| Lücke X12/X13 | Prüfung des aktiven Charakters und Zahlengrenze ungetestet; Grenze war < 10⁹ | Grenzen xp 5.000, kupfer 10.000, je Gegenstand 20 (`QR_LIM`) | „Gutschrift: Obergrenzen … nur für den aktiven Charakter“ |
| B5 Info | – | `qsSync` verwirft die Antwort, wenn sich `ACTIVE.id` während des Abrufs geändert hat | (nur per Neuladen möglich, nicht eigens getestet) |
| **B4 offen** | `quest_state` liefert alle Questzeilen und Gutschriften des Charakters ohne Begrenzung (wächst mit der Zeit) | nicht im Client lösbar; **Server, Paket 3d** (z. B. nur laufende Perioden und nicht endgültige Gutschriften bzw. Zeitfenster) | – |

**rw-mobile-ux**
- M1: Ist „Abschließen“ gesperrt, weil der Stand nicht synchron ist, steht darunter „Erst möglich, wenn dein Spielstand gespeichert ist.“; das Abzeichen zählt dann nicht.
- M2: Erledigte Karten zeigen „Belohnung erhalten: …“ (aus der Gutschrift) wie die Story-Quests.
- N1: Während des Abschlusses lautet der Knopf „⏳ Wird abgeschlossen …“.
- N2: Restzeit ab 48 Std. in Tagen („noch 5 Tg. 20 Std.“).
- N3: Erledigte Quests stehen im Abschnitt hinten. N4/N5 nicht umgesetzt (Auftrag).

**Mutationsproben (Nachtrag)**, je `ONLY=quests`, danach byte-gleich wiederhergestellt:
| Probe | rot |
|---|---|
| X10a Kürzen vor dem Entfernen (alte Reihenfolge) | 1 |
| X10b Kürzung auf der falschen Seite (`slice(0,1000)`) | 1 |
| X12 Prüfung des aktiven Charakters in `qsBook` entfernt | 1 |
| X13 Zahlengrenze in `qsReward` entfernt | 1 |
| B1 alte `ITEMS[i]`-Prüfung | 1 (QA-Test) |
| B2 `qrid` beim Hochladen mitgenommen | 1 |

## 11. Nachtrag: gesenkte Belohnungsgrenzen (Freigabe Pascal 10.12.2026)
Zweig `quest/katalog-entwurf` (Worktree `ruinwalk-qk`), uncommittet. Grundlage: `quest_belohnung_grenzen` in `supabase/schema.sql` (Q3, neue Werte).

**Client (`index.html`, `QR_LIM`)**
| | vorher | jetzt | höchster Serverwert |
|---|---|---|---|
| xp | 5.000 | **1.350** | woche, Stufe 5 |
| kupfer | 10.000 | **490** | woche, Stufe 5 (story 300) |
| je Gegenstand | 20 | **12** | stock, stein, ranke, holz, kraut |

Ohne Sicherheitsabstand: Die Client-Grenze ist genau das Maximum über alle Bereiche, Stufen und Gegenstände. Damit wird keine gültige Servergutschrift abgelehnt (geprüft gegen die ganze Grenztabelle, Test unten), und nichts über dem Servermaximum wird angenommen. Ein Abstand nach oben hätte keinen Nutzen, weil der Server mehr ohnehin nicht gutschreiben kann. Der Client prüft bewusst nur das Maximum über alle Bereiche, nicht je Bereich und Stufe (die Gutschrift enthält den Bereich nur indirekt über die rid; die genaue Regel bleibt Sache des Servers). Ändern sich die Servergrenzen, muss `QR_LIM` mitgezogen werden, sonst werden höhere gültige Gutschriften abgelehnt (die Gutschrift bliebe offen, nichts geht doppelt).

**Attrappe (`tests/fake_supabase.js`)**: Testkatalog genau an die neuen Grenzen gelegt (Stufe 2 bei Level 12):
| Testquest | vorher | jetzt | Gutschrift Stufe 2 |
|---|---|---|---|
| `tg:jagd` | xp 100–900, kupfer 150–1.800 | xp [20,70,120,180,250], kupfer [20,24,40,60,90] (= Grenzen Tag) | 70 XP, 24 Kupfer |
| `tg:holz` | kupfer 120, 2 Heiltränke | kupfer 20 (Einzelwert = kleinste Stufe), 2 Heiltränke (`items_tag` trank 2) | 20 Kupfer, 2 Heiltränke |
| `wo:wanderung` | xp 500–3.500, kupfer 600–7.000, 1 rune0 | xp [110,380,650,970,1350], kupfer [110,130,220,320,490] (= Grenzen Woche), 1 rune0 | 380 XP, 130 Kupfer, 1 Schmiederune |

`tests/cases/quests.js`: Erwartungen nachgezogen (200 XP/300 Kupfer → 70 XP/24 Kupfer, 420 → 44 Kupfer, Grenztest auf 1.350/490/12). Neuer Fall „Servergrenzen 10.12.“: je Bereich (tag, woche, story, pruefung, event, neben) xp und kupfer der Stufe 5 sowie jeder Gegenstand mit seiner Höchstmenge werden angewandt; xp 1.351, kupfer 491, stock 13 und die Kombination 1.350/491 werden abgelehnt.

**Tests**: `ONLY=quests` 26/26. `npm test` 2× vollständig: **259/259** und **259/259**. `mobile-check.js`: 24 Ansichten, 0 Befunde.
**Beobachtung (nicht untersucht, kein Quest-Bezug belegt):** Während der Läufe hat der Netzwerk-Proxy der Sitzung 4 Verbindungsversuche zur Live-Adresse `malbiahllucctiafzydv.supabase.co` abgewiesen (HTTP 403, es kam keine Verbindung zustande). Harness und Mobile-Prüfung leiten `.supabase.co` auf Attrappe bzw. Abbruch. Vermutung: `keepalive`-Anfragen beim Schließen von Testseiten (`syncFlush`/`pagehide`), die Playwright-Routen nach dem Schließen nicht mehr abfangen. Für `rw-qa` zur Prüfung, damit Tests nie echte Server erreichen können.
**Mutationsprobe**: `QR_LIM` zurück auf {5000, 10000, 20} → 2 Fälle rot (Grenztest und neuer Fall „Servergrenzen 10.12.“), danach byte-gleich wiederhergestellt.

