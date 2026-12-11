-- MIGRATION Q2 (LIVE eingespielt am 11.12.2026, docs/QUEST_LIVEGANG.md): Quest-System Paket 3a – bestätigte Werte beim Speichern (docs/QUEST_PAKET3A_BERICHT.md).
-- Nur nach ausdrücklicher Freigabe auf einem Projekt einspielen. Voraussetzungen (werden VOR jeder Änderung geprüft, sonst Abbruch ohne Änderung):
--   * Q1 eingespielt (supabase/migration_q1_quest_grundlage.sql), Q2 noch nicht;
--   * public.save_character ist die B4-Fassung (supabase/migration_b4_speichern_reihenfolge.sql; Vergleich über md5 des Funktionstexts).
--     Live ist B4 bisher NICHT eingespielt (Stand 07.12.2026): dann zuerst B4 einspielen (eigene Freigabe), danach Q2.
-- Änderungen: character_confirmed.zeit (neue Spalte, Zeitbezüge je Schlüssel, E2) mit Prüfung quest_zeit_ok; Wächter character_confirmed_guard
-- (Zeitbezüge steigen nur); Index quest_audit_zeit; neue Funktionen quest_raten, quest_level_sekunden, quest_clientwert (rein) und
-- quest_nach_speichern (intern, für keine Rolle ausführbar); save_character ruft quest_nach_speichern NACH dem Update auf (sonst B4 unverändert).
-- Keine Nutzerdaten werden verändert; bestätigte Werte entstehen erst beim nächsten Speichern eines Charakters. Rücknahme: supabase/rollback_q2_quest_bestaetigung.sql.
-- Gleichwertigkeit mit supabase/schema.sql prüft server/instance/tests/quest-sperren.mjs (QS-14, Katalogvergleich), Vorprüfung QS-15.
-- Einspielen nur mit: psql -X -v ON_ERROR_STOP=1 -f supabase/migration_q2_quest_bestaetigung.sql (ohne -1; Port 5432, nicht der Transaktions-Pooler).
-- Ohne ON_ERROR_STOP endet psql nach einem Abbruch mit Exit-Code 0, obwohl alles zurückgerollt wurde.
begin;
-- Sperren höchstens 5 s abwarten: ALTER TABLE braucht ACCESS EXCLUSIVE auf public.character_confirmed (kollidiert auch mit Lesern wie quest_state),
-- der Index SHARE auf public.quest_audit. public.characters wird nicht gesperrt. Während der Wartezeit stauen sich Zugriffe auf diese Tabellen höchstens
-- etwa 5 s je Wartevorgang auf; danach bricht die Migration ab (55P03) und wird vollständig zurückgerollt. „set local“ gilt nur für diese Transaktion (QS-15).
set local lock_timeout = '5s';
-- Vorprüfung (vor jeder Änderung): Q1 vorhanden, Q2 noch nicht, save_character = B4-Fassung.
do $pruef$
begin
  if to_regclass('public.character_confirmed') is null or to_regprocedure('public.quest_state(uuid)') is null then
    raise exception 'Q2-Vorprüfung: Q1 ist nicht eingespielt – zuerst supabase/migration_q1_quest_grundlage.sql. Nichts geändert.';
  end if;
  if exists (select 1 from pg_attribute where attrelid = 'public.character_confirmed'::regclass and attname = 'zeit' and not attisdropped)
     or to_regprocedure('public.quest_nach_speichern(uuid,jsonb)') is not null then
    raise exception 'Q2-Vorprüfung: Q2 ist bereits eingespielt. Nichts geändert.';
  end if;
  if (select md5(prosrc) from pg_proc where oid = to_regprocedure('public.save_character(uuid,integer,jsonb)')) is distinct from 'c8d0c1d97af9dabd7166819e9a78faaf' then
    raise exception 'Q2-Vorprüfung: public.save_character ist nicht die B4-Fassung – B4 zuerst einspielen (supabase/migration_b4_speichern_reihenfolge.sql). Nichts geändert.';
  end if;
end $pruef$;

