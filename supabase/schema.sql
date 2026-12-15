-- Ruinwalk – Supabase/Postgres-Schema (Phase 1, überarbeitet)
-- Prinzipien:
--  * Der Server ist maßgeblich. Clients (Rollen anon/authenticated) bekommen KEINE Tabellenschreibrechte.
--  * Schreiben geschieht ausschließlich über SECURITY-DEFINER-Funktionen, die auth.uid() selbst prüfen,
--    mit festem search_path und ohne EXECUTE für PUBLIC.
--  * Row Level Security ist überall aktiv, zusätzlich sind die Tabellenrechte explizit eingeschränkt (zwei Schichten).
-- Test: supabase/tests/run.sh (echtes PostgreSQL mit Supabase-Attrappe).
-- Fehlercodes: Eigene Fehler nutzen PostgREST-Statuscodes (SQLSTATE 'PT409' = HTTP 409 usw.); der Client wertet die Meldung aus
-- (version_conflict, slot_occupied, slot_locked, character_locked, email_not_verified, not_found, invalid_*).

------------------------------------------------------------------------------------------------
-- Tabellen
------------------------------------------------------------------------------------------------
-- Accounts: Login/Passwort/E-Mail-Verifizierung liegen in Supabase Auth (auth.users). Hier nur das Spielerprofil.
create table public.profiles (
  account_id  uuid primary key references auth.users(id) on delete cascade,
  username    text not null,
  created_at  timestamptz not null default now(),
  last_login  timestamptz,
  constraint username_format check (username ~ '^[A-Za-z0-9_]{3,20}$')
);
create unique index profiles_username_ci on public.profiles (lower(username));

create table public.account_entitlements (
  entitlement_id    uuid primary key default gen_random_uuid(),
  account_id        uuid not null references public.profiles(account_id) on delete cascade,
  entitlement_type  text not null check (entitlement_type in ('third_character_slot')),
  status            text not null check (status in ('pending','active','refunded','failed')),
  granted_at        timestamptz,
  payment_reference text,
  unique (account_id, entitlement_type)
);

create table public.payment_events (
  provider_event_id text primary key,                 -- idempotent: doppelte Webhooks werden abgewiesen
  account_id        uuid references public.profiles(account_id) on delete set null,   -- Konto löschen löst die Zahlung vom Konto (Aufbewahrung ohne Personenbezug), blockiert nie
  kind              text not null check (kind in ('paid','refunded','failed')),
  payload           jsonb not null,
  processed_at      timestamptz not null default now()
);

create index payment_events_account on public.payment_events (account_id);          -- Fremdschlüssel-Index (Advisor)

create table public.characters (
  character_id    uuid primary key default gen_random_uuid(),
  account_id      uuid not null references public.profiles(account_id) on delete cascade,
  slot_number     smallint not null check (slot_number between 1 and 3),
  character_name  text not null check (char_length(character_name) between 1 and 16),
  character_class text not null default 'wanderer' check (character_class ~ '^[a-z_]{1,30}$'),
  level           int  not null default 1 check (level between 1 and 50),
  character_data  jsonb not null check (jsonb_typeof(character_data) = 'object' and pg_column_size(character_data) < 1000000),
  version         int  not null default 1,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  last_played     timestamptz,
  unique (account_id, slot_number)
);

-- Rollende Sicherung. Bewusst OHNE Fremdschlüssel auf den Charakter, damit Sicherungen nach dem Löschen eines
-- Charakters für eine spätere Wiederherstellungsfunktion erhalten bleiben. Sie hängen am Account.
create table public.character_backups (
  backup_id      bigserial primary key,
  character_id   uuid not null,
  account_id     uuid not null references public.profiles(account_id) on delete cascade,   -- Konto löschen entfernt auch die Sicherungen (Datenschutz)
  version        int  not null,
  reason         text not null check (reason in ('update','delete')),
  character_data jsonb not null,
  saved_at       timestamptz not null default now()
);
create index character_backups_char on public.character_backups (character_id, backup_id desc);
create index character_backups_account on public.character_backups (account_id);   -- Fremdschlüssel-Index (Konto löschen, Advisor)

create table public.audit_log (
  id bigserial primary key,
  account_id   uuid references public.profiles(account_id) on delete cascade,   -- Konto löschen entfernt auch das Protokoll des Kontos
  character_id uuid,
  action       text not null,
  detail       jsonb,
  at           timestamptz not null default now()
);

------------------------------------------------------------------------------------------------
-- Hilfsfunktionen (intern, nicht für Clients aufrufbar)
------------------------------------------------------------------------------------------------
create or replace function public.has_entitlement(p_account uuid, p_type text) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.account_entitlements
                 where account_id = p_account and entitlement_type = p_type and status = 'active');
$$;

-- Spielen/Speichern erst nach bestätigter E-Mail-Adresse (verhindert Namens-/Platzbelegung mit Wegwerf-Registrierungen).
create or replace function public.is_verified(p_account uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from auth.users where id = p_account and email_confirmed_at is not null);
$$;

------------------------------------------------------------------------------------------------
-- Trigger
------------------------------------------------------------------------------------------------
-- Profil automatisch nach der Registrierung. Der Benutzername kommt aus den Registrierungsdaten (options.data.username).
-- Fehlt er oder ist er ungültig/vergeben, scheitert die Registrierung vollständig (kein Konto ohne Profil).
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare u text := new.raw_user_meta_data ->> 'username';
begin
  if u is null or u !~ '^[A-Za-z0-9_]{3,20}$' then
    raise exception 'invalid_username' using errcode = '22023';
  end if;
  insert into public.profiles(account_id, username) values (new.id, u);   -- unique_violation bei vergebenem Namen
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();
-- Spätere Änderungen an raw_user_meta_data (der Nutzer kann sie selbst ändern) beeinflussen das Profil bewusst NICHT.

-- Benutzername ist für Clients unveränderlich (zusätzlich zum fehlenden UPDATE-Recht).
create or replace function public.guard_profile() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.account_id <> old.account_id then raise exception 'immutable' using errcode = '42501'; end if;
  if new.username <> old.username and coalesce(auth.jwt() ->> 'role','') in ('anon','authenticated') then
    raise exception 'username_immutable' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger profiles_guard before update on public.profiles for each row execute function public.guard_profile();

-- Platz 3 nur mit aktiver Berechtigung; Identität eines Charakters ist unveränderlich. Gilt für JEDEN Schreibweg.
create or replace function public.guard_character() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.slot_number = 3 and tg_op = 'INSERT' and not public.has_entitlement(new.account_id, 'third_character_slot') then
    raise exception 'slot_locked' using errcode = 'PT403';
  end if;
  if tg_op = 'UPDATE' then
    if new.character_id <> old.character_id or new.account_id <> old.account_id or new.created_at <> old.created_at then
      raise exception 'immutable' using errcode = '42501';
    end if;
    -- Der Platz ändert sich nur über move_character (Platz 3 -> freier kostenloser Platz), nie sonst.
    if new.slot_number <> old.slot_number and not (coalesce(current_setting('ruinwalk.allow_move', true), '') = '1'
                                                   and old.slot_number = 3 and new.slot_number in (1, 2)) then
      raise exception 'immutable' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;
create trigger characters_guard before insert or update on public.characters for each row execute function public.guard_character();

