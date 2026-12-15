-- ROLLBACK Q5 (NICHT ANGEWENDET): macht supabase/migration_q5_level_kurve.sql rückgängig und stellt den Stand nach Q4 wieder her:
-- quest_level_sekunden wörtlich in der Q2-Fassung (wie supabase/migration_q2_quest_bestaetigung.sql; Q3 und Q4 haben sie nicht geändert), also wieder
-- L·40 XP je Level. DATEN bleiben unverändert: bestätigte Level und Zeitbezüge (character_confirmed) bleiben, wie sie sind; ab dem nächsten Speichern
-- gilt wieder die alte, lockerere Bremse (nie strenger als Q5, kein Spieler verliert ein bestätigtes Level).
-- Vorprüfung: quest_level_sekunden muss die Q5-Fassung sein (md5 c0fe0f58fe3ebab701f0e04b3f9850cd), sonst Abbruch ohne Änderung.
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/rollback_q5_level_kurve.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten (wie migration_q5): nur eine Funktion, keine Tabelle. „set local“ gilt nur für diese Transaktion (QS-23).
set local lock_timeout = '5s';
do $pruef$
declare h text := (select md5(prosrc) from pg_proc where oid = to_regprocedure('public.quest_level_sekunden(int)'));
begin
  if h = 'a55bdf010751c7d5b46cebf9dad34bef' then
    raise exception 'Rollback Q5: Q5 ist nicht eingespielt. Nichts geändert.';
  end if;
  if h is distinct from 'c0fe0f58fe3ebab701f0e04b3f9850cd' then
    raise exception 'Rollback Q5: quest_level_sekunden weicht von der Q5-Fassung ab (von Hand geändert?). Nichts geändert.';
  end if;
end $pruef$;
-- Level-Bucket (F2): Sekunden für den Schritt L -> L+1 = L·40 XP / XPH(Gebietsstufe von L) Stunden; XPH 9000/16000/25000/37000/40000 je Stufe 1–5
-- (Stufengrenzen BAND_LO wie quest_stufe, XP je Level wie index.html: S.lv*40). Ab Level 50 (LV_CAP) kein weiterer Schritt (null).
create or replace function public.quest_level_sekunden(p_level int) returns numeric language sql immutable set search_path = public, pg_temp as $$
  select case when p_level between 1 and 49 then
    p_level * 40 * 3600.0 / case public.quest_stufe(p_level) when 1 then 9000 when 2 then 16000 when 3 then 25000 when 4 then 37000 else 40000 end end;
$$;
revoke all on function public.quest_level_sekunden(int) from public, anon, authenticated;
commit;
