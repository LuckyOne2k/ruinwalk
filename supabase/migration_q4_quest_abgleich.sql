-- MIGRATION Q4 (LIVE eingespielt am 11.12.2026, docs/QUEST_LIVEGANG.md): Quest-System Paket 3d – Abgleich offen <-> im_spielstand und Begrenzung von quest_state (docs/QUEST_PAKET3D_BERICHT.md).
-- Nur nach ausdrücklicher Freigabe auf einem Projekt einspielen. Voraussetzungen (werden VOR jeder Änderung geprüft, sonst Abbruch ohne Änderung):
--   * Q3 eingespielt (supabase/migration_q3_quest_abschluss.sql, damit auch Q2, Q1 und B4), Q4 noch nicht;
--   * public.quest_state ist die Q1-Fassung und public.quest_nach_speichern die Q2-Fassung (Vergleich über md5 des Funktionstexts), damit
--     supabase/rollback_q4_quest_abgleich.sql genau den Stand davor wiederherstellt.
-- Änderungen: neue reine Funktion quest_qrid (rid-Liste aus dem Spielstand, für keine Client-Rolle ausführbar); quest_nach_speichern gleicht nach den
-- bestätigten Werten und VOR dem Fristblock den Status laufender Gutschriften mit p_data.qrid ab (offen <-> im_spielstand, auch im Testmodus);
-- quest_state liefert nur laufende Perioden und Gutschriften mit laufender oder vor höchstens 14 Tagen beendeter Frist (B4) und eine zutreffende
-- Angabe aktivierung. Signaturen, Rechte und Tabellen bleiben unverändert; keine Daten werden beim Einspielen verändert (der Abgleich wirkt erst
-- beim nächsten Speichern eines Charakters). Rücknahme: supabase/rollback_q4_quest_abgleich.sql.
-- Gleichwertigkeit mit supabase/schema.sql prüft server/instance/tests/quest-sperren.mjs (QS-22, Katalogvergleich und Vorprüfungen).
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/migration_q4_quest_abgleich.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten. Q4 ändert nur Funktionen (keine Tabelle, kein Index); das Ersetzen wartet höchstens auf eine gleichzeitige
-- Änderung derselben Funktion. Laufende Aufrufe beenden sich mit der alten Fassung. „set local“ gilt nur für diese Transaktion (QS-22).
set local lock_timeout = '5s';
-- Vorprüfung (vor jeder Änderung): Q3 vorhanden, Q4 noch nicht, Ausgangsfassungen wie erwartet.
do $pruef$
begin
  if to_regprocedure('public.quest_complete(uuid,text,text)') is null or to_regprocedure('public.quest_nach_speichern(uuid,jsonb)') is null then
    raise exception 'Q4-Vorprüfung: Q3 ist nicht eingespielt – zuerst supabase/migration_q3_quest_abschluss.sql. Nichts geändert.';
  end if;
  if to_regprocedure('public.quest_qrid(jsonb)') is not null then
    raise exception 'Q4-Vorprüfung: Q4 ist bereits eingespielt. Nichts geändert.';
  end if;
  if (select md5(prosrc) from pg_proc where oid = to_regprocedure('public.quest_state(uuid)')) is distinct from '4409049cf120150fc4d27ca5f542604f'
     or (select md5(prosrc) from pg_proc where oid = to_regprocedure('public.quest_nach_speichern(uuid,jsonb)')) is distinct from '41ede53b4123fcf76b8f01c7bcbae5d6' then
    raise exception 'Q4-Vorprüfung: quest_state oder quest_nach_speichern weicht von der Q1- bzw. Q2-Fassung ab (Rollback Q4 stellte sonst den falschen Stand her). Nichts geändert.';
  end if;
end $pruef$;

-- rid-Liste aus dem Spielstand (rein, wirft nie): nur ein Array zählt, davon höchstens die LETZTEN 1000 Einträge (der Client hängt neue rids hinten an
-- und behält die neuesten 1000, S.qrid); Nicht-Strings und Strings über 160 Byte (länger als jede rid) werden ignoriert. Sonst leere Liste.
create or replace function public.quest_qrid(p_data jsonb) returns text[] language plpgsql immutable set search_path = public, pg_temp as $$
declare a jsonb; n int;
begin
  if p_data is null or jsonb_typeof(p_data) <> 'object' or jsonb_typeof(p_data -> 'qrid') is distinct from 'array' then return '{}'; end if;
  a := p_data -> 'qrid';
  n := jsonb_array_length(a);
  return coalesce((select array_agg(x.v order by x.i) from (select i, a ->> i as v from generate_series(greatest(n - 1000, 0), n - 1) i
                                                          where jsonb_typeof(a -> i) = 'string') x
                    where octet_length(x.v) <= 160), '{}');
end $$;

revoke all on function public.quest_qrid(jsonb) from public, anon, authenticated;