-- Sicherung vor jeder Änderung der Daten und vor dem Löschen; je Charakter bleiben die letzten 10 Update-Sicherungen.
-- Ausdünnung (S1): Bei Änderungen entsteht nur dann eine neue Sicherung, wenn die letzte Update-Sicherung älter als 10 Minuten ist
-- (häufiges Cloud-Speichern deckt so mindestens ~100 Minuten Verlauf ab). Löschen wird immer gesichert.
create or replace function public.backup_character() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  -- läuft das Löschen als Kaskade eines Kontos, existiert das Profil nicht mehr: dann keine neue Sicherung
  if tg_op = 'DELETE' and not exists (select 1 from public.profiles where account_id = old.account_id) then return old; end if;
  if tg_op = 'UPDATE' and exists (select 1 from public.character_backups
        where character_id = old.character_id and reason = 'update' and saved_at > now() - interval '10 minutes') then return new; end if;
  insert into public.character_backups(character_id, account_id, version, reason, character_data)
  values (old.character_id, old.account_id, old.version, case tg_op when 'DELETE' then 'delete' else 'update' end, old.character_data);
  delete from public.character_backups
   where character_id = old.character_id and reason = 'update'
     and backup_id not in (select backup_id from public.character_backups
                           where character_id = old.character_id and reason = 'update' order by backup_id desc limit 10);
  if tg_op = 'DELETE' then return old; end if;
  return new;
end $$;
create trigger characters_backup_upd before update of character_data on public.characters for each row execute function public.backup_character();
create trigger characters_backup_del before delete on public.characters for each row execute function public.backup_character();

-- Berechtigungsänderungen (Kauf, Rückerstattung) protokollieren.
create or replace function public.audit_entitlement() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  insert into public.audit_log(account_id, action, detail)
  values (new.account_id, 'entitlement_'||lower(tg_op), jsonb_build_object('type', new.entitlement_type, 'status', new.status, 'ref', new.payment_reference));
  return new;
end $$;
create trigger entitlements_audit after insert or update on public.account_entitlements for each row execute function public.audit_entitlement();

------------------------------------------------------------------------------------------------
-- Client-Funktionen (SECURITY DEFINER, prüfen auth.uid() selbst)
------------------------------------------------------------------------------------------------
create or replace function public.username_available(p_name text) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_name ~ '^[A-Za-z0-9_]{3,20}$' and not exists (select 1 from public.profiles where lower(username) = lower(p_name));
$$;

create or replace function public.touch_login() returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if auth.uid() is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  update public.profiles set last_login = now() where account_id = auth.uid();
  perform public.purge_account_backups(auth.uid());   -- abgelaufene Sicherungen gelöschter Charaktere (30 Tage)
end $$;

-- Aufbewahrung gelöschter Charaktere: 30 Tage. Danach werden ALLE Sicherungen eines nicht mehr vorhandenen Charakters entfernt
-- (Maßstab: die jüngste Sicherung des Charakters, also der Zeitpunkt des Löschens). Sicherungen vorhandener Charaktere bleiben (max. 10).
create or replace function public.purge_account_backups(p_account uuid) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  delete from public.character_backups b
   where b.account_id = p_account
     and not exists (select 1 from public.characters c where c.character_id = b.character_id)
     and (select max(b2.saved_at) from public.character_backups b2 where b2.character_id = b.character_id) < now() - interval '30 days';
end $$;
-- Für alle Konten (nur service_role, z. B. geplanter Job); gibt die Zahl entfernter Sicherungen zurück.
create or replace function public.purge_expired_backups() returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare n bigint;
begin
  delete from public.character_backups b
   where not exists (select 1 from public.characters c where c.character_id = b.character_id)
     and (select max(b2.saved_at) from public.character_backups b2 where b2.character_id = b.character_id) < now() - interval '30 days';
  get diagnostics n = row_count;
  return n;
end $$;

-- Konto endgültig löschen (durch den Nutzer selbst). Alles in EINER Transaktion: ein Fehler macht alles rückgängig.
-- Voraussetzungen, alle serverseitig geprüft: angemeldet, Sitzung höchstens 2 Minuten alt und per Passwort angelegt (auth.sessions + auth.mfa_amr_claims
-- über die session_id im JWT, gehört dem Konto), Benutzername als Bestätigung. Es wird immer nur das eigene Konto (auth.uid()) gelöscht.
create or replace function public.delete_account(p_confirm text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); sid uuid; sess_at timestamptz; uname text;
begin
  if uid is null or coalesce(auth.jwt() ->> 'role','') <> 'authenticated' then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  select username into uname from public.profiles where account_id = uid for update;   -- sperrt das Profil: parallele Speichervorgänge warten und scheitern danach
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  begin sid := (auth.jwt() ->> 'session_id')::uuid; exception when others then sid := null; end;
  -- Echte erneute Passwortanmeldung: die Sitzung ist höchstens 2 Minuten alt UND wurde per Passwort angelegt (nicht per E-Mail-Link/OTP/Wiederherstellung).
  -- Die Passwortprüfung selbst übernimmt Supabase Auth (mit eigener Ratenbegrenzung); der Client meldet sich direkt vor dem Aufruf neu an.
  select s.created_at into sess_at from auth.sessions s
   where s.id = sid and s.user_id = uid
     and exists (select 1 from auth.mfa_amr_claims m where m.session_id = s.id and m.authentication_method = 'password' and m.created_at >= now() - interval '2 minutes');
  if sess_at is null or sess_at < now() - interval '2 minutes' then raise exception 'reauth_required' using errcode = 'PT403'; end if;
  if p_confirm is null or lower(btrim(p_confirm)) <> lower(uname) then raise exception 'confirm_mismatch' using errcode = '22023'; end if;
  -- Zahlungsereignisse bleiben ohne Kontobezug und ohne persönliche Felder erhalten (Aufbewahrung wird später rechtlich festgelegt)
  update public.payment_events
     set account_id = null,
         payload = jsonb_strip_nulls(jsonb_build_object('redacted', true, 'amount', payload -> 'amount', 'currency', payload -> 'currency'))
   where account_id = uid;
  -- Protokoll: nach Konto und nach allen Charakteren des Kontos (auch bereits gelöschten, bekannt aus den Sicherungen)
  delete from public.audit_log
   where account_id = uid
      or character_id in (select character_id from public.characters where account_id = uid
                          union select character_id from public.character_backups where account_id = uid);
  -- Konto löschen: Kaskade über Profil, Charaktere, Sicherungen, Berechtigungen, Sitzungen, Token. Die Kaskade legt keine neuen Sicherungen an.
  delete from auth.users where id = uid;
end $$;

-- Klasse und Level werden aus den Daten abgeleitet (nie vom Client getrennt übergeben) und begrenzt.
create or replace function public.safe_class(d jsonb) returns text language sql immutable set search_path = public, pg_temp as $$
  select case when d->>'cls' ~ '^[a-z_]{1,30}$' then d->>'cls' else 'wanderer' end;
$$;
create or replace function public.safe_level(d jsonb) returns int language sql immutable set search_path = public, pg_temp as $$
  select case when d->>'lv' ~ '^[0-9]{1,9}$' then least(greatest((d->>'lv')::int, 1), 50) else 1 end;
$$;

