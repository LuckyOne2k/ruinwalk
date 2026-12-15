-- MIGRATION Q5 (LIVE eingespielt am 15.12.2026, docs/QUEST_LIVEGANG.md §8; vorbereitet 14.12.2026): Levelbremse public.quest_level_sekunden an die XP-Kurve v2 des Clients angleichen
-- (Entscheidung Pascal 14.12.2026; Prüfbericht docs/QUEST_Q5_LEVELKURVE.md).
-- Nur nach ausdrücklicher Freigabe auf einem Projekt einspielen. Voraussetzungen (werden VOR jeder Änderung geprüft, sonst Abbruch ohne Änderung):
--   * Q4 eingespielt (supabase/migration_q4_quest_abgleich.sql, damit auch Q3, Q2, Q1 und B4), Q5 noch nicht;
--   * public.quest_level_sekunden ist die Q2-Fassung (Vergleich über md5 des Funktionstexts a55bdf010751c7d5b46cebf9dad34bef), damit
--     supabase/rollback_q5_level_kurve.sql genau den Stand davor wiederherstellt.
-- Änderung: nur der Funktionstext von quest_level_sekunden. Bedarf need(L) statt L·40: 30/50/70/90 für L 1–4, ab L 5 40·L + 4·L·max(0, L−7)
-- (wie der Client). XPH je Gebietsstufe (9000/16000/25000/37000/40000), Stufengrenzen, Signatur, Rückgabetyp, immutable, search_path, Eigentümer
-- und Rechte bleiben unverändert (create or replace behält Eigentümer und Rechte; das revoke unten ist nur ausdrücklich und ändert nichts).
-- Summe 1 -> 50 steigt von 5.807 s (1,6 h) auf 18.365,63 s (5,1 h) und bleibt unter dem 12-h-Puffer (bekannte Grenze, unverändert).
-- Keine Tabelle, kein Index, keine Daten: bestätigte Level (character_confirmed.level) und Zeitbezüge bleiben; die neue Bremse wirkt erst beim
-- nächsten Speichern eines Charakters (quest_nach_speichern ruft die Funktion auf). Rücknahme: supabase/rollback_q5_level_kurve.sql.
-- Gleichwertigkeit mit supabase/schema.sql prüft server/instance/tests/quest-sperren.mjs (QS-23, Katalogvergleich und Vorprüfungen).
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/migration_q5_level_kurve.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten. Q5 ändert nur eine Funktion (keine Tabelle, kein Index); das Ersetzen wartet höchstens auf eine gleichzeitige
-- Änderung derselben Funktion. Laufende Aufrufe beenden sich mit der alten Fassung. „set local“ gilt nur für diese Transaktion (QS-23).
set local lock_timeout = '5s';
-- Vorprüfung (vor jeder Änderung): Q4 vorhanden, Q5 noch nicht, Ausgangsfassung wie erwartet.
do $pruef$
declare h text := (select md5(prosrc) from pg_proc where oid = to_regprocedure('public.quest_level_sekunden(int)'));
begin
  if to_regprocedure('public.quest_qrid(jsonb)') is null then
    raise exception 'Q5-Vorprüfung: Q4 ist nicht eingespielt – zuerst supabase/migration_q4_quest_abgleich.sql. Nichts geändert.';
  end if;
  if h = 'c0fe0f58fe3ebab701f0e04b3f9850cd' then
    raise exception 'Q5-Vorprüfung: Q5 ist bereits eingespielt. Nichts geändert.';
  end if;
  if h is distinct from 'a55bdf010751c7d5b46cebf9dad34bef' then
    raise exception 'Q5-Vorprüfung: quest_level_sekunden weicht von der Q2-Fassung ab (Rollback Q5 stellte sonst den falschen Stand her). Nichts geändert.';
  end if;
end $pruef$;

-- Level-Bucket (F2): Sekunden für den Schritt L -> L+1 = need(L) XP / XPH(Gebietsstufe von L) Stunden; XPH 9000/16000/25000/37000/40000 je Stufe 1–5
-- (Stufengrenzen BAND_LO wie quest_stufe). need(L) wie die XP-Kurve v2 im Client (Pascal 14.12.2026): 30/50/70/90 für L 1–4, ab L 5
-- 40·L + 4·L·max(0, L−7). Ab Level 50 (LV_CAP) kein weiterer Schritt (null). Stand Q5 (supabase/migration_q5_level_kurve.sql).
create or replace function public.quest_level_sekunden(p_level int) returns numeric language sql immutable set search_path = public, pg_temp as $$
  select case when p_level between 1 and 49 then
    case p_level when 1 then 30 when 2 then 50 when 3 then 70 when 4 then 90 else 40 * p_level + 4 * p_level * greatest(p_level - 7, 0) end
    * 3600.0 / case public.quest_stufe(p_level) when 1 then 9000 when 2 then 16000 when 3 then 25000 when 4 then 37000 else 40000 end end;
$$;

-- Rechte ausdrücklich wie Q2/schema.sql: für keine Client-Rolle ausführbar (nur intern aus quest_nach_speichern). service_role bleibt unberührt.
revoke all on function public.quest_level_sekunden(int) from public, anon, authenticated;
commit;