-- Paket 3a (E2): Zeitbezug je Schlüssel = Unix-Zeit in Sekunden (höchstens 6 Nachkommastellen), Schlüssel wie im Zählerregister oder 'level'.
create or replace function public.quest_zeit_ok(p jsonb) returns boolean language sql immutable set search_path = public, pg_temp as $$
  select p is not null and jsonb_typeof(p) = 'object'
     and not exists (select 1 from jsonb_each(p) e where e.key !~ '^[a-z0-9_.]{1,60}$' or jsonb_typeof(e.value) <> 'number'
                       or (e.value::text) !~ '^[0-9]{1,12}(\.[0-9]{1,6})?$');
$$;
alter table public.character_confirmed add column zeit jsonb not null default '{}' check (public.quest_zeit_ok(zeit));
create index quest_audit_zeit on public.quest_audit (character_id, at);   -- Paket 3a: Drosselung der Rückstandsmeldungen (letzte Stunde je Charakter)

-- Bestätigte Werte: Level, Zähler (je Schlüssel), Zeitbezüge (je Schlüssel, Paket 3a) und Story-Abschlüsse steigen nur; Löschen nur mit dem Charakter (Kaskade).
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
     or exists (select 1 from jsonb_each(old.zeit) o where coalesce((new.zeit ->> o.key)::numeric, -1) < (o.value::text)::numeric)
     or not (new.story_done @> old.story_done) then
    raise exception 'confirmed_only_increases' using errcode = '42501';
  end if;
  return new;
end $$;

------------------------------------------------------------------------------------------------
-- Quests – Paket 3a: bestätigte Werte (Q2; Entscheidungen F1–F6, E1–E3, docs/QUEST_PAKET3A_BERICHT.md)
--  * Positivliste und Raten sind Code (immutable Funktion quest_raten), keine Tabelle: Änderungen nur per Migration mit Prüfung,
--    kein Betriebsweg (service_role, Dashboard) kann die Grenzen still lockern, keine weiteren Rechte/Policies nötig.
--  * Token-Bucket (GCRA) je Schlüssel k mit Rate R je Stunde: t_eff = max(t_k, jetzt - 12 h) (Puffer: höchstens R·12 h angespart);
--    Budget = R·(jetzt - t_eff); Übernahme = min(Client - bestätigt, floor(Budget)); t_k := t_eff + Übernahme/R. Häufiges Speichern bringt
--    nichts zusätzlich (Budget hängt nur an der Zeit), ehrliches Spiel unterhalb der Rate wird nicht gebremst, nicht Übernommenes bleibt für später.
--  * Zeit ausschließlich clock_timestamp() NACH der Sperre von character_confirmed (Charakterzeile ist schon gesperrt).
------------------------------------------------------------------------------------------------
-- Positivliste mit Rate je Stunde (rw-gamedesign; walk in Metern, E3). Nicht genannte Schlüssel (z. B. Ausrüstungs-IDs mit '|') werden nie übernommen.
create or replace function public.quest_raten() returns jsonb language sql immutable set search_path = public, pg_temp as $$
  select '{"kills":150,"kt.normal":150,"kt.rare":40,"kt.elite":15,"kt.boss":6,"kt.area":4,
           "nodes.stock":300,"nodes.stein":300,"nodes.ranke":300,"nodes.kraut":300,"nodes.baum":300,"nodes.erz":300,
           "col.stock":1500,"col.stein":1500,"col.ranke":1500,"col.holz":1500,"col.kraut":1500,"col.eisenerz":1500,"col.fell":1500,"col.kaefer":1500,
           "col.hauer":1500,"col.gift":1500,"col.knochen":1500,"col.haut":1500,"col.geist":1500,"col.horn":1500,"col.feder":1500,
           "col.silberfell":200,"col.kristall":200,"col.nachtfeder":200,"col.alphafell":200,"col.steinherz":200,"col.tyrannenzahn":200,
           "col.moorperle":200,"col.drachenschuppe":200,"col.gebietsherz":200,"col.trank":200,
           "crafted.axt":300,"crafted.spitzhacke":300,"crafted.trank":300,"crafted.rune0":300,"crafted.rune1":300,
           "walk":25000}'::jsonb;
