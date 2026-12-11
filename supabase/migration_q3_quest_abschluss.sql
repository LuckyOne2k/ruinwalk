-- MIGRATION Q3 (LIVE eingespielt am 11.12.2026, docs/QUEST_LIVEGANG.md): Quest-System Paket 3b – Aktivieren und Abschließen (docs/QUEST_PAKET3B_BERICHT.md).
-- Nur nach ausdrücklicher Freigabe auf einem Projekt einspielen. Voraussetzungen (werden VOR jeder Änderung geprüft, sonst Abbruch ohne Änderung):
--   * Q2 eingespielt (supabase/migration_q2_quest_bestaetigung.sql, damit auch Q1 und B4), Q3 noch nicht;
--   * alle vorhandenen Katalogzeilen (quest_defs) erfüllen die neue Belohnungsregel (sonst Abbruch mit Liste der Zeilen, nichts geändert).
-- Änderungen: neue reine Funktionen quest_belohnung_grenzen, quest_belohnung_ok, quest_belohnung_stufe, quest_menge; Tabellenregel
-- quest_defs_belohnung (check quest_belohnung_ok(bereich, belohnung)); neue Client-RPCs quest_aktivieren(uuid) und quest_complete(uuid,text,text)
-- (SECURITY DEFINER, nur authenticated). Bestehende Funktionen und Daten bleiben unverändert. Rücknahme: supabase/rollback_q3_quest_abschluss.sql.
-- Gleichwertigkeit mit supabase/schema.sql prüft server/instance/tests/quest-sperren.mjs (QS-20, Katalogvergleich und Vorprüfungen).
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/migration_q3_quest_abschluss.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten: Die Tabellenregel braucht ACCESS EXCLUSIVE auf public.quest_defs (kollidiert auch mit Lesern wie quest_state über die
-- Rotationsauswahl und Katalogabfragen der Clients). Andere Tabellen werden nicht gesperrt. Während der Wartezeit stauen sich Zugriffe auf quest_defs höchstens
-- etwa 5 s je Wartevorgang auf; danach bricht die Migration ab (55P03) und wird vollständig zurückgerollt. „set local“ gilt nur für diese Transaktion (QS-20).
set local lock_timeout = '5s';
-- Vorprüfung (vor jeder Änderung): Q2 vorhanden, Q3 noch nicht.
do $pruef$
begin
  if to_regprocedure('public.quest_nach_speichern(uuid,jsonb)') is null then
    raise exception 'Q3-Vorprüfung: Q2 ist nicht eingespielt – zuerst supabase/migration_q2_quest_bestaetigung.sql. Nichts geändert.';
  end if;
  if to_regprocedure('public.quest_complete(uuid,text,text)') is not null or to_regprocedure('public.quest_aktivieren(uuid)') is not null
     or to_regprocedure('public.quest_belohnung_ok(text,jsonb)') is not null
     or exists (select 1 from pg_constraint where conrelid = 'public.quest_defs'::regclass and conname = 'quest_defs_belohnung') then
    raise exception 'Q3-Vorprüfung: Q3 ist bereits eingespielt. Nichts geändert.';
  end if;
end $pruef$;