-- Charakter anlegen. Der Client kann weder ID, Version, Zeitstempel noch Platzregeln beeinflussen.
create or replace function public.create_character(p_slot int, p_name text, p_data jsonb default '{}'::jsonb)
returns table(character_id uuid, version int)
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); nm text := btrim(coalesce(p_name,'')); cid uuid := gen_random_uuid(); d jsonb;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  if not public.is_verified(uid) then raise exception 'email_not_verified' using errcode = 'PT403'; end if;
  if p_slot is null or p_slot not between 1 and 3 then raise exception 'invalid_slot' using errcode = '22023'; end if;
  if nm = '' or char_length(nm) > 16 or nm ~ '[<>&"''`[:cntrl:]]' then raise exception 'invalid_name' using errcode = '22023'; end if;
  if p_data is null or jsonb_typeof(p_data) <> 'object' then raise exception 'invalid_data' using errcode = '22023'; end if;
  d := jsonb_set(jsonb_set(p_data, '{cid}', to_jsonb(cid::text)), '{name}', to_jsonb(nm));
  insert into public.characters(character_id, account_id, slot_number, character_name, character_class, level, character_data)
  values (cid, uid, p_slot, nm, public.safe_class(d), public.safe_level(d), d);   -- Platzsperre/Eindeutigkeit: Trigger bzw. unique
  insert into public.audit_log(account_id, character_id, action) values (uid, cid, 'character_created');
  return query select cid, 1;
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

-- Übersicht für die Charakterauswahl: alle eigenen Charaktere, gesperrte ohne Spielstand.
create or replace function public.list_characters()
returns table(character_id uuid, slot_number smallint, character_name text, character_class text, level int, version int, last_played timestamptz, locked boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); ent boolean;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  ent := public.has_entitlement(uid, 'third_character_slot');
  return query select c.character_id, c.slot_number, c.character_name, c.character_class, c.level, c.version, c.last_played,
                      (c.slot_number = 3 and not ent)
                 from public.characters c where c.account_id = uid order by c.slot_number;
end $$;

-- Gesperrten Charakter von Platz 3 auf einen freien kostenlosen Platz (1 oder 2) verschieben. Löscht nie etwas:
-- ist der Zielplatz belegt, scheitert die Funktion mit slot_occupied und alles bleibt unverändert.
create or replace function public.move_character(p_id uuid, p_target int) returns int
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid(); cur smallint; v int;
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  if not public.is_verified(uid) then raise exception 'email_not_verified' using errcode = 'PT403'; end if;
  if p_target is null or p_target not in (1, 2) then raise exception 'invalid_slot' using errcode = '22023'; end if;
  perform 1 from public.profiles where account_id = uid for key share;   -- B-4: Profilsperre ZUERST (Pr-Torregel, wie delete_character)
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  select slot_number into cur from public.characters where character_id = p_id and account_id = uid for update;
  if cur is null then raise exception 'not_found' using errcode = 'PT404'; end if;
  if cur <> 3 then raise exception 'move_not_allowed' using errcode = '22023'; end if;
  perform set_config('ruinwalk.allow_move', '1', true);
  begin
    update public.characters set slot_number = p_target, version = version + 1, updated_at = now()
     where character_id = p_id and account_id = uid returning version into v;
  exception when unique_violation then
    perform set_config('ruinwalk.allow_move', '', true);
    raise exception 'slot_occupied' using errcode = 'PT409';
  end;
  perform set_config('ruinwalk.allow_move', '', true);
  insert into public.audit_log(account_id, character_id, action, detail) values (uid, p_id, 'character_moved', jsonb_build_object('from', 3, 'to', p_target));
  return v;
end $$;

-- Sperrreihenfolge (B-2/B-3/B-5, Pr-Torregel wie docs/B2_PRUEFBERICHT.md Abschnitt 1): Pr = Profilzeile, A = Beratungssperre je Charakter, I = Instanz, C = Charakterzeile.
-- Wer A -> C nimmt (delete_account, Admin-Löschung: Kaskade nach rwi.on_profile_deleting), hält vorher Pr exklusiv. Wer C -> A nimmt (delete_character, direktes
-- DELETE), hält vorher Pr(key share) als ALLERERSTE Sperre (delete_character) bzw. kein Pr (direktes DELETE). group_join/create_group nehmen A -> I ohne Zeilensperre
-- auf characters. Hier daher: Pr (for key share) -> eigene Zeile C (for update, prüft zugleich das Eigentum) -> A -> Löschen -> I (Trigger).
-- DIE PROFILSPERRE MUSS DIE ERSTE SPERRE BLEIBEN (sonst Verklemmung mit delete_account/Admin-Löschung, Mutationsprobe 40P01). C vor A entspricht dem direkten DELETE (B-5).
-- Schlüssel identisch in public und rwi: hashtextextended('rwi.char:' || lower(<id>), 0). Fremde oder fehlende IDs: keine Sperre (Zeile wird nicht gefunden).
-- Nur unter READ COMMITTED korrekt (neuer Stand je Anweisung).
create or replace function public.delete_character(p_id uuid) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare uid uuid := auth.uid();
begin
  if uid is null then raise exception 'not_authenticated' using errcode = 'PT401'; end if;
  if current_setting('transaction_isolation') <> 'read committed' then raise exception 'read_committed_required' using errcode = '25000'; end if;
  perform 1 from public.profiles where account_id = uid for key share;
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  perform 1 from public.characters where character_id = p_id and account_id = uid for update;   -- Eigentum + Zeilensperre C vor A (B-5)
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  perform pg_advisory_xact_lock(hashtextextended('rwi.char:' || lower(p_id::text), 0));
  delete from public.characters where character_id = p_id and account_id = uid;
  if not found then raise exception 'not_found' using errcode = 'PT404'; end if;
  insert into public.audit_log(account_id, character_id, action) values (uid, p_id, 'character_deleted');
  perform public.purge_account_backups(uid);
end $$;

------------------------------------------------------------------------------------------------
-- Quests – Paket 2 (Server-Grundgerüst). Entscheidungen K1–K4 (Pascal, 23.11.2026), Bericht docs/QUEST_PAKET2_BERICHT.md.
--  * Schlüssel: quest_key mit Bereichspräfix (st, pr, nb, tg, wo, ev), Instanzschlüssel inst_key, Belohnungs-ID rid = quest_key || '|' || inst_key.
--  * Perioden: Berliner Ortszeit (Europe/Berlin, mit Sommerzeit), Wechsel täglich um 09:00, Woche ab Montag 09:00.
--  * Rotation (K3, abschließend 23.11.2026): je Periode 3 verschiedene Quests, gewichtet und deterministisch aus dem Periodenschlüssel; zuerst aus
--    Vorlagen, die nicht in der unmittelbar vorherigen Periode vorkamen, reicht das nicht, gewichtet aus deren Quests aufgefüllt; bei weniger als
--    3 aktiven Vorlagen nur die verfügbaren (ohne Duplikate); einmal gespeichert, danach unveränderlich und für alle gleich.
--  * K1/K2: Tages-/Wochenaktivierung erst ab Paket 3b (quest_aktivieren, siehe unten). Die Queststufe kommt ausschließlich aus dem serverseitig
--    bestätigten Level (character_confirmed.level); ohne bestätigtes Level keine Aktivierung.
--  * Paket 3a (Q2, docs/QUEST_PAKET3A_BERICHT.md): character_confirmed ist der anerkannte Stand (F1). save_character pflegt ihn über
--    quest_nach_speichern: Positivliste mit Ratenbegrenzung je Schlüssel (Token-Bucket, 12-h-Puffer), Level nur mit Ratenbegrenzung ab Level 1 (F2),
--    unplausible Werte werden gekürzt (= verzögert) und gedrosselt protokolliert, Speichern gelingt immer (F3). Einmaliger Startstand beim Anlegen der
--    Zeile aus dem gültigen Clientwert (E1), Zeitbezug je Schlüssel in character_confirmed.zeit (E2). Testmodus (test = true): nichts übernommen.
--  * K4: Mengenfaktor je Questdefinition (ziele[].faktor = genau 5 positive Zahlen für die Gebietsstufen 1–5; ohne faktor keine Skalierung).
--  * Sperrfolge aller Quest-RPCs: Rotation (eigene Anweisung, vor jeder Charaktersperre) -> Profil (for key share) -> Charakterzeile
--    -> character_confirmed -> character_quests -> quest_rewards. Die Löschkaskade (Profil -> Charakter -> Questzeilen) folgt derselben Reihenfolge.
--  * Questzeilen und Gutschriften werden nie gelöscht (nur die Kaskade beim Löschen des Charakters bzw. Kontos entfernt sie, Datenschutz).
------------------------------------------------------------------------------------------------
-- Prüffunktionen für Tabellenregeln (rein, ohne Tabellenzugriff)
create or replace function public.quest_bereich(p_key text) returns text language sql immutable set search_path = public, pg_temp as $$
  select case split_part(p_key, ':', 1) when 'st' then 'story' when 'pr' then 'pruefung' when 'nb' then 'neben'
                                       when 'tg' then 'tag' when 'wo' then 'woche' when 'ev' then 'event' end;
