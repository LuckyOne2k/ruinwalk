-- ROLLBACK Q4 (NICHT ANGEWENDET): macht supabase/migration_q4_quest_abgleich.sql rückgängig und stellt den Stand nach Q3 wieder her:
-- quest_nach_speichern wörtlich in der Q2-Fassung (wie supabase/migration_q2_quest_bestaetigung.sql), quest_state wörtlich in der Q1-Fassung
-- (wie supabase/migration_q1_quest_grundlage.sql; Q2 und Q3 haben sie nicht geändert), entfernt quest_qrid. DATEN bleiben unverändert: Gutschriften
-- behalten ihren zuletzt abgeglichenen Status; danach gleicht niemand mehr ab (im_spielstand bleibt im_spielstand, offen bleibt offen), nach Fristende
-- schreibt Q2 sie wie bisher fest (im_spielstand -> endgueltig, offen -> verfallen). quest_state liefert danach wieder alle Questzeilen und Gutschriften.
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/rollback_q4_quest_abgleich.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten (wie migration_q4): nur Funktionen, keine Tabelle. „set local“ gilt nur für diese Transaktion (QS-22).
set local lock_timeout = '5s';
do $pruef$
begin
  if to_regprocedure('public.quest_qrid(jsonb)') is null then
    raise exception 'Rollback Q4: Q4 ist nicht eingespielt. Nichts geändert.';
  end if;
  -- Ist Q5 (Levelkurve v2) eingespielt, zuerst supabase/rollback_q5_level_kurve.sql: Q5 setzt Q4 voraus (feste Reihenfolge der Rücknahmen).
  -- Geprüft wird, dass quest_level_sekunden die Q2-Fassung ist (md5 des Funktionstexts); sonst wäre das Ergebnis nicht der Q3-Stand.
  if (select md5(prosrc) from pg_proc where oid = to_regprocedure('public.quest_level_sekunden(int)')) is distinct from 'a55bdf010751c7d5b46cebf9dad34bef' then
    raise exception 'Rollback Q4: Q5 ist eingespielt (quest_level_sekunden nicht in der Q2-Fassung) – zuerst supabase/rollback_q5_level_kurve.sql. Nichts geändert.';
  end if;