------------------------------------------------------------------------------------------------
-- Quests – Paket 3b: Aktivieren und Abschließen (Q3; docs/QUEST_PAKET3B_BERICHT.md)
--  * quest_aktivieren (F4, eigene RPC, nicht in quest_state): legt die Tages- und Wochenquests der aktuellen Rotation für den eigenen Charakter an
--    (on conflict do nothing). Festgeschrieben werden stufe = quest_stufe(BESTÄTIGTES Level, K1), menge_soll = basis × faktor[stufe] (aufgerundet)
--    und start_stand = bestätigte Zähler – nie Clientwerte. Ohne bestätigtes Level keine Aktivierung (level_unconfirmed).
--  * quest_complete: Abschluss nur, wenn bestätigte Zähler − start_stand ≥ menge_soll je Ziel und die Periode nicht abgelaufen ist; Gutschrift aus dem
--    Serverkatalog (quest_defs.belohnung der festgeschriebenen Version, für die festgeschriebene Stufe) mit on conflict (character_id, rid) do nothing.
--    Wiederholte Aufrufe liefern dieselbe Gutschrift (idempotent). In Paket 3b nur Tages- und Wochenquests (andere Bereiche: not_found).
--  * Verfall: jeder Aufruf von quest_aktivieren/quest_complete setzt abgelaufene Tages-/Wochenzeilen des Charakters (aktiv/abschlussbereit) auf verfallen.
--  * Sperrfolge (wie Paket 2): Rotation (nur quest_aktivieren, vor jeder Charaktersperre) -> Profil (for key share) -> Charakterzeile
--    (for no key update: serialisiert mit save_character/delete_character und parallelen Quest-Aufrufen, nicht mit quest_state) -> character_confirmed
--    (for share) -> character_quests -> quest_rewards. Keine Beratungssperre. Zeit: clock_timestamp() NACH den Sperren. Nur unter READ COMMITTED.
--  * Fremde, unbekannte, gesperrte (Platz 3 ohne Berechtigung) und Testmodus-Charaktere (character_data.test = true): not_found (verrät nichts).
--  * Belohnungsregel (Tabellenregel quest_defs_belohnung, gilt für jeden Schreibweg): nur xp, kupfer, items. xp/kupfer = ganze Zahl (gilt für jede Stufe,
--    muss also die Grenze der kleinsten Stufe einhalten) oder genau 5 ganze Zahlen (je Gebietsstufe 1–5, je eigene Grenze). items: höchstens 3 Arten
--    aus einer festen Liste mit Höchstmenge. Grenzen (rw-gamedesign 08.12.2026, gesenkt Pascal 10.12.2026) als Code in quest_belohnung_grenzen (nur per Migration änderbar).
------------------------------------------------------------------------------------------------
-- Obergrenzen je Bereich und Gebietsstufe 1–5 (xp, kupfer) und je Gegenstand (Pascal 10.12.2026, gesenkt). items_tag gilt nur im Bereich tag und
-- ersetzt dort je Schlüssel die items-Grenze (fehlender Schlüssel: items-Grenze). story-kupfer fest 300 je Stufe; neben = ¼ von xp story bzw.
-- kupfer pruefung/event (abgerundet).
create or replace function public.quest_belohnung_grenzen() returns jsonb language sql immutable set search_path = public, pg_temp as $$
  select '{"tag":     {"xp":[20,70,120,180,250],     "kupfer":[20,24,40,60,90]},
           "woche":   {"xp":[110,380,650,970,1350],  "kupfer":[110,130,220,320,490]},
           "story":   {"xp":[50,165,280,420,585],    "kupfer":[300,300,300,300,300]},
           "pruefung":{"xp":[50,165,280,420,585],    "kupfer":[50,60,95,140,210]},
           "event":   {"xp":[50,165,280,420,585],    "kupfer":[50,60,95,140,210]},
           "neben":   {"xp":[12,41,70,105,146],      "kupfer":[12,15,23,35,52]},
           "items":   {"trank":5,"rune0":2,"stock":12,"stein":12,"ranke":12,"holz":12,"kraut":12,"eisenerz":5,"fell":5,"kaefer":5,
                       "hauer":5,"gift":5,"knochen":5,"haut":5,"geist":5,"horn":5,"feder":5},
           "items_tag":{"trank":2,"rune0":1,"stock":6,"stein":6,"ranke":6,"holz":6,"kraut":6},
           "items_arten":3}'::jsonb;