-- Pflege nach dem Speichern: wie Q2, zusätzlich der Abgleich offen <-> im_spielstand (Paket 3d) vor dem Fristblock. Rechte bleiben (nur intern).
create or replace function public.quest_nach_speichern(p_id uuid, p_data jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); erstellt timestamptz; cf record; neu boolean; t timestamptz; te numeric;
        z jsonb; zt jsonb; lvl int; lc int; geaendert boolean := false; faellig jsonb[] := '{}';
        k text; r numeric; cv numeric; cw numeric; tk numeric; ue numeric; l0 int; rest numeric; ql text[];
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
  -- Paket 3d (Q4): Abgleich offen <-> im_spielstand – auch im Testmodus (Entscheidung Pascal: der Status folgt nur dem gespeicherten Dokument).
  -- im_spielstand genau dann, wenn die rid in der rid-Liste dieses Spielstands steht (quest_qrid: nur Strings, höchstens die letzten 1000), sonst offen.
  -- Nur eigene Gutschriften, deren Frist noch mindestens 1 s läuft (der Wächter quest_rewards_guard erlaubt offen <-> im_spielstand nur bis gueltig_bis;
  -- mit dem Abstand lehnt er hier nie ab, Speichern scheitert also nicht); nur Zeilen, deren Status sich ändert. endgueltig/verfallen sind nicht in der
  -- Auswahl (und der Wächter verbietet jeden Rückweg). Steht VOR dem Fristblock: Nach Fristende gilt der zuletzt abgeglichene Status.
  ql := public.quest_qrid(p_data);
  update public.quest_rewards g set status = case when g.rid in (select unnest(ql)) then 'im_spielstand' else 'offen' end   -- in (select …): Hash statt Liste
   where g.character_id = p_id and g.status in ('offen', 'im_spielstand') and g.gueltig_bis > clock_timestamp() + interval '1 second'
     and (g.status = 'im_spielstand') <> (g.rid in (select unnest(ql)))
     and exists (select 1 from public.characters c where c.character_id = g.character_id and c.account_id = uid);
  -- Gutschriften nach Fristende verzögert festschreiben (nur aus gespeichertem Status + Serverzeit, ohne Clientliste):
  -- im_spielstand -> endgueltig, offen -> verfallen (Abgleich davor: Paket 3d).
  update public.quest_rewards g set status = case g.status when 'im_spielstand' then 'endgueltig' else 'verfallen' end
   where g.character_id = p_id and g.status in ('offen', 'im_spielstand') and g.gueltig_bis < clock_timestamp();
end $$;

-- quest_state: begrenzte Antwort (B4) und zutreffende Angabe aktivierung; Signatur, Sperrfolge und Rechte unverändert.
create or replace function public.quest_state(p_character uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); t timestamptz := clock_timestamp(); dt date; dw date; sl smallint; tm text; cf record; res jsonb;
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
  select slot_number, character_data ->> 'test' into sl, tm from public.characters where character_id = p_character and account_id = uid for key share;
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
    'aktivierung', jsonb_build_object('tag_woche', tm is distinct from 'true' and cf.level is not null,   -- wie quest_aktivieren (Testmodus: not_found, ohne Level: level_unconfirmed)
                                      'grund', case when tm = 'true' then 'testmodus' when cf.level is null then 'level_unconfirmed' end),
    'stufe', public.quest_stufe(cf.level),
    'bestaetigt', case when cf is null then null else jsonb_build_object('level', cf.level, 'zaehler', cf.zaehler, 'story_done', to_jsonb(cf.story_done)) end,
    'events', coalesce((select jsonb_agg(jsonb_build_object('event_key', e.event_key, 'start_at', e.start_at, 'end_at', e.end_at) order by e.event_key)
                          from public.quest_events e where e.start_at <= t and t < e.end_at), '[]'),
    'quests', coalesce((select jsonb_agg(jsonb_build_object('quest_key', q.quest_key, 'inst_key', q.inst_key, 'version', q.version, 'status', q.status,
                          'periode_datum', q.periode_datum, 'stufe', q.stufe, 'menge_soll', q.menge_soll, 'start_stand', q.start_stand, 'npc_ref', q.npc_ref,
                          'aktiviert_am', q.aktiviert_am, 'abgeschlossen_am', q.abgeschlossen_am) order by q.quest_key, q.inst_key)
                          from public.character_quests q where q.character_id = p_character
                           and q.inst_key in ('d:' || to_char(dt, 'YYYY-MM-DD'), 'w:' || to_char(dw, 'YYYY-MM-DD'))), '[]'),   -- nur laufende Perioden (B4)
    -- Gutschriften mit verzögert berechnetem Zustand (Fristende ohne Cron; festgeschrieben beim Speichern). Nur Frist läuft oder endete vor <= 14 Tagen (B4).
    'gutschriften', coalesce((select jsonb_agg(jsonb_build_object('rid', g.rid, 'belohnung', g.belohnung, 'status',
                          case when t > g.gueltig_bis and g.status = 'im_spielstand' then 'endgueltig'
                               when t > g.gueltig_bis and g.status = 'offen' then 'verfallen' else g.status end,
                          'gueltig_bis', g.gueltig_bis) order by g.rid)
                          from public.quest_rewards g where g.character_id = p_character and g.gueltig_bis > t - interval '14 days'), '[]'));
  return res;
end $$;
commit;
