-- ROLLBACK Q3 (NICHT ANGEWENDET): macht supabase/migration_q3_quest_abschluss.sql rückgängig und stellt den Stand nach Q2 wieder her:
-- entfernt die Tabellenregel quest_defs_belohnung und die Funktionen quest_aktivieren, quest_complete, quest_belohnung_ok, quest_belohnung_stufe,
-- quest_belohnung_grenzen und quest_menge. DATEN bleiben erhalten: aktivierte Tages-/Wochenzeilen (character_quests, auch abgeschlossen/verfallen)
-- und Gutschriften (quest_rewards); Q2 (save_character) schreibt Gutschriften weiter nach Fristende fest. Danach kann niemand mehr aktivieren
-- oder abschließen; offene Questzeilen bleiben bis zu einem erneuten Einspielen von Q3 stehen (dann Verfall beim nächsten Aufruf).
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/rollback_q3_quest_abschluss.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten (wie migration_q3): DROP CONSTRAINT braucht ACCESS EXCLUSIVE auf public.quest_defs. Andere Tabellen werden nicht
-- gesperrt. Danach Abbruch (55P03) und vollständiges Zurückrollen; „set local“ gilt nur für diese Transaktion (QS-20).
set local lock_timeout = '5s';
do $pruef$
begin
  if to_regprocedure('public.quest_complete(uuid,text,text)') is null then
    raise exception 'Rollback Q3: Q3 ist nicht eingespielt. Nichts geändert.';
  end if;
  -- Ist Paket 3d (Q4) eingespielt, zuerst supabase/rollback_q4_quest_abgleich.sql: Q4 setzt Q3 voraus (Abgleich der Gutschriften aus quest_complete).
  -- Abbruch vor jeder Änderung.
  if to_regprocedure('public.quest_qrid(jsonb)') is not null then
    raise exception 'Rollback Q3: Q4 ist eingespielt – zuerst supabase/rollback_q4_quest_abgleich.sql. Nichts geändert.';
  end if;
end $pruef$;
alter table public.quest_defs drop constraint quest_defs_belohnung;
drop function public.quest_complete(uuid,text,text), public.quest_aktivieren(uuid), public.quest_menge(jsonb,int), public.quest_belohnung_stufe(jsonb,int),
              public.quest_belohnung_ok(text,jsonb), public.quest_belohnung_grenzen();
commit;