$$;
-- Belohnungsregel für quest_defs.belohnung (rein, wirft nie). Leeres Objekt = keine Belohnung (erlaubt).
create or replace function public.quest_belohnung_ok(p_bereich text, p jsonb) returns boolean language plpgsql immutable set search_path = public, pg_temp as $$
declare g jsonb := public.quest_belohnung_grenzen(); k text; v jsonb; i int; lim jsonb; n int;
begin
  if p is null or jsonb_typeof(p) <> 'object' or p_bereich is null or p_bereich not in ('tag', 'woche', 'story', 'pruefung', 'event', 'neben') then return false; end if;   -- nur Questbereiche, nie interne Grenzschlüssel (items, items_tag, items_arten)
  for k, v in select e.key, e.value from jsonb_each(p) e loop
    if k in ('xp', 'kupfer') then
      lim := g -> p_bereich -> k;
      if jsonb_typeof(v) = 'number' then   -- ein Wert für jede Stufe: Grenze der kleinsten Stufe
        if (v::text) !~ '^[0-9]{1,9}$' or (v::text)::int > (select min(x::int) from jsonb_array_elements_text(lim) x) then return false; end if;
      elsif jsonb_typeof(v) = 'array' and jsonb_array_length(v) = 5 then   -- je Gebietsstufe 1–5
        for i in 0 .. 4 loop
          if jsonb_typeof(v -> i) <> 'number' or ((v -> i)::text) !~ '^[0-9]{1,9}$' or ((v -> i)::text)::int > (lim ->> i)::int then return false; end if;
        end loop;
      else return false;
      end if;
    elsif k = 'items' then
      if jsonb_typeof(v) <> 'object' then return false; end if;
      select count(*) into n from jsonb_object_keys(v);
      if n > (g ->> 'items_arten')::int then return false; end if;
      if exists (select 1 from jsonb_each(v) e
                  where not ((g -> 'items') ? e.key) or jsonb_typeof(e.value) <> 'number' or (e.value::text) !~ '^[0-9]{1,9}$' or (e.value::text)::int < 1
                     or (e.value::text)::int > coalesce(case when p_bereich = 'tag' then (g -> 'items_tag' ->> e.key)::int end, (g -> 'items' ->> e.key)::int)) then
        return false;
      end if;
    else return false;
    end if;
  end loop;
  return true;
end $$;
-- Gutschrift für die festgeschriebene Stufe (1–5): Stufenlisten werden aufgelöst; Form wie im Client {xp, kupfer, items}.
create or replace function public.quest_belohnung_stufe(p jsonb, p_stufe int) returns jsonb language sql immutable set search_path = public, pg_temp as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'xp',     case jsonb_typeof(p -> 'xp')     when 'array' then p -> 'xp' -> (p_stufe - 1)     else p -> 'xp' end,
    'kupfer', case jsonb_typeof(p -> 'kupfer') when 'array' then p -> 'kupfer' -> (p_stufe - 1) else p -> 'kupfer' end,
    'items',  p -> 'items'));
$$;
-- Zielmengen für die Stufe (K4): basis × faktor[stufe], aufgerundet (mindestens 1); ohne faktor = basis. Mehrere Ziele auf demselben Zähler: das größte.
create or replace function public.quest_menge(p_ziele jsonb, p_stufe int) returns jsonb language sql immutable set search_path = public, pg_temp as $$
  select coalesce(jsonb_object_agg(x.typ, x.m), '{}') from (
    select z ->> 'typ' as typ,
           max(case when z ? 'faktor' then greatest(ceil((z ->> 'basis')::numeric * (z -> 'faktor' ->> (p_stufe - 1))::numeric), 1) else (z ->> 'basis')::numeric end)::bigint as m
      from jsonb_array_elements(p_ziele) z group by z ->> 'typ') x;
$$;
-- Katalog sperren und prüfen (vor der Tabellenregel): Zeilen, die die Belohnungsregel verletzen, brechen mit verständlicher Meldung ab.
-- Versionen sind unveränderlich: Abhilfe ist eine neue Version mit gültiger Belohnung (alte deaktivieren) bzw. das Entfernen einer ungenutzten Version.
lock table public.quest_defs in access exclusive mode;
do $katalog$
declare n int; l text;
begin
  select count(*), string_agg(quest_key || ' v' || version, ', ' order by quest_key, version) into n, l
    from public.quest_defs where not public.quest_belohnung_ok(bereich, belohnung);
  if n > 0 then
    raise exception 'Q3-Vorprüfung: % Katalogzeile(n) verletzen die Belohnungsregel (quest_belohnung_ok): %. Nichts geändert.', n, l;
  end if;
end $katalog$;
-- Belohnungsregel als Tabellenregel (gilt für jeden Schreibweg; Versionen sind ohnehin unveränderlich).
alter table public.quest_defs add constraint quest_defs_belohnung check (public.quest_belohnung_ok(bereich, belohnung));