$$;
-- ziele: nicht leeres Array von Objekten {typ, basis, faktor?}; typ = Zählerschlüssel-Format, basis = ganze Zahl >= 1,
-- faktor (K4, optional) = genau 5 Zahlen > 0 (Gebietsstufe 1..5). Weitere Felder (z. B. ziel/text) sind erlaubt.
create or replace function public.quest_ziele_ok(p jsonb) returns boolean language plpgsql immutable set search_path = public, pg_temp as $$
declare z jsonb; f jsonb;
begin
  if p is null or jsonb_typeof(p) <> 'array' or jsonb_array_length(p) = 0 or jsonb_array_length(p) > 10 then return false; end if;
  for z in select value from jsonb_array_elements(p) loop
    if jsonb_typeof(z) <> 'object' then return false; end if;
    if coalesce(z->>'typ', '') !~ '^[a-z0-9_.]{1,60}$' then return false; end if;
    if jsonb_typeof(z->'basis') is distinct from 'number' or (z->>'basis') !~ '^[0-9]{1,9}$' or (z->>'basis')::int < 1 then return false; end if;
    if z ? 'faktor' then
      if jsonb_typeof(z->'faktor') <> 'array' or jsonb_array_length(z->'faktor') <> 5 then return false; end if;
      for f in select value from jsonb_array_elements(z->'faktor') loop
        if jsonb_typeof(f) <> 'number' or (f::text)::numeric <= 0 or (f::text)::numeric > 1000 then return false; end if;
      end loop;
    end if;
  end loop;
  return true;
end $$;
-- inst_key passend zum Bereich der Quest (Plan Abschnitt 1); Datumsangaben müssen gültig sein, Wochen beginnen am Montag.
create or replace function public.quest_inst_ok(p_key text, p_inst text) returns boolean language plpgsql immutable set search_path = public, pg_temp as $$
declare d date;
begin
  case public.quest_bereich(p_key)
    when 'story', 'pruefung' then return p_inst = 'einmalig';
    when 'neben' then return p_inst ~ '^n:[0-9]{1,12}:-?[0-9]{1,9}:-?[0-9]{1,9}$';
    when 'event' then return p_inst = 'e:' || split_part(p_key, ':', 2);
    when 'tag', 'woche' then
      if p_inst !~ ('^' || case public.quest_bereich(p_key) when 'tag' then 'd' else 'w' end || ':[0-9]{4}-[0-9]{2}-[0-9]{2}$') then return false; end if;
      begin d := make_date(substr(p_inst, 3, 4)::int, substr(p_inst, 8, 2)::int, substr(p_inst, 11, 2)::int);   -- z. B. 2026-02-30 ist ungültig
      exception when others then return false; end;
      return public.quest_bereich(p_key) = 'tag' or extract(isodow from d) = 1;
    else return false;
  end case;
end $$;
-- Periodendatum zum Instanzschlüssel (nur Tag/Woche, sonst null)
create or replace function public.quest_inst_datum(p_inst text) returns date language plpgsql immutable set search_path = public, pg_temp as $$
begin
  if p_inst !~ '^[dw]:[0-9]{4}-[0-9]{2}-[0-9]{2}$' then return null; end if;
  return make_date(substr(p_inst, 3, 4)::int, substr(p_inst, 8, 2)::int, substr(p_inst, 11, 2)::int);
exception when others then return null;   -- ungültiges Datum: quest_inst_ok lehnt den Instanzschlüssel ab
end $$;
create or replace function public.quest_zaehler_ok(p jsonb) returns boolean language sql immutable set search_path = public, pg_temp as $$
  select p is not null and jsonb_typeof(p) = 'object'
     and not exists (select 1 from jsonb_each(p) e where e.key !~ '^[a-z0-9_.]{1,60}$' or jsonb_typeof(e.value) <> 'number'
                       or (e.value::text) !~ '^[0-9]{1,12}$');
$$;
-- Paket 3a (E2): Zeitbezug je Schlüssel = Unix-Zeit in Sekunden (höchstens 6 Nachkommastellen), Schlüssel wie im Zählerregister oder 'level'.
create or replace function public.quest_zeit_ok(p jsonb) returns boolean language sql immutable set search_path = public, pg_temp as $$
  select p is not null and jsonb_typeof(p) = 'object'
     and not exists (select 1 from jsonb_each(p) e where e.key !~ '^[a-z0-9_.]{1,60}$' or jsonb_typeof(e.value) <> 'number'
                       or (e.value::text) !~ '^[0-9]{1,12}(\.[0-9]{1,6})?$');
$$;

-- Berliner Perioden (Wechsel 09:00 Ortszeit, Woche ab Montag). Rechnung in Ortszeit, daher korrekt bei Sommer-/Winterzeit (Tage mit 23/25 Stunden).
-- Unabhängig von der Sitzungszeitzone (TimeZone), weil ausdrücklich in Europe/Berlin umgerechnet wird.
create or replace function public.quest_periode_datum(p_typ text, p_t timestamptz) returns date language plpgsql stable set search_path = public, pg_temp as $$
declare d date := ((p_t at time zone 'Europe/Berlin') - interval '9 hours')::date;
begin
  if p_t is null then raise exception 'invalid_time' using errcode = '22023'; end if;
  if p_typ = 'tag' then return d; end if;
  if p_typ = 'woche' then return d - (extract(isodow from d)::int - 1); end if;
  raise exception 'invalid_periode' using errcode = '22023';
end $$;
-- Beginn einer Periode als Zeitpunkt (09:00 Berliner Ortszeit am Periodendatum); das Ende ist der Beginn der nächsten Periode.
create or replace function public.quest_periode_start(p_datum date) returns timestamptz language sql stable set search_path = public, pg_temp as $$
  select (p_datum + time '09:00') at time zone 'Europe/Berlin';
$$;
-- Gebietsstufe aus dem BESTÄTIGTEN Level (K1). Level-Grenzen wie BAND_LO im Client (index.html): 1, 8, 16, 26, 38. Ohne Level: null.
create or replace function public.quest_stufe(p_level int) returns smallint language sql immutable set search_path = public, pg_temp as $$
  select case when p_level is null then null when p_level >= 38 then 5 when p_level >= 26 then 4 when p_level >= 16 then 3 when p_level >= 8 then 2 else 1 end::smallint;
$$;

------------------------------------------------------------------------------------------------
-- Tabellen
------------------------------------------------------------------------------------------------
-- Events (nur Betrieb/service_role pflegt sie). Event-Quests heißen ev:<event_key>:<nr>.
create table public.quest_events (
  event_key  text primary key check (event_key ~ '^[a-z0-9_]{1,40}$'),
  start_at   timestamptz not null,
  end_at     timestamptz not null,
  constraint quest_events_zeitraum check (end_at > start_at)
);

