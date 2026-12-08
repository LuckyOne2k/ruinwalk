-- ROLLBACK Q2 (NICHT ANGEWENDET): macht supabase/migration_q2_quest_bestaetigung.sql rückgängig und stellt den Stand nach Q1 wieder her:
-- save_character wörtlich in der B4-Fassung (wie supabase/migration_b4_speichern_reihenfolge.sql), character_confirmed_guard in der Q1-Fassung,
-- entfernt quest_nach_speichern, quest_clientwert, quest_level_sekunden, quest_raten, quest_zeit_ok, den Index quest_audit_zeit und die Spalte
-- character_confirmed.zeit. DATEN: Die Zeitbezüge (zeit) gehen verloren. Bestätigte Werte (level, zaehler), Protokolleinträge
-- (quest_audit, grund bestaetigung_rueckstand) und nach Fristende festgeschriebene Gutschriften (endgueltig/verfallen) bleiben erhalten; danach
-- schreibt niemand mehr in character_confirmed. Ein erneutes Einspielen von Q2 beginnt die Zeitbezüge neu (Bucket ab dann, keine Doppelübernahme).
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/rollback_q2_quest_bestaetigung.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten (wie migration_q2): DROP COLUMN braucht ACCESS EXCLUSIVE auf public.character_confirmed, DROP INDEX auf public.quest_audit.
-- public.characters wird nicht gesperrt. Danach Abbruch (55P03) und vollständiges Zurückrollen; „set local“ gilt nur für diese Transaktion (QS-15).
set local lock_timeout = '5s';
do $pruef$
begin
  if to_regprocedure('public.quest_nach_speichern(uuid,jsonb)') is null then
    raise exception 'Rollback Q2: Q2 ist nicht eingespielt. Nichts geändert.';
  end if;
  -- Ist Paket 3b (Q3) eingespielt, zuerst supabase/rollback_q3_quest_abschluss.sql: sonst blieben Aktivierung und Abschluss mit eingefrorenen
  -- bestätigten Werten stehen (Startstände ohne Fortschritt). Abbruch vor jeder Änderung.
  if to_regprocedure('public.quest_complete(uuid,text,text)') is not null then
    raise exception 'Rollback Q2: Q3 ist eingespielt – zuerst supabase/rollback_q3_quest_abschluss.sql. Nichts geändert.';
  end if;
end $pruef$;
-- zuerst save_character (B4-Fassung, ruft quest_nach_speichern nicht mehr auf), dann die Q2-Funktionen entfernen
create or replace function public.save_character(p_id uuid, p_expected_version int, p_data jsonb)
returns int language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); v int; d jsonb; sl smallint;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  if not public.is_verified(uid) then raise exception 'email_not_verified' using errcode = 'PT403'; end if;
  if p_data is null or jsonb_typeof(p_data) <> 'object' or p_data = '{}'::jsonb then raise exception 'invalid_data' using errcode = '22023'; end if;
  d := jsonb_set(p_data, '{cid}', to_jsonb(p_id::text));
  perform 1 from public.profiles where account_id = uid for key share;   -- B-4: Profilsperre ZUERST (Pr-Torregel, wie delete_character)
  if not found then raise exception 'version_conflict' using errcode = 'PT409'; end if;   -- Konto wird/ist gelöscht: gleiche Meldung wie fehlender Charakter
  select slot_number into sl from public.characters where character_id = p_id and account_id = uid for update;
  if sl is null then
    -- gleiche Meldung für "fremd/nicht vorhanden" und "falsche Version": verrät nichts über fremde Charaktere
    raise exception 'version_conflict' using errcode = 'PT409';
  end if;
  if sl = 3 and not public.has_entitlement(uid, 'third_character_slot') then
    raise exception 'character_locked' using errcode = 'PT403';   -- ohne gültige Berechtigung gesperrt, Daten bleiben unverändert
  end if;
  update public.characters c
     set character_data = d, character_class = public.safe_class(d), level = public.safe_level(d),
         version = c.version + 1, updated_at = now(), last_played = now()
   where c.character_id = p_id and c.account_id = uid and c.version = p_expected_version
   returning c.version into v;
  if v is null then raise exception 'version_conflict' using errcode = 'PT409'; end if;
  return v;
end $$;
drop function public.quest_nach_speichern(uuid,jsonb), public.quest_clientwert(jsonb,text), public.quest_level_sekunden(int), public.quest_raten();
create or replace function public.character_confirmed_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' then
    if exists (select 1 from public.characters where character_id = old.character_id) then raise exception 'confirmed_immutable' using errcode = '42501'; end if;
    return old;
  end if;
  if new.character_id <> old.character_id
     or (old.level is not null and (new.level is null or new.level < old.level))
     or exists (select 1 from jsonb_each(old.zaehler) o where coalesce((new.zaehler ->> o.key)::bigint, -1) < (o.value::text)::bigint)
     or not (new.story_done @> old.story_done) then
    raise exception 'confirmed_only_increases' using errcode = '42501';
  end if;
  return new;
end $$;
alter table public.character_confirmed drop column zeit;
drop function public.quest_zeit_ok(jsonb);
drop index public.quest_audit_zeit;
commit;
