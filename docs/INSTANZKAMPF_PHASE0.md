# Instanzkampf – Phase 0: Messungen und Entscheidungen

Stand: 19.12.2026. Gehört zu `INSTANZKAMPF_ARCHITEKTURBERICHT_V2.md` §M (Voraussetzungen Phase 0) und §P (Entscheidungen).

## Entscheidungen (Pascal, 19.12.2026)

| # | Entscheidung | Ergebnis |
|---|---|---|
| D3 | Engine-Ort (A/B) | **Edge Function** (Variante A): `pg_cron` → `pg_net` → Edge Function `resolve-round`, Datenbankzugriff über schmale `public`-Wrapper (A1, `INSTANZKAMPF_WORKER_ARCHITEKTUR.md`) |
| D2 | Störungsfenster T1 und `engine_stuck`-Fristenstopp (V2 §F, A.6) | **angenommen** |

Damit sind die Entscheidungen erfüllt, die laut V2 §O.3 vor Freigabephase 1 nötig sind. D1, D4 und D5 bleiben offen.

## Messung 1 – Cron-Überlappung (§M Punkt 3)

**Aufbau:** Job im Takt „5 Sekunden“, der absichtlich 12 s läuft (`pg_sleep(12)`), 27 Läufe am 16.12.2026.

**Ergebnis:**
- **Keine Überlappung.** `pg_cron` startet einen Job erst, wenn sein vorheriger Lauf beendet ist.
- Der nächste Lauf beginnt 0,01–0,03 s nach dem Ende des vorherigen.
- Der effektive Takt wird damit zur Laufdauer, hier 12 s statt 5 s.
- Ein Lauf, der beim Entfernen des Jobs noch lief, wurde nach 6 s mit „failed“ beendet.

**Folgerung:**
- Der Dispatcher-Job (`dispatch_due`) muss kurz bleiben. Er darf nur Aufträge verschicken und nie auf Antworten warten.
- Ein hängender Dispatcher verzögert alle folgenden Ticks, erzeugt aber keine Doppelläufe.

## Messung 2 – `pg_net` unter Last (§M Punkt 6)

| Welle | Aufrufe | angekommen | HTTP 200 | Zeitüberschreitung/Fehler | Zustellung Median | p95 | Max |
|---|---|---|---|---|---|---|---|
| 1 (50 auf einmal) | 50 | 50 | 50 | 0 | 0,97 s | 1,25 s | 1,37 s |
| 2 (150 auf einmal) | 150 | 150 | 150 | 0 | 0,39 s | 0,78 s | 1,00 s |

- **Kein Verlust.**
- **Die Reihenfolge ist nicht garantiert.** In Welle 1 lag keiner der 50 Aufrufe auf seinem Platz in der Sendereihenfolge.
- Zustellung bedeutet: Zeit vom Senden in der Datenbank bis zur Uhrzeit, die die Funktion zurückmeldet.
- **Folgerung:** Die Architektur verlangt keine Reihenfolge, weil Claim, Token und Lease jede Runde selbst absichern. Das bestätigt die Entscheidung, HTTP-Antworten nie als Beleg zu werten.

## Messung 3 – Vault und Geheimnis im Kopf (§M Punkt 5)

- Vault-Geheimnis angelegt und mit `vault.update_secret` **rotiert**: neuer Wert, alter Wert ungültig, Fingerabdruck geändert.
- `anon` und `authenticated` können `vault.decrypted_secrets` **nicht** lesen (geprüft).
- `pg_net` sendet das Geheimnis aus dem Vault im Kopf `x-rw-secret`. Die Funktion hat es in **200 von 200** Fällen empfangen, im Dauerlauf (Messung 4) in jedem Fall.
- **Nicht gemessen:** ein eigenes **Funktionsgeheimnis** (Umgebungsvariable der Edge Function). Das Werkzeug verlangt dafür eine Eingabe von dir im Supabase-Dashboard. Das gehört zum echten Einbau der Funktion `resolve-round`.

## Messung 4 – Dauerlauf der ganzen Kette Cron → `pg_net` → Edge Function

**Ungeplant lang:**
- Der Job sollte 1 Minute laufen.
- Das Stoppen hing wegen Neustarts der Sitzung an offenen Freigaben, deshalb lief er **2 Tage 22 Stunden** (16.12. 14:40 bis 19.12. 13:19 UTC).
- Er ist jetzt gestoppt und entfernt.
- Kosten: keine (Free-Tarif). Verbrauch: etwa **50.800 von 500.000** freien Funktionsaufrufen in diesem Monat.