-- Questkatalog. Versionen sind unveränderlich: Änderungen ergeben eine neue Version, laufende Quests behalten ihre Version (nur „aktiv“ ist änderbar).
create table public.quest_defs (
  quest_key   text not null check (quest_key ~ '^(st|pr|nb|tg|wo|ev):[a-z0-9_.:-]{1,60}$'),
  version     int  not null check (version >= 1),
  bereich     text not null check (bereich in ('story','neben','tag','woche','event','pruefung')),
  klasse      text check (klasse ~ '^[a-z_]{1,30}$'),
  pfad        text check (pfad ~ '^[a-z_]{1,30}$'),
  stufe       smallint check (stufe between 1 and 3),
  kapitel     text check (kapitel ~ '^[a-z0-9_.]{1,20}$'),
  reihenfolge int  check (reihenfolge >= 0),
  voraus      jsonb not null default '[]' check (jsonb_typeof(voraus) = 'array'),
  ziele       jsonb not null check (public.quest_ziele_ok(ziele)),
  belohnung   jsonb not null default '{}' check (jsonb_typeof(belohnung) = 'object'),
  texte       jsonb not null default '{}' check (jsonb_typeof(texte) = 'object'),
  aktiv       boolean not null default true,
  angelegt_am timestamptz not null default now(),
  primary key (quest_key, version),
  constraint quest_defs_praefix check (bereich = public.quest_bereich(quest_key)),
  constraint quest_defs_pruefung check ((bereich = 'pruefung') = (stufe is not null) and (bereich = 'pruefung' or (klasse is null and pfad is null)))
);

-- Vorlagen für die Rotation (Tag/Woche) mit Gewicht. Je Vorlage (quest_key) ein Eintrag; die Version legt fest, welche Fassung neu ausgewählt wird.
create table public.quest_pools (
  periode_typ text not null check (periode_typ in ('tag','woche')),
  quest_key   text not null,
  version     int  not null,
  gewicht     int  not null check (gewicht between 1 and 1000000),
  aktiv       boolean not null default true,
  primary key (periode_typ, quest_key),
  foreign key (quest_key, version) references public.quest_defs(quest_key, version)
);
create index quest_pools_def on public.quest_pools (quest_key, version);   -- Fremdschlüssel-Index

-- Rotation je Periode: höchstens 3 Quests (quest_key + version als parallele Listen), einmal angelegt und danach unveränderlich, gleich für alle.
-- Ohne verfügbare Vorlage wird keine Zeile angelegt (eine spätere Vorlage kann die Periode dann noch füllen).
create table public.quest_rotation (
  periode_typ   text not null check (periode_typ in ('tag','woche')),
  periode_datum date not null,
  quest_keys    text[] not null,
  versionen     int[]  not null,
  angelegt_am   timestamptz not null default now(),
  primary key (periode_typ, periode_datum),
  constraint quest_rotation_umfang check (cardinality(quest_keys) between 1 and 3 and cardinality(versionen) = cardinality(quest_keys)),
  constraint quest_rotation_montag check (periode_typ = 'tag' or extract(isodow from periode_datum) = 1)
);

-- NPC-Typen und Seeds (Inhalte und Formel folgen mit Paket 8; hier nur die Ablage).
create table public.npc_defs (
  npc_typ  text primary key check (npc_typ ~ '^[a-z0-9_]{1,40}$'),
  gewicht  int not null check (gewicht between 1 and 1000000),
  vorlagen text[] not null default '{}',
  aktiv    boolean not null default true
);
create table public.npc_seed (
  fenster_id  bigint primary key check (fenster_id >= 0),   -- floor(Unix-Zeit UTC / 10800) = 3-Stunden-Fenster
  seed        int not null,
  angelegt_am timestamptz not null default now()
);

-- Serverseitig bestätigte Werte je Charakter (1:1), der anerkannte Stand (F1). Geschrieben nur vom Server: seit Paket 3a über quest_nach_speichern
-- (aus save_character, Positivliste + Ratenbegrenzung), nie direkt von Clients.
-- level: bestätigtes Level (K1, Quelle der Queststufe), null = unbestätigt. zaehler: flaches Objekt Zählerschlüssel -> ganze Zahl (komponentenweises
-- Maximum, steigt nur). story_done: bestätigte Story-Abschlüsse (wächst nur). zeit (Paket 3a, E2): Zeitbezug t_k des Token-Buckets je Schlüssel
-- (Unix-Sekunden, steigt nur; 'level' für das Level).
create table public.character_confirmed (
  character_id    uuid primary key references public.characters(character_id) on delete cascade,
  level           smallint check (level between 1 and 50),
  zaehler         jsonb not null default '{}' check (public.quest_zaehler_ok(zaehler)),
  story_done      text[] not null default '{}',
  aktualisiert_am timestamptz not null default now(),
  zeit            jsonb not null default '{}' check (public.quest_zeit_ok(zeit))
);

-- Questzustand je Charakter und Instanz. stufe, menge_soll, start_stand und version werden beim Aktivieren festgeschrieben (danach unveränderlich).
create table public.character_quests (
  character_id     uuid not null references public.characters(character_id) on delete cascade,
  quest_key        text not null,
  inst_key         text not null,
  version          int  not null,
  status           text not null default 'aktiv' check (status in ('aktiv','abschlussbereit','abgeschlossen','verfallen')),
  periode_datum    date,
  stufe            smallint check (stufe between 1 and 5),
  menge_soll       jsonb check (menge_soll is null or jsonb_typeof(menge_soll) = 'object'),
  start_stand      jsonb check (start_stand is null or public.quest_zaehler_ok(start_stand)),
  npc_ref          jsonb check (npc_ref is null or jsonb_typeof(npc_ref) = 'object'),
  aktiviert_am     timestamptz not null default now(),
  abgeschlossen_am timestamptz,
  primary key (character_id, quest_key, inst_key),
  foreign key (quest_key, version) references public.quest_defs(quest_key, version),
  constraint character_quests_inst check (public.quest_inst_ok(quest_key, inst_key)),
  constraint character_quests_periode check (periode_datum is not distinct from public.quest_inst_datum(inst_key)),
  -- Tag/Woche nur mit festgeschriebenen Werten (keine Aktivierung mit leeren Startständen; Aktivierung selbst erst Paket 3)
  constraint character_quests_fest check (public.quest_bereich(quest_key) not in ('tag','woche') or (stufe is not null and menge_soll is not null and start_stand is not null))
);
create index character_quests_def on public.character_quests (quest_key, version);   -- Fremdschlüssel-Index

-- Gutschriften. Schlüssel (character_id, rid) bleibt dauerhaft belegt (Idempotenz); Zeilen werden nie gelöscht (außer Kaskade).
create table public.quest_rewards (
  character_id uuid not null,
  quest_key    text not null,
  inst_key     text not null,
  rid          text generated always as (quest_key || '|' || inst_key) stored,
  belohnung    jsonb not null check (jsonb_typeof(belohnung) = 'object'),
  status       text not null default 'offen' check (status in ('offen','im_spielstand','endgueltig','verfallen')),
  angelegt_am  timestamptz not null default now(),
  gueltig_bis  timestamptz not null default (now() + interval '14 days'),
  primary key (character_id, rid),
  foreign key (character_id, quest_key, inst_key) references public.character_quests(character_id, quest_key, inst_key) on delete cascade,
  constraint quest_rewards_frist check (gueltig_bis > angelegt_am)
);
create index quest_rewards_quest on public.quest_rewards (character_id, quest_key, inst_key);   -- Fremdschlüssel-Index