end $pruef$;
-- zuerst quest_nach_speichern (Q2-Fassung, ruft quest_qrid nicht mehr auf), dann quest_state (Q1-Fassung), dann quest_qrid entfernen
create or replace function public.quest_nach_speichern(p_id uuid, p_data jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); erstellt timestamptz; cf record; neu boolean; t timestamptz; te numeric;
        z jsonb; zt jsonb; lvl int; lc int; geaendert boolean := false; faellig jsonb[] := '{}';
        k text; r numeric; cv numeric; cw numeric; tk numeric; ue numeric; l0 int; rest numeric;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  select c.created_at into erstellt from public.characters c where c.character_id = p_id and c.account_id = uid;
  if erstellt is null then raise exception 'not_found' using errcode = 'PT404'; end if;
  if coalesce(p_data->>'test', '') <> 'true' then
    select * into cf from public.character_confirmed where character_id = p_id for update;
    neu := not found;
    t := clock_timestamp();   -- erst NACH der Sperre (Fristen/Budget nie aus dem Transaktionsbeginn)
    te := round(extract(epoch from t), 6);
    z := coalesce(cf.zaehler, '{}'); zt := coalesce(cf.zeit, '{}'); lvl := cf.level;
    for k, r in select e.key, (e.value #>> '{}')::numeric from jsonb_each(public.quest_raten()) e order by e.key loop
      cv := public.quest_clientwert(p_data, k);
      if not (z ? k) then
        -- Erste Bestätigung (E1): beim Anlegen der Zeile gilt der gültige Clientwert einmalig als Startstand; ein Schlüssel, der erst später
        -- auftaucht, beginnt bei 0 (sonst ließe sich ein Schlüssel zurückhalten und später ungebremst nachreichen).
        z := z || jsonb_build_object(k, case when neu then coalesce(cv, 0) else 0 end);
        zt := zt || jsonb_build_object(k, te);
        geaendert := true;
      elsif not (zt ? k) then
        zt := zt || jsonb_build_object(k, te);   -- Zeile ohne Zeitbezug (vor Paket 3a angelegt): Bucket beginnt jetzt
        geaendert := true;
      elsif cv is not null and cv > (z->>k)::numeric then
        cw := (z->>k)::numeric;
        tk := greatest((zt->>k)::numeric, te - 43200);                       -- 12-h-Puffer
        ue := greatest(least(cv - cw, floor(r * (te - tk) / 3600)), 0);
        if ue > 0 then
          z := jsonb_set(z, array[k], to_jsonb(cw + ue));
          zt := jsonb_set(zt, array[k], to_jsonb(round(tk + ue * 3600 / r, 6)));
          geaendert := true;
        end if;
      end if;
      cw := (z->>k)::numeric;
      if cv is not null and cv - cw > r then   -- Rückstand größer als eine Stunde Rate: Kandidat für das Protokoll
        faellig := faellig || jsonb_build_object('schluessel', k, 'client', cv, 'bestaetigt', cw, 'rate_h', r);
      end if;
    end loop;
    -- Level (F2): erste Bestätigung = Level 1, Bucket ab Erstellung des Charakters; danach nur über quest_level_sekunden.
    lc := case when p_data->>'lv' ~ '^[0-9]{1,9}$' then least(greatest((p_data->>'lv')::int, 1), 50) end;
    if lvl is null then
      lvl := 1; zt := zt || jsonb_build_object('level', round(extract(epoch from erstellt), 6)); geaendert := true;
    elsif not (zt ? 'level') then
      zt := zt || jsonb_build_object('level', te); geaendert := true;
    end if;
    if lc is not null and lc > lvl then
      l0 := lvl;
      tk := greatest((zt->>'level')::numeric, te - 43200);
      while lvl < lc and tk + public.quest_level_sekunden(lvl) <= te loop
        tk := tk + public.quest_level_sekunden(lvl); lvl := lvl + 1;
      end loop;
      if lvl > l0 then zt := jsonb_set(zt, '{level}', to_jsonb(round(tk, 6))); geaendert := true; end if;
      select coalesce(sum(public.quest_level_sekunden(g)), 0) into rest from generate_series(lvl, lc - 1) g;
      if rest > 3600 then
        faellig := faellig || jsonb_build_object('schluessel', 'level', 'client', lc, 'bestaetigt', lvl, 'rest_s', round(rest));
      end if;
    end if;
    if neu then
      insert into public.character_confirmed(character_id, level, zaehler, zeit, aktualisiert_am) values (p_id, lvl, z, zt, t);
    elsif geaendert then
      update public.character_confirmed set level = lvl, zaehler = z, zeit = zt, aktualisiert_am = t where character_id = p_id;
    end if;
    -- Protokoll (F3): höchstens 1 Eintrag je Charakter, Schlüssel und Stunde (die Charakterzeile ist gesperrt, also kein Wettlauf).
    if cardinality(faellig) > 0 then
      insert into public.quest_audit(character_id, grund, detail, at)
      select p_id, 'bestaetigung_rueckstand', f.d, t from unnest(faellig) f(d)
       where not exists (select 1 from public.quest_audit a where a.character_id = p_id and a.at > t - interval '1 hour'
                           and a.grund = 'bestaetigung_rueckstand' and a.detail->>'schluessel' = f.d->>'schluessel');
    end if;
  end if;
  -- Gutschriften nach Fristende verzögert festschreiben (nur aus gespeichertem Status + Serverzeit, ohne Clientliste):
  -- im_spielstand -> endgueltig, offen -> verfallen. Der Abgleich offen <-> im_spielstand (rid-Liste) folgt mit Paket 3b/3c.
  update public.quest_rewards g set status = case g.status when 'im_spielstand' then 'endgueltig' else 'verfallen' end
   where g.character_id = p_id and g.status in ('offen', 'im_spielstand') and g.gueltig_bis < clock_timestamp();
end $$;
create or replace function public.quest_state(p_character uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); t timestamptz := clock_timestamp(); dt date; dw date; sl smallint; cf record; res jsonb;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  if current_setting('transaction_isolation') <> 'read committed' then raise exception 'read_committed_required' using errcode = '25000'; end if;
  if p_character is null then raise exception 'not_found' using errcode = 'PT404'; end if;
  dt := public.quest_periode_datum('tag', t);
  dw := public.quest_periode_datum('woche', t);
  -- 1. Rotation (global, vor jeder Charaktersperre)
  perform public.quest_rotation_sichern('tag', dt);
  perform public.quest_rotation_sichern('woche', dw);
  -- 2. Profil (key share), 3. Charakterzeile
  perform 1 from public.profiles where account_id = uid for key share;
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  select slot_number into sl from public.characters where character_id = p_character and account_id = uid for key share;
  if sl is null then raise exception 'not_found' using errcode = 'PT404'; end if;
  if sl = 3 and not public.has_entitlement(uid, 'third_character_slot') then raise exception 'character_locked' using errcode = 'PT403'; end if;
  -- 4. Lesen (ohne Sperre)
  select level, zaehler, story_done into cf from public.character_confirmed where character_id = p_character;
  res := jsonb_build_object(
    'server_zeit', t,
    'perioden', jsonb_build_object(
       'tag',   jsonb_build_object('datum', dt, 'start', public.quest_periode_start(dt), 'ende', public.quest_periode_start(dt + 1)),
       'woche', jsonb_build_object('datum', dw, 'start', public.quest_periode_start(dw), 'ende', public.quest_periode_start(dw + 7))),
    'rotation', jsonb_build_object(
       'tag',   coalesce((select jsonb_agg(jsonb_build_object('quest_key', u.k, 'version', u.v) order by u.o) from public.quest_rotation q,
                          unnest(q.quest_keys, q.versionen) with ordinality as u(k, v, o) where q.periode_typ = 'tag' and q.periode_datum = dt), '[]'),
       'woche', coalesce((select jsonb_agg(jsonb_build_object('quest_key', u.k, 'version', u.v) order by u.o) from public.quest_rotation q,
                          unnest(q.quest_keys, q.versionen) with ordinality as u(k, v, o) where q.periode_typ = 'woche' and q.periode_datum = dw), '[]')),
    'aktivierung', jsonb_build_object('tag_woche', false, 'grund', 'gesperrt_bis_paket_3'),
    'stufe', public.quest_stufe(cf.level),
    'bestaetigt', case when cf is null then null else jsonb_build_object('level', cf.level, 'zaehler', cf.zaehler, 'story_done', to_jsonb(cf.story_done)) end,
    'events', coalesce((select jsonb_agg(jsonb_build_object('event_key', e.event_key, 'start_at', e.start_at, 'end_at', e.end_at) order by e.event_key)
                          from public.quest_events e where e.start_at <= t and t < e.end_at), '[]'),
    'quests', coalesce((select jsonb_agg(jsonb_build_object('quest_key', q.quest_key, 'inst_key', q.inst_key, 'version', q.version, 'status', q.status,
                          'periode_datum', q.periode_datum, 'stufe', q.stufe, 'menge_soll', q.menge_soll, 'start_stand', q.start_stand, 'npc_ref', q.npc_ref,
                          'aktiviert_am', q.aktiviert_am, 'abgeschlossen_am', q.abgeschlossen_am) order by q.quest_key, q.inst_key)
                          from public.character_quests q where q.character_id = p_character), '[]'),
    -- Gutschriften mit verzögert berechnetem Zustand (Fristende ohne Cron); geschrieben wird der Zustand erst in Paket 3.
    'gutschriften', coalesce((select jsonb_agg(jsonb_build_object('rid', g.rid, 'belohnung', g.belohnung, 'status',
                          case when t > g.gueltig_bis and g.status = 'im_spielstand' then 'endgueltig'
                               when t > g.gueltig_bis and g.status = 'offen' then 'verfallen' else g.status end,
                          'gueltig_bis', g.gueltig_bis) order by g.rid)
                          from public.quest_rewards g where g.character_id = p_character), '[]'));
  return res;
end $$;
drop function public.quest_qrid(jsonb);
commit;