$$;
-- Level-Bucket (F2): Sekunden für den Schritt L -> L+1 = L·40 XP / XPH(Gebietsstufe von L) Stunden; XPH 9000/16000/25000/37000/40000 je Stufe 1–5
-- (Stufengrenzen BAND_LO wie quest_stufe, XP je Level wie index.html: S.lv*40). Ab Level 50 (LV_CAP) kein weiterer Schritt (null).
create or replace function public.quest_level_sekunden(p_level int) returns numeric language sql immutable set search_path = public, pg_temp as $$
  select case when p_level between 1 and 49 then
    p_level * 40 * 3600.0 / case public.quest_stufe(p_level) when 1 then 9000 when 2 then 16000 when 3 then 25000 when 4 then 37000 else 40000 end end;
$$;
-- Gültiger Clientwert eines Positivlisten-Schlüssels aus p_data.stats (Pfad = Schlüssel an '.' getrennt, z. B. col.stock -> stats.col.stock):
-- nur JSON-Zahlen >= 0, ganzzahlig (walk: abgerundet, Meter als Kommazahl im Client), höchstens 12 Stellen. Sonst null (= verworfen). Wirft nie.
create or replace function public.quest_clientwert(p_data jsonb, p_key text) returns numeric language plpgsql immutable set search_path = public, pg_temp as $$
declare v jsonb; n numeric;
begin
  if p_data is null or jsonb_typeof(p_data) <> 'object' or jsonb_typeof(p_data->'stats') is distinct from 'object' then return null; end if;
  v := (p_data->'stats') #> string_to_array(p_key, '.');
  if v is null or jsonb_typeof(v) <> 'number' then return null; end if;
  n := (v #>> '{}')::numeric;
  if n < 0 or (p_key <> 'walk' and n <> floor(n)) or n >= 1000000000000 then return null; end if;
  return floor(n);
end $$;

-- Pflege nach dem Speichern (nur intern, für keine Rolle ausführbar). Aufruf ausschließlich aus save_character NACH dem erfolgreichen Update:
-- Profil (key share) und Charakterzeile (for update) sind gehalten; hier folgen character_confirmed (for update) -> quest_audit (nur einfügen)
-- -> quest_rewards (Quest-Sperrfolge, keine Beratungssperre). Identität nur aus auth.uid() (eigener Charakter), nie aus Parametern.
-- Testmodus (p_data.test = true): keine Übernahme, Zeitbezüge bleiben stehen. Unplausible Werte werden gekürzt (verzögert), nie abgelehnt (F3).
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

-- Speichern mit Versionsprüfung (verhindert Überschreiben durch ein zweites Gerät, fremde Charaktere und ungültige Daten).
-- Sperrreihenfolge (B-4, Pr-Torregel wie docs/B2_PRUEFBERICHT.md Abschnitt 1): save_character und move_character nehmen die eigene Profilzeile (for key share)
-- als ALLERERSTE Sperre, danach die Charakterzeile (for update). delete_account sperrt das Profil zuerst (for update) und erreicht die Charakterzeile erst in der
-- Kaskade; beide warten damit am Profil aufeinander statt sich zu verklemmen (vorher: Charakterzeile -> Profil per Fremdschlüssel der Sicherung/des Protokolls).
-- Quest Paket 3a (Q2): NACH dem erfolgreichen Update (Profil und Charakterzeile gehalten) pflegt quest_nach_speichern die bestätigten Werte und Gutschriftfristen; sonst wie B4.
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
  perform public.quest_nach_speichern(p_id, d);   -- Quest Paket 3a: bestätigte Werte und Gutschriftfristen (nach dem Update, Sperren gehalten)
  return v;
end $$;

revoke all on function public.quest_zeit_ok(jsonb) from public, anon, authenticated;
revoke all on function public.quest_raten() from public, anon, authenticated;
revoke all on function public.quest_level_sekunden(int) from public, anon, authenticated;
revoke all on function public.quest_clientwert(jsonb,text) from public, anon, authenticated;
revoke all on function public.quest_nach_speichern(uuid,jsonb) from public, anon, authenticated, service_role;   -- nur intern (aus save_character)
commit;