-- Ablehnungen/Auffälligkeiten (E2: ablehnen und protokollieren). Nur service_role.
create table public.quest_audit (
  id           bigserial primary key,
  character_id uuid references public.characters(character_id) on delete cascade,
  grund        text not null,
  detail       jsonb,
  at           timestamptz not null default now()
);
create index quest_audit_char on public.quest_audit (character_id);   -- Fremdschlüssel-Index
create index quest_audit_zeit on public.quest_audit (character_id, at);   -- Paket 3a: Drosselung der Rückstandsmeldungen (letzte Stunde je Charakter)

------------------------------------------------------------------------------------------------
-- Integritätsregeln (Trigger, gelten für jeden zeilenweisen Schreibweg einschließlich service_role; TRUNCATE ist service_role auf den
-- geschützten Tabellen quest_defs, quest_rotation, character_confirmed, character_quests und quest_rewards entzogen, siehe Rechte)
------------------------------------------------------------------------------------------------
-- Katalog: Versionen unveränderlich (nur „aktiv“), Event-Quests nur zu vorhandenem Event. Löschen nur, solange keine gespeicherte Rotation die Version
-- nennt (Questzeilen und Pool schützen der Fremdschlüssel); sonst ließe sich eine Version mit anderem Inhalt neu anlegen.
create or replace function public.quest_defs_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' then
    if exists (select 1 from public.quest_rotation r, unnest(r.quest_keys, r.versionen) as u(k, v) where u.k = old.quest_key and u.v = old.version) then
      raise exception 'quest_version_immutable' using errcode = '42501';
    end if;
    return old;
  end if;
  if tg_op = 'UPDATE' and (to_jsonb(new) - 'aktiv') is distinct from (to_jsonb(old) - 'aktiv') then
    raise exception 'quest_version_immutable' using errcode = '42501';
  end if;
  if tg_op = 'INSERT' and new.bereich = 'event' and not exists (select 1 from public.quest_events where event_key = split_part(new.quest_key, ':', 2)) then
    raise exception 'event_unknown' using errcode = '23503';
  end if;
  return new;
end $$;
create trigger quest_defs_guard before insert or update or delete on public.quest_defs for each row execute function public.quest_defs_guard();

-- Pool: nur Vorlagen des passenden Bereichs (tag/woche).
create or replace function public.quest_pools_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if public.quest_bereich(new.quest_key) is distinct from new.periode_typ then raise exception 'pool_bereich' using errcode = '23514'; end if;
  return new;
end $$;
create trigger quest_pools_guard before insert or update on public.quest_pools for each row execute function public.quest_pools_guard();

-- Rotation: nur gültige, verschiedene Vorlagen des Periodentyps; danach unveränderlich und nicht löschbar.
create or replace function public.quest_rotation_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op <> 'INSERT' then raise exception 'rotation_immutable' using errcode = '42501'; end if;
  if (select count(distinct k) from unnest(new.quest_keys) k) <> cardinality(new.quest_keys)
     or exists (select 1 from unnest(new.quest_keys, new.versionen) as u(k, v)
                 where not exists (select 1 from public.quest_defs d where d.quest_key = u.k and d.version = u.v and d.bereich = new.periode_typ)) then
    raise exception 'rotation_invalid' using errcode = '23514';
  end if;
  return new;
end $$;
create trigger quest_rotation_guard before insert or update or delete on public.quest_rotation for each row execute function public.quest_rotation_guard();

-- NPC-Typen: angebotene Vorlagen müssen Nebenquests sein.
create or replace function public.npc_defs_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if exists (select 1 from unnest(new.vorlagen) k where not exists (select 1 from public.quest_defs d where d.quest_key = k and d.bereich = 'neben')) then
    raise exception 'npc_vorlage_invalid' using errcode = '23514';
  end if;
  return new;
end $$;
create trigger npc_defs_guard before insert or update on public.npc_defs for each row execute function public.npc_defs_guard();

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
create trigger character_confirmed_guard before update or delete on public.character_confirmed for each row execute function public.character_confirmed_guard();

-- Questzeilen: Schlüssel und festgeschriebene Werte unveränderlich; Status nur vorwärts; Löschen nur mit dem Charakter (Kaskade).
-- K1: Tag/Woche nur mit serverseitig bestätigtem Level, die Stufe muss genau die daraus abgeleitete sein (keine Stufe aus Client-Daten).
create or replace function public.character_quests_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' then
    if public.quest_bereich(new.quest_key) in ('tag','woche') and not exists (
         select 1 from public.character_confirmed c where c.character_id = new.character_id and c.level is not null and public.quest_stufe(c.level) = new.stufe) then
      raise exception 'level_unconfirmed' using errcode = '42501';
    end if;
    if new.status <> 'aktiv' and public.quest_bereich(new.quest_key) <> 'story' then raise exception 'quest_status_transition' using errcode = '42501'; end if;
    return new;
  end if;
  if tg_op = 'DELETE' then
    if exists (select 1 from public.characters where character_id = old.character_id) then raise exception 'quest_row_immutable' using errcode = '42501'; end if;
    return old;
  end if;
  if (new.character_id, new.quest_key, new.inst_key, new.version, new.periode_datum, new.aktiviert_am) is distinct from
     (old.character_id, old.quest_key, old.inst_key, old.version, old.periode_datum, old.aktiviert_am)
     or new.stufe is distinct from old.stufe or new.menge_soll is distinct from old.menge_soll
     or new.start_stand is distinct from old.start_stand or new.npc_ref is distinct from old.npc_ref then
    raise exception 'quest_row_immutable' using errcode = '42501';
  end if;
  if new.status <> old.status and not (
       (old.status = 'aktiv' and new.status in ('abschlussbereit','abgeschlossen','verfallen'))
    or (old.status = 'abschlussbereit' and new.status in ('abgeschlossen','verfallen'))) then
    raise exception 'quest_status_transition' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger character_quests_guard before insert or update or delete on public.character_quests for each row execute function public.character_quests_guard();

-- Gutschriften: Inhalt unveränderlich; offen <-> im_spielstand nur bis gueltig_bis; danach nur im_spielstand -> endgueltig bzw. offen -> verfallen;
-- endgueltig/verfallen sind endgültig. Neue Zeilen nur als offen oder im_spielstand. Löschen nur mit dem Charakter (Kaskade).
create or replace function public.quest_rewards_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare t timestamptz := clock_timestamp();
begin
  if tg_op = 'DELETE' then
    if exists (select 1 from public.characters where character_id = old.character_id) then raise exception 'reward_immutable' using errcode = '42501'; end if;
    return old;
  end if;
  if tg_op = 'INSERT' then
    if new.status not in ('offen','im_spielstand') then raise exception 'reward_status_transition' using errcode = '42501'; end if;
    return new;
  end if;
  if (new.character_id, new.quest_key, new.inst_key, new.belohnung, new.angelegt_am, new.gueltig_bis) is distinct from
     (old.character_id, old.quest_key, old.inst_key, old.belohnung, old.angelegt_am, old.gueltig_bis) then
    raise exception 'reward_immutable' using errcode = '42501';
  end if;
  if new.status <> old.status and not (
       (old.status in ('offen','im_spielstand') and new.status in ('offen','im_spielstand') and t <= old.gueltig_bis)
    or (old.status = 'im_spielstand' and new.status = 'endgueltig' and t > old.gueltig_bis)
    or (old.status = 'offen' and new.status = 'verfallen' and t > old.gueltig_bis)) then
    raise exception 'reward_status_transition' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger quest_rewards_guard before insert or update or delete on public.quest_rewards for each row execute function public.quest_rewards_guard();