| Wert | Ergebnis |
|---|---|
| Cron-Läufe | **50.567, alle erfolgreich**, Takt Median 5,02 s, größte Lücke 8,4 s, nie über 15 s |
| Zustellung (letzte 6 Std., ältere Antworten löscht `pg_net` automatisch) | **4.288 von 4.288 angekommen, alle HTTP 200**, 0 Zeitüberschreitungen, 0 Fehler, 0 Verluste |
| Zustelldauer | Median **0,10 s**, p99 **1,21 s**, Max **4,88 s** |

**Folgerung:**
- Bei 60 s Planungsfrist und 30 s Lease bleibt selbst im schlechtesten gemessenen Fall großer Abstand.
- Das Dev-Projekt lief durch den Dauerverkehr durchgehend aktiv, es gab keine Pause.

## Gesamtergebnis Phase 0

| # | Punkt | Stand |
|---|---|---|
| 1 | Tarif und Limits | erledigt (Free; Pause nach 7 Tagen Inaktivität, keine Backups, 500.000 Funktionsaufrufe/Monat, 2 s CPU je Aufruf) |
| 2 | Testumgebung | erledigt (Dev) |
| 3 | `pg_cron` | **erledigt**: 5-s-Takt stabil, keine Überlappung |
| 4 | Edge Function | erledigt: Antwort 0,3–0,7 s, Engine 0,5 ms je Runde |
| 5 | Vault/Geheimnis | **weitgehend erledigt**; Funktionsgeheimnis erst beim Einbau |
| 6 | `pg_net` unter Last | **erledigt**: 0 Verluste, Reihenfolge nicht garantiert |
| 7–9 | Modul, Ablage, Migrationsweg | erledigt |
| 10 | Vertragstest-Schnittstelle | offen (Entwicklungsarbeit, kein Messpunkt) |
| 11 | Backup | offen: braucht das Datenbankpasswort von Dev für `pg_dump` |
| 12 | D3 Engine-Ort | **entschieden 19.12.: Edge Function** |
| 13 | D2 Störungsfenster T1 | **entschieden 19.12.: angenommen** |
| 14 | Zeitquelle | lokal belegt, auf Supabase selbst nicht eigens geprüft |
| 15 | Beobachtbarkeit | offen (Entwurf) |

## Aufräumen (19.12.2026)

**Auf Dev entfernt:**
- Schema `rwprobe` (alle Messtabellen)
- Vault-Geheimnisse `rwprobe_secret` und `rwprobe_rotation`
- alle Cron-Jobs und deren Laufhistorie

Danach geprüft: 0 Reste.

**Bleibt:**
- **Edge Function `probe`**: Mit meinem Werkzeug kann ich sie nicht löschen. Bitte im Supabase-Dashboard unter Dev → Edge Functions → `probe` → Delete entfernen, oder als Messhilfe stehen lassen. Sie ist nur mit API-Schlüssel aufrufbar und gibt nur Laufzeitdaten zurück.
- Erweiterungen `pg_cron` und `pg_net` und die zwei Migrationseinträge vom 17.11. (werden für den Betrieb gebraucht).

## Vorbefund (16.12.2026, nur lesend)

- Beide Supabase-Projekte im **Free-Tarif**. Laut Supabase-Doku (abgerufen 16.12.2026):
  - Pause nach 7 Tagen geringer Aktivität (`guides/platform/free-project-pausing`)
  - keine Backups (`guides/platform/backups`)
  - 500.000 Funktionsaufrufe pro Monat (`guides/functions/pricing`)
  - Edge Functions: 2 s CPU je Anfrage, 150 s Laufzeit, 256 MB (`guides/functions/limits`)
- Für Freigabephase 3 (öffentlich) ist ein bezahlter Tarif nötig. Das ist eine Empfehlung, keine Entscheidung.
- Engine-Kosten lokal (Node/Bun, 200 Kämpfe):
  - 4 Spieler: Median 0,25 ms je Runde
  - 8 Spieler: Median 0,5 ms je Runde
  - p99 unter 2 ms
- Edge Function `probe` (Laufzeit `supabase-edge-runtime 1.79.1`, Deno 2.1.4): Antwort 0,3–0,7 s, ohne Schlüssel 401.
- Probe vom 17.11.2026: `pg_cron` im 5-s-Takt lief sauber (14 Läufe).