-- Client-RPC: Tages- und Wochenquests der aktuellen Perioden aktivieren (F4). Liefert Stufe, Anzahl neu angelegter Zeilen und die Perioden.
create or replace function public.quest_aktivieren(p_character uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); t0 timestamptz := clock_timestamp(); t timestamptz; dt date; dw date; sl smallint; tm text; lvl smallint; zl jsonb; st smallint; n int;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  if current_setting('transaction_isolation') <> 'read committed' then raise exception 'read_committed_required' using errcode = '25000'; end if;
  if p_character is null then raise exception 'not_found' using errcode = 'PT404'; end if;
  dt := public.quest_periode_datum('tag', t0);
  dw := public.quest_periode_datum('woche', t0);
  -- 1. Rotation (global, vor jeder Charaktersperre)
  perform public.quest_rotation_sichern('tag', dt);
  perform public.quest_rotation_sichern('woche', dw);
  -- 2. Profil (key share), 3. Charakterzeile (for no key update)
  perform 1 from public.profiles where account_id = uid for key share;
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  select c.slot_number, c.character_data ->> 'test' into sl, tm from public.characters c where c.character_id = p_character and c.account_id = uid for no key update;
  if sl is null or (sl = 3 and not public.has_entitlement(uid, 'third_character_slot')) or tm = 'true' then
    raise exception 'not_found' using errcode = 'PT404';   -- fremd, unbekannt, gesperrt (Platz 3) oder Testmodus: gleiche Meldung
  end if;
  -- 4. character_confirmed (for share): Stufe und Startstand nur aus bestätigten Werten (K1)
  select f.level, f.zaehler into lvl, zl from public.character_confirmed f
   where f.character_id = p_character and exists (select 1 from public.characters c where c.character_id = f.character_id and c.account_id = uid) for share of f;
  if lvl is null then raise exception 'level_unconfirmed' using errcode = 'PT409'; end if;
  t := clock_timestamp();   -- erst NACH den Sperren (Fristen nie aus dem Transaktionsbeginn)
  st := public.quest_stufe(lvl);
  -- 5. Verfall abgelaufener Tages-/Wochenzeilen
  update public.character_quests q set status = 'verfallen'
   where q.character_id = p_character and q.status in ('aktiv', 'abschlussbereit') and q.periode_datum is not null
     and t >= public.quest_periode_start(q.periode_datum + case public.quest_bereich(q.quest_key) when 'tag' then 1 else 7 end)
     and exists (select 1 from public.characters c where c.character_id = q.character_id and c.account_id = uid);
  -- 6. Questzeilen der laufenden Perioden anlegen (nur solange die Periode nicht abgelaufen ist; bestehende Zeilen bleiben unverändert)
  insert into public.character_quests(character_id, quest_key, inst_key, version, status, periode_datum, stufe, menge_soll, start_stand, aktiviert_am)
  select c.character_id, u.k, p.praefix || to_char(p.datum, 'YYYY-MM-DD'), u.v, 'aktiv', p.datum, st, public.quest_menge(d.ziele, st),
         (select coalesce(jsonb_object_agg(z.typ, coalesce(zl -> z.typ, '0'::jsonb)), '{}') from (select distinct e ->> 'typ' as typ from jsonb_array_elements(d.ziele) e) z),
         t
    from public.characters c
    cross join (values ('tag', dt, 'd:', public.quest_periode_start(dt + 1)), ('woche', dw, 'w:', public.quest_periode_start(dw + 7))) as p(typ, datum, praefix, ende)
    join public.quest_rotation r on r.periode_typ = p.typ and r.periode_datum = p.datum
    cross join lateral unnest(r.quest_keys, r.versionen) as u(k, v)
    join public.quest_defs d on d.quest_key = u.k and d.version = u.v
   where c.character_id = p_character and c.account_id = uid and t < p.ende
  on conflict (character_id, quest_key, inst_key) do nothing;
  get diagnostics n = row_count;
  return jsonb_build_object('server_zeit', t, 'stufe', st, 'neu', n, 'tag', dt, 'woche', dw);
end $$;