------------------------------------------------------------------------------------------------
-- Rotation (K3)
------------------------------------------------------------------------------------------------
-- Auswahl (K3): Kandidaten = aktive Pool-Einträge des Typs mit aktiver Definition, in zwei Stufen: (1) Vorlagen, die NICHT in der gespeicherten Rotation
-- der unmittelbar vorherigen Periode stehen, (2) die Vorlagen der Vorperiode (Auffüllung, nur wenn Stufe 1 für 3 Plätze nicht reicht). Gewichtete Ziehung
-- ohne Zurücklegen, rein ganzzahlig und deterministisch: Platz k (1..3) zieht r = Hash(Typ|Datum|k) mod Restgewicht der aktuellen Stufe und läuft deren
-- nach quest_key sortierte Kandidaten ab. Keine Duplikate; bei weniger als 3 aktiven Vorlagen nur die verfügbaren. Gleiche Daten -> gleiche Auswahl,
-- unabhängig davon, wer zuerst aufruft. Ohne gespeicherte Vorperiode gibt es keine Stufe 2 (alle Kandidaten in Stufe 1).
create or replace function public.quest_rotation_wahl(p_typ text, p_datum date)
returns table(quest_key text, version int) language plpgsql stable set search_path = public, pg_temp as $$
declare ks text[]; vs int[]; ws bigint[]; ks2 text[]; vs2 int[]; ws2 bigint[]; vorher text[]; k int; i int; w bigint; r bigint; acc bigint;
begin
  if p_typ not in ('tag','woche') or p_datum is null then raise exception 'invalid_periode' using errcode = '22023'; end if;
  select q.quest_keys into vorher from public.quest_rotation q
   where q.periode_typ = p_typ and q.periode_datum = p_datum - case p_typ when 'tag' then 1 else 7 end;
  vorher := coalesce(vorher, '{}');
  -- Stufe 1: nicht in der Vorperiode; Stufe 2: aus der Vorperiode (Auffüllung)
  select array_agg(p.quest_key order by p.quest_key collate "C") filter (where not (p.quest_key = any (vorher))),
         array_agg(p.version order by p.quest_key collate "C") filter (where not (p.quest_key = any (vorher))),
         array_agg(p.gewicht::bigint order by p.quest_key collate "C") filter (where not (p.quest_key = any (vorher))),
         array_agg(p.quest_key order by p.quest_key collate "C") filter (where p.quest_key = any (vorher)),
         array_agg(p.version order by p.quest_key collate "C") filter (where p.quest_key = any (vorher)),
         array_agg(p.gewicht::bigint order by p.quest_key collate "C") filter (where p.quest_key = any (vorher))
    into ks, vs, ws, ks2, vs2, ws2
    from public.quest_pools p join public.quest_defs d on d.quest_key = p.quest_key and d.version = p.version
   where p.periode_typ = p_typ and p.aktiv and d.aktiv and d.bereich = p_typ;
  ks := coalesce(ks, '{}'); vs := coalesce(vs, '{}'); ws := coalesce(ws, '{}');
  ks2 := coalesce(ks2, '{}'); vs2 := coalesce(vs2, '{}'); ws2 := coalesce(ws2, '{}');
  for k in 1 .. 3 loop
    if cardinality(ks) = 0 then   -- Stufe 1 erschöpft: mit der Vorperiode auffüllen
      if cardinality(ks2) = 0 then exit; end if;
      ks := ks2; vs := vs2; ws := ws2; ks2 := '{}'; vs2 := '{}'; ws2 := '{}';
    end if;
    w := 0; for i in 1 .. cardinality(ks) loop w := w + ws[i]; end loop;
    r := hashtextextended(p_typ || '|' || to_char(p_datum, 'YYYY-MM-DD') || '|' || k, 0);
    r := ((r % w) + w) % w;
    acc := 0;
    for i in 1 .. cardinality(ks) loop
      acc := acc + ws[i];
      if r < acc then
        quest_key := ks[i]; version := vs[i]; return next;
        ks := ks[1:i-1] || ks[i+1:]; vs := vs[1:i-1] || vs[i+1:]; ws := ws[1:i-1] || ws[i+1:];
        exit;
      end if;
    end loop;
  end loop;
end $$;
-- Legt die Rotation der Periode einmalig an (insert ... on conflict do nothing). Ohne Kandidaten: keine Zeile.
create or replace function public.quest_rotation_sichern(p_typ text, p_datum date) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare ks text[]; vs int[];
begin
  if exists (select 1 from public.quest_rotation where periode_typ = p_typ and periode_datum = p_datum) then return; end if;
  select array_agg(w.quest_key order by w.ord), array_agg(w.version order by w.ord) into ks, vs
    from public.quest_rotation_wahl(p_typ, p_datum) with ordinality as w(quest_key, version, ord);
  if ks is null then return; end if;
  insert into public.quest_rotation(periode_typ, periode_datum, quest_keys, versionen) values (p_typ, p_datum, ks, vs)
  on conflict (periode_typ, periode_datum) do nothing;
end $$;

------------------------------------------------------------------------------------------------
-- Client-RPC: quest_state (Paket 2: liest Charakterdaten, schreibt nur die globale Rotation; Paket 3d/Q4: begrenzte Antwort, B4, und zutreffende Angabe aktivierung).
-- Wegen der Rotation keine schreibgeschützte Transaktion (PostgREST: POST, nicht GET). Scheitert der Aufruf, wird auch die Rotation zurückgenommen.
------------------------------------------------------------------------------------------------
-- Sperrfolge: Rotation (eigene Anweisungen, VOR jeder Charaktersperre) -> Profil (for key share, wie save_character/delete_character seit B-4)
-- -> Charakterzeile (for key share: schützt nur vor gleichzeitigem Löschen; save_character wartet höchstens kurz) -> Lesen der Questzeilen ohne Sperre.
-- Keine Beratungssperre der Instanzen (rwi), daher kein Zyklus mit create_group/group_join/on_character_deleted (B-6). Nur unter READ COMMITTED.
-- Fremde, gelöschte oder nicht vorhandene Charaktere: not_found (verrät nichts). Platz 3 ohne Berechtigung: character_locked.
-- Paket 3d (Q4, docs/QUEST_PAKET3D_BERICHT.md): Die Antwort wächst nicht mehr mit der Zeit (B4). quests = nur die Questzeilen der laufenden Tages- und
-- Wochenperiode (inst_key d:<tag> bzw. w:<woche>; mehr zeigt der Client nicht an, qsCur). gutschriften = alle, deren Frist läuft oder vor höchstens
-- 14 Tagen endete: laufende (offen/im_spielstand) zum Buchen, endgueltig/verfallen nur so lange, wie der Client sie zum Bereinigen seiner rid-Liste
-- (S.qrid, qsBook) braucht. aktivierung = {tag_woche: Aktivierung möglich (bestätigtes Level, kein Testmodus), grund: null | level_unconfirmed | testmodus}.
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
-- Level-Bucket (F2): Sekunden für den Schritt L -> L+1 = need(L) XP / XPH(Gebietsstufe von L) Stunden; XPH 9000/16000/25000/37000/40000 je Stufe 1–5
-- (Stufengrenzen BAND_LO wie quest_stufe). need(L) wie die XP-Kurve v2 im Client (Pascal 14.12.2026): 30/50/70/90 für L 1–4, ab L 5
-- 40·L + 4·L·max(0, L−7). Ab Level 50 (LV_CAP) kein weiterer Schritt (null). Stand Q5 (supabase/migration_q5_level_kurve.sql).
create or replace function public.quest_level_sekunden(p_level int) returns numeric language sql immutable set search_path = public, pg_temp as $$
  select case when p_level between 1 and 49 then
    case p_level when 1 then 30 when 2 then 50 when 3 then 70 when 4 then 90 else 40 * p_level + 4 * p_level * greatest(p_level - 7, 0) end
    * 3600.0 / case public.quest_stufe(p_level) when 1 then 9000 when 2 then 16000 when 3 then 25000 when 4 then 37000 else 40000 end end;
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
-- Paket 3d (Q4): danach Abgleich offen <-> im_spielstand mit der rid-Liste des Spielstands (p_data.qrid, auch im Testmodus), VOR dem Fristblock.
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

------------------------------------------------------------------------------------------------
-- Quests – Paket 3d: Abgleich und Begrenzung (Q4; docs/QUEST_PAKET3D_BERICHT.md)
--  * Abgleich offen <-> im_spielstand beim Speichern (quest_nach_speichern, oben): der Status einer laufenden Gutschrift folgt der rid-Liste des
--    gespeicherten Spielstands (p_data.qrid); Rücksetzen auf einen älteren Stand ohne die rid setzt sie wieder auf offen. endgueltig/verfallen bleiben.
--  * quest_state (oben) liefert nur laufende Perioden und Gutschriften mit laufender oder vor höchstens 14 Tagen beendeter Frist (B4).
------------------------------------------------------------------------------------------------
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

------------------------------------------------------------------------------------------------
-- Rechte: erst alles entziehen, dann gezielt vergeben
------------------------------------------------------------------------------------------------
alter table public.profiles             enable row level security;
alter table public.account_entitlements enable row level security;
alter table public.payment_events       enable row level security;
alter table public.characters           enable row level security;
alter table public.character_backups    enable row level security;
alter table public.audit_log            enable row level security;
alter table public.quest_events         enable row level security;
alter table public.quest_defs           enable row level security;
alter table public.quest_pools          enable row level security;
alter table public.quest_rotation       enable row level security;
alter table public.npc_defs             enable row level security;
alter table public.npc_seed             enable row level security;
alter table public.character_confirmed  enable row level security;
alter table public.character_quests     enable row level security;
alter table public.quest_rewards        enable row level security;
alter table public.quest_audit          enable row level security;

revoke all on all tables    in schema public from public, anon, authenticated;
revoke all on all sequences in schema public from public, anon, authenticated;
revoke all on all functions in schema public from public, anon, authenticated;

-- service_role (Webhook/Edge Function) bekommt seine Rechte ausdrücklich: seit 2026 vergibt Supabase für neue Tabellen
-- keine Standardrechte mehr automatisch (Data API opt-in).
grant usage on schema public to service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
-- Quests: TRUNCATE umginge die Zeilentrigger (Unveränderlichkeit, „nie gelöscht“) – daher service_role auf den geschützten Tabellen entzogen.
revoke truncate on public.quest_defs, public.quest_rotation, public.character_confirmed, public.character_quests, public.quest_rewards from service_role;

-- Lesen nur Eigenes. Keine INSERT/UPDATE/DELETE-Rechte für Clients.
grant select on public.profiles, public.account_entitlements, public.characters to authenticated;
create policy profiles_own_read on public.profiles             for select to authenticated using (account_id = (select auth.uid()));
create policy ent_own_read      on public.account_entitlements for select to authenticated using (account_id = (select auth.uid()));
-- Ein Charakter auf Platz 3 ist nur bei aktiver Berechtigung lesbar (sonst gesperrt). Seine Daten bleiben unverändert gespeichert;
-- list_characters() zeigt ihn weiterhin als gesperrt an (ohne Spielstand), damit er verschoben oder später wieder freigeschaltet werden kann.
create policy char_own_read     on public.characters           for select to authenticated using (
  account_id = (select auth.uid())
  and (slot_number <> 3 or exists (select 1 from public.account_entitlements e
                                   where e.account_id = (select auth.uid()) and e.entitlement_type = 'third_character_slot' and e.status = 'active')));
-- payment_events, character_backups, audit_log: bewusst keine Policy und keine Rechte für Clients.
-- Quests (Paket 2): Katalog lesbar (ohne Klassenprüfungen, Event-Quests erst ab Eventbeginn), Rotation und NPC-Typen lesbar; eigene Questzeilen,
-- Gutschriften und bestätigte Werte nur zum eigenen, nicht gesperrten Charakter (die Unterabfrage unterliegt char_own_read, also auch der Platz-3-Sperre).
-- quest_pools (Gewichte), npc_seed und quest_audit: keine Rechte für Clients. Geschrieben wird nur über Server-Funktionen.
grant select on public.quest_defs, public.quest_rotation, public.quest_events, public.npc_defs,
                public.character_confirmed, public.character_quests, public.quest_rewards to authenticated;
create policy quest_defs_read     on public.quest_defs     for select to authenticated using (
  bereich <> 'pruefung' and (bereich <> 'event' or exists (select 1 from public.quest_events e where e.event_key = split_part(quest_key, ':', 2) and e.start_at <= now())));
create policy quest_rotation_read on public.quest_rotation for select to authenticated using (true);
create policy quest_events_read   on public.quest_events   for select to authenticated using (start_at <= now());
create policy npc_defs_read       on public.npc_defs       for select to authenticated using (true);
create policy confirmed_own_read  on public.character_confirmed for select to authenticated using (
  exists (select 1 from public.characters c where c.character_id = character_confirmed.character_id and c.account_id = (select auth.uid())));
create policy cquests_own_read    on public.character_quests    for select to authenticated using (
  exists (select 1 from public.characters c where c.character_id = character_quests.character_id and c.account_id = (select auth.uid())));
create policy rewards_own_read    on public.quest_rewards       for select to authenticated using (
  exists (select 1 from public.characters c where c.character_id = quest_rewards.character_id and c.account_id = (select auth.uid())));

grant execute on function public.create_character(int,text,jsonb) to authenticated;
grant execute on function public.save_character(uuid,int,jsonb)    to authenticated;
grant execute on function public.delete_character(uuid)            to authenticated;
grant execute on function public.list_characters()                 to authenticated;
grant execute on function public.move_character(uuid,int)          to authenticated;
grant execute on function public.touch_login()                     to authenticated;
grant execute on function public.delete_account(text)              to authenticated;
grant execute on function public.username_available(text)         to anon, authenticated;
grant execute on function public.quest_state(uuid)                 to authenticated;
grant execute on function public.quest_aktivieren(uuid)            to authenticated;   -- Quest Paket 3b
grant execute on function public.quest_complete(uuid,text,text)    to authenticated;   -- Quest Paket 3b
-- purge_expired_backups() ist nur für service_role (grant all on all tables/sequences gilt nicht für Funktionen -> ausdrücklich):
grant execute on function public.purge_expired_backups()           to service_role;
revoke all on function public.purge_account_backups(uuid) from service_role;   -- nur intern (von den Funktionen oben), auch in Projekten mit Standardrechten
revoke all on function public.quest_nach_speichern(uuid,jsonb) from service_role;   -- Quest Paket 3a: nur intern (aus save_character), auch nicht für service_role
-- Alle übrigen Funktionen (has_entitlement, Trigger, safe_*) sind nur intern und für Clients nicht aufrufbar.
-- Hinweis: Die SECURITY-DEFINER-Funktionen laufen als Tabellenbesitzer (in Supabase `postgres` mit BYPASSRLS)
-- und umgehen RLS deshalb. Sie prüfen auth.uid() ausdrücklich in jeder Anweisung (account_id = uid).