-- Client-RPC: Tages-/Wochenquest abschließen. Ergebnis: {quest_status, rid, belohnung, status (der Gutschrift), gueltig_bis} bzw. {quest_status: verfallen}.
-- Ziel nicht erreicht: quest_not_ready (nichts geändert außer dem Verfall anderer Zeilen, der mit zurückgerollt wird).
create or replace function public.quest_complete(p_character uuid, p_quest_key text, p_inst_key text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); t timestamptz; sl smallint; tm text; zl jsonb; qr record; b jsonb; res jsonb;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  if current_setting('transaction_isolation') <> 'read committed' then raise exception 'read_committed_required' using errcode = '25000'; end if;
  if p_character is null or p_quest_key is null or p_inst_key is null then raise exception 'not_found' using errcode = 'PT404'; end if;
  -- 1. Profil (key share), 2. Charakterzeile (for no key update)
  perform 1 from public.profiles where account_id = uid for key share;
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  select c.slot_number, c.character_data ->> 'test' into sl, tm from public.characters c where c.character_id = p_character and c.account_id = uid for no key update;
  if sl is null or (sl = 3 and not public.has_entitlement(uid, 'third_character_slot')) or tm = 'true' then
    raise exception 'not_found' using errcode = 'PT404';
  end if;
  -- 3. character_confirmed (for share): Fortschritt nur aus bestätigten Zählern
  select f.zaehler into zl from public.character_confirmed f
   where f.character_id = p_character and exists (select 1 from public.characters c where c.character_id = f.character_id and c.account_id = uid) for share of f;
  t := clock_timestamp();   -- erst NACH den Sperren
  -- 4. Verfall abgelaufener Tages-/Wochenzeilen (auch der angefragten: Periodenprüfung)
  update public.character_quests q set status = 'verfallen'
   where q.character_id = p_character and q.status in ('aktiv', 'abschlussbereit') and q.periode_datum is not null
     and t >= public.quest_periode_start(q.periode_datum + case public.quest_bereich(q.quest_key) when 'tag' then 1 else 7 end)
     and exists (select 1 from public.characters c where c.character_id = q.character_id and c.account_id = uid);
  -- 5. Questzeile (for update)
  select q.* into qr from public.character_quests q
   where q.character_id = p_character and q.quest_key = p_quest_key and q.inst_key = p_inst_key
     and exists (select 1 from public.characters c where c.character_id = q.character_id and c.account_id = uid) for update of q;
  if not found or public.quest_bereich(qr.quest_key) not in ('tag', 'woche') then raise exception 'not_found' using errcode = 'PT404'; end if;
  if qr.status = 'verfallen' then return jsonb_build_object('quest_status', 'verfallen', 'rid', qr.quest_key || '|' || qr.inst_key); end if;
  if qr.status <> 'abgeschlossen' then
    if zl is null or exists (select 1 from jsonb_each(qr.menge_soll) m
                              where coalesce((zl ->> m.key)::numeric, 0) - coalesce((qr.start_stand ->> m.key)::numeric, 0) < (m.value #>> '{}')::numeric) then
      raise exception 'quest_not_ready' using errcode = 'PT409';
    end if;
    update public.character_quests x set status = 'abgeschlossen', abgeschlossen_am = t
     where x.character_id = p_character and x.quest_key = qr.quest_key and x.inst_key = qr.inst_key
       and exists (select 1 from public.characters c where c.character_id = x.character_id and c.account_id = uid);
  end if;
  -- 6. Gutschrift aus dem Serverkatalog (festgeschriebene Version und Stufe), genau einmal je rid
  select d.belohnung into b from public.quest_defs d where d.quest_key = qr.quest_key and d.version = qr.version;
  insert into public.quest_rewards(character_id, quest_key, inst_key, belohnung, status, angelegt_am, gueltig_bis)
  select c.character_id, qr.quest_key, qr.inst_key, public.quest_belohnung_stufe(b, qr.stufe), 'offen', t, t + interval '14 days'
    from public.characters c where c.character_id = p_character and c.account_id = uid
  on conflict (character_id, rid) do nothing;
  select jsonb_build_object('quest_status', 'abgeschlossen', 'rid', g.rid, 'belohnung', g.belohnung, 'status', g.status, 'gueltig_bis', g.gueltig_bis) into res
    from public.quest_rewards g
   where g.character_id = p_character and g.rid = qr.quest_key || '|' || qr.inst_key
     and exists (select 1 from public.characters c where c.character_id = g.character_id and c.account_id = uid);
  return res;
end $$;

-- Rechte: reine Funktionen für niemanden, die beiden RPCs nur für authenticated (wie schema.sql: revoke von public, anon, authenticated).
revoke all on function public.quest_belohnung_grenzen(), public.quest_belohnung_ok(text,jsonb), public.quest_belohnung_stufe(jsonb,int), public.quest_menge(jsonb,int),
                       public.quest_aktivieren(uuid), public.quest_complete(uuid,text,text) from public, anon, authenticated;
grant execute on function public.quest_aktivieren(uuid)            to authenticated;   -- Quest Paket 3b
grant execute on function public.quest_complete(uuid,text,text)    to authenticated;   -- Quest Paket 3b
commit;
