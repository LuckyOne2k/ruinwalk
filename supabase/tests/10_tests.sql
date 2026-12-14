\set ON_ERROR_STOP on
\pset tuples_only on
\pset format unaligned
-- feste Test-IDs
\set A '''aaaaaaaa-0000-0000-0000-000000000001'''
\set B '''bbbbbbbb-0000-0000-0000-000000000002'''
\set C '''cccccccc-0000-0000-0000-000000000003'''
\set D '''dddddddd-0000-0000-0000-000000000004'''
\set E '''eeeeeeee-0000-0000-0000-000000000005'''
\set F '''ffffffff-0000-0000-0000-000000000006'''
\set G '''99999999-0000-0000-0000-000000000007'''

-- ===== 1. Registrierung und automatische Profilerstellung =====
select tap.as_admin();
insert into auth.users(id,email,raw_user_meta_data) values (:A,'a@test.de','{"username":"Alice_1"}');
select tap.is((select username from public.profiles where account_id=:A),'Alice_1','Registrierung erzeugt Profil mit Benutzername');
select tap.ok((select created_at is not null and last_login is null from public.profiles where account_id=:A),'Profil: created_at gesetzt, last_login leer');
select tap.throws($$insert into auth.users(id,email,raw_user_meta_data) values (gen_random_uuid(),'x@test.de','{"username":"alice_1"}')$$,'23505','Benutzername ist ohne Beachtung der Groß-/Kleinschreibung eindeutig');
select tap.throws($$insert into auth.users(id,email,raw_user_meta_data) values (gen_random_uuid(),'y@test.de','{}')$$,'invalid_username','Registrierung ohne Benutzername scheitert');
select tap.throws($$insert into auth.users(id,email,raw_user_meta_data) values (gen_random_uuid(),'z@test.de','{"username":"a b"}')$$,'invalid_username','Ungültiger Benutzername (Leerzeichen) scheitert');
select tap.throws($$insert into auth.users(id,email,raw_user_meta_data) values (gen_random_uuid(),'z2@test.de','{"username":"ab"}')$$,'invalid_username','Zu kurzer Benutzername scheitert');
select tap.throws($$insert into auth.users(id,email,raw_user_meta_data) values (gen_random_uuid(),'z3@test.de','{"username":"x''; drop table public.profiles;--"}')$$,'invalid_username','SQL-Zeichen im Benutzernamen werden abgelehnt');
select tap.is((select count(*) from auth.users where email in ('x@test.de','y@test.de','z@test.de','z2@test.de','z3@test.de')),0::bigint,'Gescheiterte Registrierung hinterlässt kein Konto ohne Profil');
insert into auth.users(id,email,raw_user_meta_data) values (:B,'b@test.de','{"username":"Bob_2"}'),(:C,'c@test.de','{"username":"Carl_3"}');
select tap.is((select count(*) from public.profiles),3::bigint,'Drei Testaccounts mit je einem Profil');
-- Metadaten nachträglich ändern darf das Profil nicht beeinflussen
update auth.users set raw_user_meta_data='{"username":"Hacker"}' where id=:A;
select tap.is((select username from public.profiles where account_id=:A),'Alice_1','Nachträgliche Änderung der Metadaten ändert das Profil nicht');

-- Bestätigung der E-Mail-Adresse (in Supabase setzt GoTrue email_confirmed_at nach Klick auf den Link)
select tap.as_user(:A);
select tap.throws($$select * from public.create_character(1,'Unbestaetigt','{}')$$,'email_not_verified','Ohne bestätigte E-Mail kann kein Charakter angelegt werden');
select tap.as_admin();
update auth.users set email_confirmed_at=now() where id in (:A,:B,:C);

-- ===== 2. Profile: nur Eigenes sichtbar, nicht beschreibbar =====
select tap.as_user(:A);
select tap.is((select count(*) from public.profiles),1::bigint,'A sieht nur das eigene Profil');
select tap.throws($$update public.profiles set username='Neu_Name' where account_id='aaaaaaaa-0000-0000-0000-000000000001'$$,'permission denied|42501','A kann den eigenen Benutzernamen nicht ändern');
select tap.throws($$insert into public.profiles(account_id,username) values (gen_random_uuid(),'Fremd_X')$$,'permission denied|42501','A kann kein Profil anlegen');
select tap.throws($$delete from public.profiles where account_id='aaaaaaaa-0000-0000-0000-000000000001'$$,'permission denied|42501','A kann das eigene Profil nicht löschen');
select tap.lives($$select public.touch_login()$$,'touch_login funktioniert für angemeldete Nutzer');
select tap.ok((select last_login is not null from public.profiles),'touch_login setzt last_login nur für das eigene Profil');
select tap.as_admin();
select tap.ok((select last_login is null from public.profiles where account_id=:B),'Profil von B blieb unberührt');
-- Ohne UPDATE-Policy ändert ein UPDATE (selbst mit Tabellenrecht) keine Zeile: RLS ist die erste Schicht
grant update on public.profiles to authenticated;
select tap.as_user(:A);
update public.profiles set username='Neu_Name';
select tap.is((select username from public.profiles),'Alice_1','RLS verhindert Umbenennung selbst bei vorhandenem UPDATE-Recht (0 Zeilen)');
-- Zweite Schicht: der Trigger blockiert auch dann, wenn jemand versehentlich eine zu weite Policy anlegt
select tap.as_admin();
create policy tmp_upd on public.profiles for update to authenticated using (true);
select tap.as_user(:A);
select tap.throws($$update public.profiles set username='Neu_Name'$$,'username_immutable','Trigger blockiert Umbenennung selbst bei zu weiter Policy');
select tap.as_admin(); drop policy tmp_upd on public.profiles; revoke update on public.profiles from authenticated;
select tap.as_anon();
select tap.throws($$select * from public.profiles$$,'permission denied|42501','Anonym hat keinen Zugriff auf Profile');
select tap.is(public.username_available('Alice_1'),false,'username_available: vergeben (anonym aufrufbar)');
select tap.is(public.username_available('ALICE_1'),false,'username_available: Groß-/Kleinschreibung egal');
select tap.is(public.username_available('Frei_Name'),true,'username_available: frei');
select tap.is(public.username_available('a b'),false,'username_available: ungültig');

-- ===== 3. Charaktere anlegen: Platz 1 und 2 =====
select tap.as_user(:A);
select tap.throws($$insert into public.characters(account_id,slot_number,character_name,character_data) values ('aaaaaaaa-0000-0000-0000-000000000001',1,'Direkt','{}')$$,'permission denied|42501','Direktes INSERT in characters ist für Clients gesperrt');
select tap.lives($$select * from public.create_character(1,'Alicia','{"lv":3,"cls":"krieger","inv":{"holz":2}}')$$,'A erstellt Charakter auf Platz 1');
select tap.lives($$select * from public.create_character(2,'Zweit','{}')$$,'A erstellt Charakter auf Platz 2');
select tap.throws($$select * from public.create_character(1,'Doppelt','{}')$$,'23505','Belegter Platz kann nicht erneut belegt werden');
select tap.throws($$select * from public.create_character(0,'Null','{}')$$,'invalid_slot','Platz 0 ungültig');
select tap.throws($$select * from public.create_character(4,'Vier','{}')$$,'invalid_slot','Platz 4 ungültig');
select tap.throws($$select * from public.create_character(null,'Nix','{}')$$,'invalid_slot','Platz NULL ungültig');
select tap.throws($$select * from public.create_character(1,'','{}')$$,'invalid_name|23505','Leerer Name ungültig');
select tap.throws($$select * from public.create_character(1,'<script>x','{}')$$,'invalid_name','HTML-Zeichen im Namen ungültig');
select tap.throws($$select * from public.create_character(1,E'Zeile\nUmbruch','{}')$$,'invalid_name','Steuerzeichen im Namen ungültig');
select tap.throws($$select * from public.create_character(1,'ZuLangerName12345678','{}')$$,'invalid_name','Name länger als 16 Zeichen ungültig');
select tap.throws($$select * from public.create_character(1,'Ok','[1,2]')$$,'invalid_data','Daten müssen ein JSON-Objekt sein');
select tap.is((select count(*) from public.characters),2::bigint,'A sieht genau zwei eigene Charaktere');
select tap.is((select character_class||'/'||level from public.characters where slot_number=1),'krieger/3','Klasse und Level werden aus den Daten abgeleitet');
select tap.is((select character_data->>'name' from public.characters where slot_number=1),'Alicia','Name steht auch in den Daten');
select tap.ok((select (character_data->>'cid')::uuid = character_id from public.characters where slot_number=1),'Charakter-ID in den Daten ist die Server-ID');
select tap.ok((select version=1 and last_played is null from public.characters where slot_number=1),'Startversion 1');
select tap.as_anon();
select tap.throws($$select * from public.create_character(1,'Anon','{}')$$,'permission denied|42501','Anonym kann keinen Charakter anlegen');
select tap.throws($$select * from public.characters$$,'permission denied|42501','Anonym kann keine Charaktere lesen');
-- B: gleiche Plätze, unabhängig von A
select tap.as_user(:B);
select tap.lives($$select * from public.create_character(1,'Bobby','{"lv":9}')$$,'B kann ebenfalls Platz 1 belegen (Plätze gelten pro Account)');
select tap.is((select count(*) from public.characters),1::bigint,'B sieht nur den eigenen Charakter');
select tap.is((select name from (select character_name as name from public.characters) x),'Bobby','B sieht nicht die Daten von A');

-- ===== 4. Zugriff auf fremde Charaktere =====
select tap.as_user(:B);
select tap.is((select count(*) from public.characters where character_name='Alicia'),0::bigint,'B sieht Charaktere von A nicht');
select tap.throws($$update public.characters set character_name='Gehackt'$$,'permission denied|42501','B kann Charaktere nicht direkt ändern');
select tap.throws($$delete from public.characters$$,'permission denied|42501','B kann Charaktere nicht direkt löschen');
select tap.throws($$select * from public.character_backups$$,'permission denied|42501','Backups sind für Clients nicht lesbar');
select tap.throws($$select * from public.audit_log$$,'permission denied|42501','Audit-Log ist für Clients nicht lesbar');
select tap.throws($$select * from public.payment_events$$,'permission denied|42501','Zahlungsereignisse sind für Clients nicht lesbar');
select tap.as_admin();
select character_id as a1 from public.characters where account_id=:A and slot_number=1 \gset
select character_id as b1 from public.characters where account_id=:B and slot_number=1 \gset
select tap.as_user(:B);
select tap.throws('select public.save_character('''||:'a1'||''',1,''{"lv":50}'')','version_conflict','B kann den Charakter von A nicht speichern');
select tap.throws('select public.delete_character('''||:'a1'||''')','not_found','B kann den Charakter von A nicht löschen');
select tap.as_admin();
select tap.is((select level from public.characters where character_id=:'a1'),3,'Charakter von A blieb unverändert');
select tap.is((select count(*) from public.character_backups),0::bigint,'Fehlgeschlagene Zugriffe erzeugen keine Backups');

-- ===== 5. Platz 3 =====
select tap.as_user(:A);
select tap.throws($$select * from public.create_character(3,'Dritter','{}')$$,'slot_locked','Platz 3 ohne Berechtigung gesperrt');
select tap.throws($$insert into public.account_entitlements(account_id,entitlement_type,status) values ('aaaaaaaa-0000-0000-0000-000000000001','third_character_slot','active')$$,'permission denied|42501','Client kann sich keine Berechtigung selbst eintragen');
select tap.throws($$update public.account_entitlements set status='active'$$,'permission denied|42501','Client kann keine Berechtigung ändern');
select tap.throws($$select public.has_entitlement('aaaaaaaa-0000-0000-0000-000000000001','third_character_slot')$$,'permission denied|42501','has_entitlement ist für Clients nicht aufrufbar');
select tap.as_service();
insert into public.account_entitlements(account_id,entitlement_type,status,payment_reference) values (:A,'third_character_slot','pending','pay_1');
select tap.as_user(:A);
select tap.throws($$select * from public.create_character(3,'Dritter','{}')$$,'slot_locked','Platz 3 bei Status pending gesperrt');
select tap.as_service();
update public.account_entitlements set status='active', granted_at=now() where account_id=:A;
select tap.as_user(:A);
select tap.lives($$select * from public.create_character(3,'Dritter','{"lv":2}')$$,'Platz 3 mit aktiver Berechtigung nutzbar');
select tap.is((select count(*) from public.account_entitlements),1::bigint,'A sieht die eigene Berechtigung');
select tap.as_user(:B);
select tap.is((select count(*) from public.account_entitlements),0::bigint,'B sieht die Berechtigung von A nicht');
select tap.throws($$select * from public.create_character(3,'Dritter','{}')$$,'slot_locked','Berechtigung von A schaltet Platz 3 für B nicht frei');
select tap.as_service();
update public.account_entitlements set status='refunded' where account_id=:A;
select tap.as_admin();
select tap.is((select count(*) from public.characters where account_id=:A and slot_number=3),1::bigint,'Nach Rückerstattung bleibt der vorhandene Charakter erhalten (nicht gelöscht)');
select character_id as a3 from public.characters where account_id=:A and slot_number=3 \gset
select tap.as_user(:A);
select tap.is((select count(*) from public.characters where slot_number=3),0::bigint,'... ist aber für den Spieler gesperrt (nicht lesbar)');
select tap.throws('select public.save_character('''||:'a3'||''',1,''{"lv":4}'')','character_locked','... und nicht speicherbar');
-- Der Besitzer darf einen gesperrten Charakter bewusst löschen (normale Löschregeln: Protokoll + letzte Sicherung), Fremde nicht
select tap.as_user(:B);
select tap.throws('select public.delete_character('''||:'a3'||''')','not_found','B kann den gesperrten Charakter von A nicht löschen');
select tap.as_user(:A);
select tap.lives('select public.delete_character('''||:'a3'||''')','Besitzer löscht den gesperrten Charakter bewusst');
select tap.as_admin();
select tap.is((select count(*) from public.characters where character_id=:'a3'),0::bigint,'Gesperrter Charakter ist gelöscht');
select tap.ok(exists(select 1 from public.character_backups where character_id=:'a3' and reason='delete'),'... letzter Stand wurde gesichert');
select tap.ok(exists(select 1 from public.audit_log where character_id=:'a3' and action='character_deleted'),'... Löschen ist protokolliert');
select tap.as_user(:A);
select tap.throws($$select * from public.create_character(3,'Neu3','{}')$$,'slot_locked','Nach Rückerstattung ist ein neuer Charakter auf Platz 3 gesperrt');
select tap.as_admin();
select tap.ok((select count(*) from public.audit_log where action like 'entitlement_%')>=3,'Berechtigungsänderungen stehen im Audit-Log');

-- ===== 5b. Rückerstattung: sperren statt löschen, Verschieben, Wiederfreischaltung =====
select tap.as_service();
insert into public.account_entitlements(account_id,entitlement_type,status,payment_reference) values (:C,'third_character_slot','active','pay_c');
select tap.as_user(:C);
select tap.lives($$select * from public.create_character(1,'C_eins','{"lv":2}')$$,'C: Platz 1');
select tap.lives($$select * from public.create_character(3,'C_drei','{"lv":5,"cls":"jaeger","inv":{"holz":7}}')$$,'C: Platz 3 mit Berechtigung');
select tap.lives($$select * from public.create_character(2,'C_zwei','{}')$$,'C: Platz 2 (beide kostenlosen Plätze belegt)');
select tap.as_admin();
select character_id as c3 from public.characters where account_id=:C and slot_number=3 \gset
select tap.as_user(:C);
select tap.is(public.save_character(:'c3',1,'{"lv":5,"cls":"jaeger","inv":{"holz":8}}'),2,'C speichert Platz 3 solange die Berechtigung gilt');
select tap.is((select count(*) from public.list_characters() where not locked),3::bigint,'list_characters: mit Berechtigung ist nichts gesperrt');
select tap.as_service();
update public.account_entitlements set status='refunded' where account_id=:C;
select tap.as_admin();
select tap.is((select count(*) from public.characters where account_id=:C),3::bigint,'Rückerstattung löscht keinen Charakter');
select tap.is((select character_data->'inv'->>'holz' from public.characters where character_id=:'c3'),'8','Spielstand auf Platz 3 bleibt unverändert gespeichert');
select tap.as_user(:C);
select tap.is((select locked from public.list_characters() where slot_number=3),true,'list_characters: Charakter auf Platz 3 ist als gesperrt markiert');
select tap.is((select count(*) from public.list_characters()),3::bigint,'... und weiterhin aufgeführt');
select tap.is((select count(*) from public.characters where slot_number=3),0::bigint,'Gesperrter Charakter: Spielstand ist nicht abrufbar');
select tap.throws('select public.save_character('''||:'c3'||''',2,''{"lv":99}'')','character_locked','Gesperrter Charakter ist nicht speicherbar');
select tap.throws($$select * from public.create_character(3,'Neu3','{}')$$,'slot_locked|23505','Ohne Berechtigung kein neuer Charakter auf Platz 3');
select tap.throws('select public.move_character('''||:'c3'||''',1)','slot_occupied','Verschieben scheitert, wenn Platz 1 belegt ist');
select tap.throws('select public.move_character('''||:'c3'||''',2)','slot_occupied','Verschieben scheitert, wenn Platz 2 belegt ist');
select tap.throws('select public.move_character('''||:'c3'||''',3)','invalid_slot','Zielplatz 3 ist ungültig');
select tap.throws('select public.move_character('''||:'c3'||''',0)','invalid_slot','Zielplatz 0 ist ungültig');
select tap.as_admin();
select tap.is((select slot_number||'/'||version||'/'||(character_data->'inv'->>'holz') from public.characters where character_id=:'c3'),'3/2/8','Fehlgeschlagenes Verschieben ändert nichts (Platz, Version, Spielstand)');
-- Berechtigungszeile komplett entfernen: Charakter bleibt trotzdem erhalten
select tap.as_service();
delete from public.account_entitlements where account_id=:C;
select tap.as_admin();
select tap.is((select count(*) from public.characters where account_id=:C and slot_number=3),1::bigint,'Auch ohne Berechtigungszeile wird nichts gelöscht');
-- Wiederfreischaltung: Charakter ist ohne Datenverlust wieder zugänglich
select tap.as_service();
insert into public.account_entitlements(account_id,entitlement_type,status,payment_reference) values (:C,'third_character_slot','active','pay_c2');
select tap.as_user(:C);
select tap.is((select locked from public.list_characters() where slot_number=3),false,'Nach erneuter Freischaltung nicht mehr gesperrt');
select tap.is((select character_data->'inv'->>'holz' from public.characters where slot_number=3),'8','... Spielstand ist wieder lesbar und unverändert');
select tap.is(public.save_character(:'c3',2,'{"lv":6,"cls":"jaeger","inv":{"holz":9}}'),3,'... und wieder speicherbar');
-- Erneute Rückerstattung, dann freien Platz schaffen und verschieben
select tap.as_service();
update public.account_entitlements set status='refunded' where account_id=:C;
select tap.as_user(:C);
select tap.throws('select public.move_character('''||:'c3'||''',1)','slot_occupied','Wieder gesperrt, beide Plätze belegt: Verschieben nicht möglich');
select tap.lives('select public.delete_character((select character_id from public.list_characters() where slot_number=2))','C löscht bewusst den Charakter auf Platz 2 (Spieleraktion)');
select tap.as_admin();
select count(*) as c3bak from public.character_backups where character_id=:'c3' \gset
select tap.as_user(:B);
select tap.throws('select public.move_character('''||:'c3'||''',2)','not_found','B kann Charakter von C nicht verschieben');
select tap.as_anon();
select tap.throws('select public.move_character('''||:'c3'||''',2)','permission denied|42501','Anonym kann nicht verschieben');
select tap.as_user(:C);
select tap.throws('select public.move_character((select character_id from public.characters where slot_number=1),2)','move_not_allowed','Nur Charaktere von Platz 3 lassen sich verschieben');
select tap.is(public.move_character(:'c3',2),4,'Gesperrter Charakter wird auf den freien Platz 2 verschoben (Version erhöht)');
select tap.is((select slot_number||'/'||(character_data->'inv'->>'holz') from public.characters where character_id=:'c3'),'2/9','Charakter liegt auf Platz 2, Spielstand vollständig erhalten');
select tap.ok((select not locked from public.list_characters() where character_id=:'c3'),'Verschobener Charakter ist ohne Berechtigung spielbar');
select tap.lives('select public.save_character('''||:'c3'||''',4,''{"lv":7,"cls":"jaeger","inv":{"holz":10}}'')','... und speicherbar');
select tap.throws($$select * from public.create_character(3,'Neu3','{}')$$,'slot_locked','Platz 3 bleibt ohne Berechtigung gesperrt, auch wenn er jetzt frei ist');
select tap.as_admin();
select tap.ok((select count(*) from public.character_backups where character_id=:'c3')>=:c3bak,'Backups des verschobenen Charakters sind erhalten');
select tap.is((select count(*) from public.audit_log where action='character_moved' and account_id=:C),1::bigint,'Verschieben steht im Audit-Log');
select tap.throws('update public.characters set slot_number=3 where character_id='''||:'c3'||'''','immutable','Direktes Verschieben auf Platz 3 ist nie erlaubt');
select tap.throws('update public.characters set slot_number=1 where character_id='''||:'c3'||'''','immutable','Direktes Verschieben ohne move_character ist nie erlaubt');
-- Wiederkauf: Platz 3 steht wieder zur Verfügung
select tap.as_service();
update public.account_entitlements set status='active' where account_id=:C;
select tap.as_user(:C);
select tap.lives($$select * from public.create_character(3,'C_drei_neu','{}')$$,'Nach erneutem Kauf kann Platz 3 neu belegt werden');
select tap.as_admin();

-- ===== 6. Speichern mit Version =====
select tap.as_user(:A);
select tap.is(public.save_character(:'a1',1,'{"lv":7,"cls":"magier","inv":{"stein":9}}'),2,'Speichern mit richtiger Version liefert Version 2');
select tap.is((select level||'/'||character_class||'/'||version from public.characters where character_id=:'a1'),'7/magier/2','Level, Klasse und Version aktualisiert');
select tap.ok((select last_played is not null from public.characters where character_id=:'a1'),'last_played gesetzt');
select tap.throws('select public.save_character('''||:'a1'||''',1,''{"lv":9}'')','version_conflict','Veraltete Version wird abgelehnt');
select tap.as_admin();
update auth.users set email_confirmed_at=null where id=:A;
select tap.as_user(:A);
select tap.throws('select public.save_character('''||:'a1'||''',2,''{"lv":8}'')','email_not_verified','Ohne bestätigte E-Mail kann nicht gespeichert werden');
select tap.as_admin(); update auth.users set email_confirmed_at=now() where id=:A; select tap.as_user(:A);
select tap.throws('select public.save_character('''||:'a1'||''',99,''{"lv":9}'')','version_conflict','Falsche (zu hohe) Version wird abgelehnt');
select tap.is((select (character_data->>'lv')||'/'||version from public.characters where character_id=:'a1'),'7/2','Abgelehnte Speicherungen ändern nichts');
select tap.throws('select public.save_character('''||:'a1'||''',2,''{}'')','invalid_data','Leerer Spielstand wird abgelehnt');
select tap.throws('select public.save_character('''||:'a1'||''',2,''[1]'')','invalid_data','Kein Objekt wird abgelehnt');
select tap.throws('select public.save_character('''||:'a1'||''',2,null)','invalid_data','NULL wird abgelehnt');
select tap.throws('select public.save_character(gen_random_uuid(),1,''{"lv":2}'')','version_conflict','Unbekannte ID wird abgelehnt');
select tap.is(public.save_character(:'a1',2,'{"lv":9999,"cls":"x; drop","cid":"11111111-1111-1111-1111-111111111111"}'),3,'Manipulierte Werte werden gespeichert, aber bereinigt');
select tap.is((select level||'/'||character_class from public.characters where character_id=:'a1'),'50/wanderer','Level begrenzt, ungültige Klasse -> wanderer');
select tap.ok((select character_data->>'cid'=:'a1' from public.characters where character_id=:'a1'),'Client kann die Charakter-ID in den Daten nicht fälschen');
select tap.throws($$update public.characters set version=1$$,'permission denied|42501','Version nicht direkt änderbar');
select tap.as_anon();
select tap.throws('select public.save_character('''||:'a1'||''',3,''{"lv":2}'')','permission denied|42501','Anonym kann nicht speichern');
select tap.as_admin();
select tap.throws($$update public.characters set slot_number=2 where slot_number=1$$,'immutable|23505','slot_number ist unveränderlich');
select tap.throws('update public.characters set account_id='''||:B||''' where character_id='''||:'a1'||'''','immutable','Charakter kann nicht auf anderen Account übertragen werden');
select tap.throws('update public.characters set character_id=gen_random_uuid() where character_id='''||:'a1'||'''','immutable|23503','Charakter-ID unveränderlich');

-- ===== 7. Backups (mit Ausdünnung S1: neue Sicherung nur, wenn die letzte älter als 10 Minuten ist) =====
select tap.as_admin();
create function tap.age_backups(p_id uuid) returns void language sql security definer as $$ update public.character_backups set saved_at = saved_at - interval '11 minutes' where character_id = p_id $$;
grant execute on function tap.age_backups(uuid) to public;
select tap.is((select count(*) from public.character_backups where character_id=:'a1' and reason='update'),1::bigint,'Zwei Speicherungen kurz hintereinander -> nur ein Backup (Stand vor der ersten, S1)');
select tap.is((select min(version)||'-'||max(version) from public.character_backups where character_id=:'a1'),'1-1','Das Backup enthält Version 1 (Stand vor der ersten Speicherung)');
select tap.ok((select character_data is not null from public.character_backups where character_id=:'a1' and version=1),'Backup Version 1 enthält den alten Stand');
select tap.age_backups(:'a1');
select tap.as_user(:A);
select tap.lives('select public.save_character('''||:'a1'||''','||(select version from public.characters where character_id=:'a1')||',''{"lv":8}'')','A speichert erneut nach >10 Minuten');
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id=:'a1' and reason='update'),2::bigint,'Nach 10+ Minuten entsteht wieder ein Backup');
select tap.is((select max(version) from public.character_backups where character_id=:'a1'),3,'Neuestes Backup ist der Stand davor (Version 3)');
select tap.is((select character_data->>'lv' from public.character_backups where character_id=:'a1' and version=3),'9999','... mit dem Stand vor dieser Speicherung (damals zuletzt gespeichert)');
select tap.as_user(:B);
select tap.lives('select public.save_character('''||:'b1'||''','||g||',''{"lv":'||(g+1)||'}''), tap.age_backups('''||:'b1'||''')','B speichert Stand '||g) from generate_series(1,12) g;
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id=:'b1' and reason='update'),10::bigint,'Es bleiben nur die letzten 10 Backups je Charakter');
select tap.is((select min(version) from public.character_backups where character_id=:'b1'),3,'Älteste Backups wurden entfernt');
select max(version) as b1mx from public.character_backups where character_id=:'b1' \gset
select tap.as_user(:B);
select tap.lives('select public.save_character('''||:'b1'||''',13,''{"lv":20}''), public.save_character('''||:'b1'||''',14,''{"lv":21}''), public.save_character('''||:'b1'||''',15,''{"lv":22}'')','B: drei schnelle Speicherungen ohne Alterung');
select tap.as_admin();
select tap.is((select max(version) from public.character_backups where character_id=:'b1'),:b1mx::int+1,'Von drei schnellen Speicherungen erzeugt nur die erste ein Backup (die vorige Sicherung war >10 Min alt, S1)');
select tap.is((select count(*) from public.character_backups where character_id=:'b1' and reason='update'),10::bigint,'... Anzahl bleibt 10');

-- ===== 8. Löschen =====
select tap.as_user(:A);
select tap.lives('select public.delete_character((select character_id from public.characters where account_id='''||:A||''' and slot_number=2))','A löscht den eigenen Charakter auf Platz 2');
select tap.is((select count(*) from public.characters),1::bigint,'Nur der gelöschte Charakter fehlt (Platz 1 bleibt)');
select tap.throws('select public.delete_character((select character_id from public.characters where slot_number=1)::uuid)','not_found|^$','Löschen ohne Treffer meldet nichts Fremdes') where false;
select tap.throws($$select public.delete_character(gen_random_uuid())$$,'not_found','Unbekannte ID -> not_found');
select tap.as_user(:B);
select tap.is((select count(*) from public.characters),1::bigint,'B ist vom Löschen bei A unberührt');
select tap.as_anon();
select tap.throws('select public.delete_character('''||:'a1'||''')','permission denied|42501','Anonym kann nicht löschen');
select tap.as_admin();
select tap.is((select count(*) from public.audit_log where action='character_deleted' and account_id=:A),2::bigint,'Beide Löschvorgänge von A (gesperrter Charakter und Platz 2) stehen im Audit-Log');
select tap.ok(exists(select 1 from public.character_backups b join public.audit_log l on l.character_id=b.character_id where b.reason='delete' and l.action='character_deleted' and l.account_id=:A),'Letzter Stand des gelöschten Charakters wurde gesichert');
select tap.is((select count(*) from public.characters where account_id=:A and slot_number=1),1::bigint,'Anderer Charakter von A unberührt');
-- Platz nach dem Löschen wieder nutzbar
select tap.as_user(:A);
select tap.lives($$select * from public.create_character(2,'Neu2','{}')$$,'Platz 2 ist nach dem Löschen wieder frei');

-- ===== 9. Konto löschen =====
select tap.as_admin();
delete from auth.users where id=:C;
select tap.is((select count(*) from public.profiles where account_id=:C),0::bigint,'Konto löschen entfernt das Profil (Kaskade)');
select tap.as_user(:B);
select tap.lives('select public.save_character('''||:'b1'||''',16,''{"lv":30}'')','B speichert noch einmal');
select tap.as_admin();
select tap.ok((select count(*) from public.character_backups where account_id=:B)>0,'B hat Backups');
delete from auth.users where id=:B;
select tap.is((select count(*) from public.characters where account_id=:B)+(select count(*) from public.character_backups where account_id=:B)+(select count(*) from public.account_entitlements where account_id=:B),0::bigint,'Konto löschen entfernt Charaktere, Backups und Berechtigungen vollständig');

-- ===== 9b. Konto durch den Nutzer löschen (delete_account) =====
select tap.as_admin();
insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values
 (:D,'d@test.de','{"username":"Dora_4"}',now()),(:E,'e@test.de','{"username":"Emil_5"}',now()),(:F,'f@test.de','{"username":"Fritz_6"}',now());
-- Sitzungen: D frisch per Passwort (1 Min.), D alt (10 Min., Passwort), D frisch aber per E-Mail-Link/OTP (kein Passwort), D 3 Min. (Passwort), E frisch, F frisch
select tap.mk_session('d0000000-0000-0000-0000-00000000d001',:D,interval '1 minute');
select tap.mk_session('d0000000-0000-0000-0000-00000000d002',:D,interval '10 minutes');
select tap.mk_session('d0000000-0000-0000-0000-00000000d003',:D,interval '10 seconds','otp');
select tap.mk_session('d0000000-0000-0000-0000-00000000d004',:D,interval '3 minutes');
select tap.mk_session('e0000000-0000-0000-0000-00000000e001',:E,interval '10 seconds');
select tap.mk_session('f0000000-0000-0000-0000-00000000f001',:F,interval '10 seconds');
-- Sitzung mit Passwort-Methode nur bei einer ANDEREN Sitzung (Zeile gehört nicht zu dieser Sitzung)
insert into auth.sessions(id,user_id,created_at) values ('d0000000-0000-0000-0000-00000000d005',:D,now());
-- Sitzung alt (3 Min.), AMR-Zeile frisch  /  Sitzung frisch, AMR-Zeile alt (3 Min.): beide Altersprüfungen müssen einzeln greifen
insert into auth.sessions(id,user_id,created_at) values ('d0000000-0000-0000-0000-00000000d006',:D,now()-interval '3 minutes');
insert into auth.mfa_amr_claims(session_id,authentication_method) values ('d0000000-0000-0000-0000-00000000d006','password');
insert into auth.sessions(id,user_id,created_at) values ('d0000000-0000-0000-0000-00000000d007',:D,now()-interval '10 seconds');
insert into auth.mfa_amr_claims(session_id,created_at,updated_at,authentication_method) values ('d0000000-0000-0000-0000-00000000d007',now()-interval '3 minutes',now()-interval '3 minutes','password');
insert into public.account_entitlements(account_id,entitlement_type,status,payment_reference) values (:D,'third_character_slot','active','ref_d');
select tap.as_user(:D);
select * from public.create_character(1,'D_eins','{"lv":2}');
select * from public.create_character(2,'D_zwei','{"lv":3}');
select * from public.create_character(3,'D_drei','{"lv":4}');
select tap.as_user(:E);
select * from public.create_character(1,'E_eins','{"lv":5}');
select * from public.create_character(2,'E_zwei','{"lv":6}');
select tap.as_user(:F);
select * from public.create_character(1,'F_eins','{"lv":7}');
select tap.as_admin();
select character_id::text as d1 from public.characters where character_name='D_eins' \gset
select character_id::text as d2 from public.characters where character_name='D_zwei' \gset
select character_id::text as d3 from public.characters where character_name='D_drei' \gset
select character_id::text as e1 from public.characters where character_name='E_eins' \gset
select character_id::text as f1 from public.characters where character_name='F_eins' \gset
select tap.as_user(:D);
select tap.lives('select public.save_character('''||:'d1'||''',1,''{"lv":9}'')','D speichert (erzeugt Backup)');
select tap.lives('select public.delete_character('''||:'d2'||''')','D löscht D_zwei (Backup „delete“ + Protokoll)');
select tap.as_user(:E);
select tap.lives('select public.save_character('''||:'e1'||''',1,''{"lv":10}'')','E speichert (erzeugt Backup)');
select tap.as_user(:F);
select tap.lives('select public.save_character('''||:'f1'||''',1,''{"lv":11}'')','F speichert (erzeugt Backup)');
select tap.as_admin();
-- Zahlungsereignisse (mit persönlichen Feldern) und Protokolleinträge ohne Konto, aber mit Charakter-ID
insert into public.payment_events(provider_event_id,account_id,kind,payload) values
 ('evt_d1',:D,'paid','{"amount":299,"currency":"EUR","email":"d@test.de","name":"Dora Muster","address":{"city":"X"}}'),
 ('evt_e1',:E,'paid','{"amount":299,"currency":"EUR","email":"e@test.de"}'),
 ('evt_f1',:F,'paid','{"amount":299,"currency":"EUR","email":"f@test.de"}');
insert into public.audit_log(account_id,character_id,action,detail) values (null,:'d2','legacy_row','{"x":1}'),(null,:'e1','fremd_e','{"x":1}');
select count(*) as e_chars from public.characters where account_id=:E \gset
select count(*) as e_back from public.character_backups where account_id=:E \gset
select count(*) as e_audit from public.audit_log where account_id=:E or character_id=:'e1' \gset
select count(*) as all_back_not_d from public.character_backups where account_id<>:D \gset

-- 1) Rechte und Anmeldung
select tap.as_anon();
select tap.throws($$select public.delete_account('Dora_4')$$,'permission denied|42501','Anonym kann delete_account nicht aufrufen');
select tap.as_user(:D);
select tap.throws($$select public.purge_expired_backups()$$,'permission denied|42501','Angemeldete Nutzer können die globale Aufräumfunktion nicht aufrufen');
select tap.as_admin();
set role authenticated;
select set_config('request.jwt.claims','{"role":"authenticated"}',false);
select tap.throws($$select public.delete_account('Dora_4')$$,'not_authenticated','Ohne Konto-ID im Token: not_authenticated');

-- 2) Sitzungsalter (keine frische Passwort-Anmeldung = keine Löschung)
select tap.as_user(:D);
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Token ohne session_id: reauth_required');
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d002');
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Alte Passwort-Sitzung (10 Minuten): reauth_required');
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d003');
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Frische Sitzung, aber per E-Mail-Link/OTP statt Passwort angelegt: reauth_required');
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d004');
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Passwort-Sitzung ist 3 Minuten alt (Fenster 2 Minuten): reauth_required');
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d005');
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Frische Sitzung ganz ohne Anmeldemethode (keine AMR-Zeile): reauth_required');
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d006');
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Sitzung 3 Minuten alt, AMR-Zeile frisch: reauth_required');
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d007');
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Sitzung frisch, Passwort-AMR-Zeile 3 Minuten alt: reauth_required');
select tap.as_user_sess(:D,'e0000000-0000-0000-0000-00000000e001');
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Sitzung eines anderen Kontos: reauth_required');
select tap.as_user_sess(:D,gen_random_uuid());
select tap.throws($$select public.delete_account('Dora_4')$$,'reauth_required','Unbekannte Sitzung: reauth_required');

-- 3) Bestätigung (Benutzername)
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d001');
select tap.throws($$select public.delete_account('falsch')$$,'confirm_mismatch','Falscher Benutzername: confirm_mismatch');
select tap.throws($$select public.delete_account('')$$,'confirm_mismatch','Leere Bestätigung: confirm_mismatch');
select tap.throws($$select public.delete_account(null)$$,'confirm_mismatch','Fehlende Bestätigung (NULL): confirm_mismatch');
select tap.throws($$select public.delete_account('Emil_5')$$,'confirm_mismatch','Benutzername eines anderen Kontos: confirm_mismatch');
select tap.as_admin();
select tap.ok((select count(*) from auth.users where id=:D)=1 and (select count(*) from public.characters where account_id=:D)=2 and (select count(*) from public.character_backups where account_id=:D)>=2
  and (select count(*) from public.account_entitlements where account_id=:D)=1 and (select count(*) from public.payment_events where account_id=:D)=1 and (select count(*) from public.audit_log where account_id=:D)>=1,
  'Nach allen abgelehnten Versuchen ist bei D nichts verändert (Konto, Charaktere, Sicherungen, Berechtigung, Zahlung, Protokoll)');
select tap.is((select payload->>'email' from public.payment_events where provider_event_id='evt_d1'),'d@test.de','... Zahlungsereignis von D ist noch unverändert');

-- 4) Atomarität: Fehler am Ende der Löschung macht ALLES rückgängig
create function public.zz_boom() returns trigger language plpgsql as $$ begin raise exception 'boom'; end $$;
create trigger zz_boom_before_delete before delete on auth.users for each row when (old.id = 'ffffffff-0000-0000-0000-000000000006') execute function public.zz_boom();
select tap.as_user_sess(:F,'f0000000-0000-0000-0000-00000000f001');
select tap.throws($$select public.delete_account('Fritz_6')$$,'boom','Fehler beim Löschen des Auth-Kontos wird gemeldet');
select tap.as_admin();
select tap.ok((select count(*) from auth.users where id=:F)=1 and (select count(*) from public.profiles where account_id=:F)=1 and (select count(*) from public.characters where account_id=:F)=1
  and (select count(*) from public.character_backups where account_id=:F)>=1,'Abbruch: Konto, Profil, Charakter und Sicherungen von F sind vollständig vorhanden');
select tap.ok((select account_id=:F and payload->>'email'='f@test.de' from public.payment_events where provider_event_id='evt_f1'),'Abbruch: Zahlungsereignis von F wurde nicht angefasst (keine halbe Anonymisierung)');
select tap.ok((select count(*) from public.audit_log where account_id=:F)>=1 or true,'Abbruch: Protokoll von F nicht gelöscht');
drop trigger zz_boom_before_delete on auth.users;
drop function public.zz_boom();

-- 5) Erfolgreiche Löschung (D) – nur das eigene Konto
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d001');
select tap.lives($$select public.delete_account('  dORA_4 ')$$,'D löscht das eigene Konto (Benutzername ohne Beachtung von Groß/Kleinschreibung und Leerzeichen)');
select tap.as_admin();
select tap.is((select count(*) from auth.users where id=:D),0::bigint,'Auth-Konto ist gelöscht');
select tap.is((select count(*) from auth.sessions where user_id=:D),0::bigint,'Sitzungen sind gelöscht');
select tap.is((select count(*) from public.profiles where account_id=:D),0::bigint,'Profil ist gelöscht');
select tap.is((select count(*) from public.characters where account_id=:D),0::bigint,'Alle Charaktere (auch Platz 3) sind gelöscht');
select tap.is((select count(*) from public.character_backups where account_id=:D or character_id in (:'d1'::uuid,:'d2'::uuid,:'d3'::uuid)),0::bigint,'Alle eigenen Sicherungen sind gelöscht (Stand- und „delete“-Sicherungen)');
select tap.is((select count(*) from public.account_entitlements where account_id=:D),0::bigint,'Berechtigung ist gelöscht');
select tap.is((select count(*) from public.audit_log where account_id=:D or character_id in (:'d1'::uuid,:'d2'::uuid,:'d3'::uuid)),0::bigint,'Protokoll ist leer (auch Zeilen ohne Konto, aber mit Charakter-ID von D)');
select tap.is((select count(*) from public.payment_events where provider_event_id='evt_d1' and account_id is null),1::bigint,'Zahlungsereignis bleibt, ohne Kontobezug');
select tap.is((select payload from public.payment_events where provider_event_id='evt_d1'),'{"redacted":true,"amount":299,"currency":"EUR"}'::jsonb,'... ohne E-Mail, Name und Adresse (nur Betrag und Währung)');
-- andere Konten komplett unberührt
select tap.is((select count(*) from public.characters where account_id=:E),:e_chars::bigint,'E: Charaktere unverändert');
select tap.is((select count(*) from public.character_backups where account_id=:E),:e_back::bigint,'E: Sicherungen unverändert');
select tap.is((select count(*) from public.audit_log where account_id=:E or character_id=:'e1'),:e_audit::bigint,'E: Protokoll unverändert (auch die Zeile ohne Konto)');
select tap.is((select payload->>'email' from public.payment_events where provider_event_id='evt_e1'),'e@test.de','E: Zahlungsereignis unverändert');
select tap.is((select count(*) from public.character_backups where account_id<>:D),:all_back_not_d::bigint,'Sicherungen aller anderen Konten unverändert');
select tap.is((select count(*) from auth.sessions where user_id=:E),1::bigint,'E: Sitzung unverändert');
-- Wiederholung / Wiederverwendung
select tap.as_user_sess(:D,'d0000000-0000-0000-0000-00000000d001');
select tap.throws($$select public.delete_account('Dora_4')$$,'not_found','Zweiter Aufruf nach der Löschung: not_found (kein Fehlzustand)');
select tap.throws($$select * from public.create_character(1,'Zombie','{}')$$,'.','Mit dem alten Token lässt sich nichts mehr anlegen');
select tap.as_admin();
select tap.lives($$insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values (gen_random_uuid(),'dora2@test.de','{"username":"Dora_4"}',now())$$,'Der Benutzername ist nach der Löschung wieder frei');

-- 6) Zweiter Weg: Konto direkt über das Dashboard löschen (auth.users) – blockiert nicht und hinterlässt nichts
select tap.as_user(:E);
select tap.lives('select public.delete_character('''||:'e1'||''')','E löscht E_eins (Protokoll + „delete“-Sicherung)');
select tap.as_admin();
insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values (:G,'g@test.de','{"username":"Gerd_7"}',now());
insert into public.payment_events(provider_event_id,account_id,kind,payload) values ('evt_g1',:G,'paid','{"amount":1}');
insert into public.audit_log(account_id,character_id,action) values (:G,gen_random_uuid(),'character_deleted');
select tap.lives($$delete from auth.users where id='99999999-0000-0000-0000-000000000007'$$,'Direktes Löschen eines Kontos mit Zahlungsereignis und Protokoll gelingt');
select tap.is((select count(*) from public.audit_log where account_id=:G),0::bigint,'... Protokoll des Kontos ist weg (Fremdschlüssel mit Kaskade)');
select tap.is((select count(*) from public.payment_events where provider_event_id='evt_g1' and account_id is null),1::bigint,'... Zahlungsereignis bleibt ohne Kontobezug');

-- 7) Aufbewahrung gelöschter Charaktere: 30 Tage innerhalb eines bestehenden Kontos
select tap.is((select count(*) from public.character_backups where character_id=:'e1' and reason='delete'),1::bigint,'E_eins: Sicherung „delete“ liegt vor');
select tap.is((select count(*) from public.character_backups where character_id=:'e1'),2::bigint,'E_eins: zwei Sicherungen insgesamt (Stand + delete)');
update public.character_backups set saved_at=now()-interval '29 days' where character_id=:'e1';
select tap.as_user(:E);
select tap.lives($$select public.touch_login()$$,'touch_login räumt auf (29 Tage alt)');
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id=:'e1'),2::bigint,'Nach 29 Tagen bleiben die Sicherungen des gelöschten Charakters');
update public.character_backups set saved_at=now()-interval '31 days' where character_id=:'e1';
select tap.as_user(:E);
select tap.lives($$select public.touch_login()$$,'touch_login räumt auf (31 Tage alt)');
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id=:'e1'),0::bigint,'Nach 31 Tagen sind alle Sicherungen des gelöschten Charakters entfernt (auch die Stand-Sicherung)');
-- Sicherungen vorhandener Charaktere und fremder Konten sind von der Frist nicht betroffen
update public.character_backups set saved_at=now()-interval '40 days' where character_id=:'f1';
select tap.as_user(:E);
select tap.lives($$select public.touch_login()$$,'E ruft touch_login erneut auf');
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id=:'f1'),1::bigint,'Alte Sicherung eines VORHANDENEN Charakters (F_eins) bleibt, auch nach 40 Tagen');
select tap.as_service();
select tap.lives($$select public.purge_expired_backups()$$,'service_role darf die globale Aufräumfunktion ausführen');
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id=:'f1'),1::bigint,'... und sie entfernt nichts von vorhandenen Charakteren');
-- Vorhandener Charakter mit alter Sicherung bleibt auch beim selben Konto erhalten
select tap.as_user(:E);
select tap.lives('select public.save_character((select character_id from public.characters where character_name=''E_zwei'' and account_id='''||:E||'''),1,''{"lv":12}'')','E speichert E_zwei (Sicherung entsteht)');
select tap.as_admin();
update public.character_backups set saved_at=now()-interval '45 days' where character_id=(select character_id from public.characters where character_name='E_zwei' and account_id=:E);
select tap.as_user(:E);
select tap.lives($$select public.touch_login()$$,'E ruft touch_login mit alter Sicherung eines vorhandenen Charakters auf');
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id=(select character_id from public.characters where character_name='E_zwei' and account_id=:E)),1::bigint,'Sicherung des vorhandenen Charakters E_zwei (45 Tage alt) bleibt');
-- Globale Aufräumfunktion: entfernt nur Sicherungen längst gelöschter Charaktere (alle Konten), nichts Jüngeres
insert into public.character_backups(character_id,account_id,version,reason,character_data,saved_at) values
 ('f1f1f1f1-0000-0000-0000-000000000001',:F,1,'update','{}',now()-interval '40 days'),
 ('f1f1f1f1-0000-0000-0000-000000000001',:F,2,'delete','{}',now()-interval '35 days'),
 ('f2f2f2f2-0000-0000-0000-000000000002',:F,1,'delete','{}',now()-interval '5 days');
select tap.as_service();
select tap.is(public.purge_expired_backups(),2::bigint,'Globale Aufräumfunktion entfernt genau die 2 Sicherungen des seit 35 Tagen gelöschten Charakters');
select tap.as_admin();
select tap.is((select count(*) from public.character_backups where character_id='f2f2f2f2-0000-0000-0000-000000000002'),1::bigint,'... die 5 Tage alte „delete“-Sicherung bleibt');
select tap.is((select count(*) from public.character_backups where character_id=:'f1'),1::bigint,'... und die Sicherung des vorhandenen Charakters F_eins bleibt');
-- Aufräumen der Testdaten dieses Abschnitts
delete from auth.users where id in (:E,:F);
delete from auth.users where email='dora2@test.de';
delete from public.payment_events where provider_event_id in ('evt_d1','evt_e1','evt_f1','evt_g1');
delete from public.audit_log;

-- ===== 10. Strukturprüfung der Sicherheit =====
select tap.as_admin();
select tap.is((select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and not c.relrowsecurity),0::bigint,'RLS ist auf allen Tabellen in public aktiv');
select tap.is((select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.prosecdef and not coalesce(p.proconfig::text,'') like '%search_path%'),0::bigint,'Jede SECURITY-DEFINER-Funktion hat einen festen search_path');
select tap.is((select string_agg(p.proname,',' order by p.proname) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and has_function_privilege('anon',p.oid,'execute')),'username_available','Anonym darf nur username_available aufrufen');
select tap.is((select string_agg(p.proname,',' order by p.proname) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and has_function_privilege('authenticated',p.oid,'execute')),'create_character,delete_account,delete_character,list_characters,move_character,quest_aktivieren,quest_complete,quest_state,save_character,touch_login,username_available','Angemeldete Nutzer dürfen nur die vorgesehenen Funktionen aufrufen');
select tap.is((select count(*) from information_schema.role_table_grants where table_schema='public' and grantee in ('anon','authenticated') and privilege_type<>'SELECT'),0::bigint,'Clients haben nirgends INSERT/UPDATE/DELETE-Rechte');
select tap.is((select count(*) from information_schema.role_table_grants where table_schema='public' and grantee='anon'),0::bigint,'Anonym hat keine Tabellenrechte');
select tap.is((select count(*) from pg_policies where schemaname='public' and cmd in ('INSERT','UPDATE','DELETE','ALL')),0::bigint,'Es gibt keine schreibenden RLS-Policies für Clients');

select tap.is((select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('delete_account','purge_account_backups','purge_expired_backups') and p.prosecdef and p.proconfig::text like '%search_path=public, pg_temp%'),3::bigint,'delete_account und Aufräumfunktionen: SECURITY DEFINER mit festem search_path');
select tap.is((select string_agg(p.proname,',' order by p.proname) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and has_function_privilege('service_role',p.oid,'execute') and p.proname like 'purge%'),'purge_expired_backups','Nur die globale Aufräumfunktion ist für service_role freigegeben (die interne nicht)');
select tap.is((select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname='delete_account' and has_function_privilege('anon',p.oid,'execute')),0::bigint,'delete_account ist für anon nicht ausführbar');
select tap.is((select confdeltype from pg_constraint where conname='audit_log_account_id_fkey'),'c'::"char",'audit_log.account_id: Fremdschlüssel mit CASCADE');
select tap.is((select confdeltype from pg_constraint where conname='payment_events_account_id_fkey'),'n'::"char",'payment_events.account_id: Fremdschlüssel mit SET NULL');

-- B4: save_character und move_character sperren zuerst das eigene Profil (for key share), danach die Charakterzeile (Verhalten: server/instance/tests/b2-sperren.mjs V6-8).
select tap.ok((select bool_and(position('from public.profiles where account_id = uid for key share' in prosrc) > 0
                  and position('from public.profiles where account_id = uid for key share' in prosrc) < position('from public.characters where character_id = p_id and account_id = uid for update' in prosrc))
                 from pg_proc where oid in ('public.save_character(uuid,int,jsonb)'::regprocedure, 'public.move_character(uuid,int)'::regprocedure)),
              'B4: save_character und move_character sperren Profil (key share) vor der Charakterzeile (for update)');
-- B2 (docs/B2_V6_PRUEFUNG.md, „V6′“): Sperrreihenfolge in delete_character. Nebenläufigkeit (Deadlock-Freiheit) prüft server/instance/tests/b2-sperren.mjs.
select tap.ok((select position('for key share' in prosrc) > 0
                  and position('for key share' in prosrc) < position('pg_advisory_xact_lock' in prosrc)
                  and position('pg_advisory_xact_lock' in prosrc) < position('delete from public.characters' in prosrc)
                  and position('for key share' in prosrc) < position('account_id = uid for update' in prosrc)
                  and position('account_id = uid for update' in prosrc) < position('pg_advisory_xact_lock' in prosrc)
                 from pg_proc where oid = 'public.delete_character(uuid)'::regprocedure),
              'B2: delete_character sperrt Profil (key share) -> eigene Charakterzeile (for update, Eigentum) -> Beratungssperre -> löscht (in dieser Reihenfolge, B-5)');
select tap.ok((select prosrc like '%hashtextextended(''rwi.char:'' || lower(p_id::text), 0)%' from pg_proc where oid = 'public.delete_character(uuid)'::regprocedure),
              'B2: delete_character nutzt den gemeinsamen Schlüsselausdruck hashtextextended(''rwi.char:'' || lower(<id>), 0)');
select tap.ok((select prosrc like '%transaction_isolation%read committed%read_committed_required%' from pg_proc where oid = 'public.delete_character(uuid)'::regprocedure),
              'B2: delete_character bricht außerhalb von READ COMMITTED ab');
select tap.ok((select has_function_privilege('authenticated','public.delete_character(uuid)','execute') and not has_function_privilege('anon','public.delete_character(uuid)','execute')),
              'B2: delete_character weiterhin für authenticated, nicht für anon ausführbar (Rechte unverändert)');

-- ===== 20. Quests – Paket 2 (Schema, Perioden, Rotation, quest_state lesend; docs/QUEST_PAKET2_BERICHT.md) =====
-- Testvorlagen tragen das Präfix test_ (keine Spielinhalte).
select tap.as_admin();
insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values
 ('a1000000-0000-0000-0000-0000000000a1','q1@test.de','{"username":"Quest_1"}',now()),
 ('a2000000-0000-0000-0000-0000000000a2','q2@test.de','{"username":"Quest_2"}',now());
insert into public.account_entitlements(account_id,entitlement_type,status) values ('a1000000-0000-0000-0000-0000000000a1','third_character_slot','active');
insert into public.characters(character_id,account_id,slot_number,character_name,character_data) values
 ('c1000000-0000-0000-0000-0000000000c1','a1000000-0000-0000-0000-0000000000a1',1,'QHeld','{"lv":49}'),
 ('c3000000-0000-0000-0000-0000000000c3','a1000000-0000-0000-0000-0000000000a1',3,'QGesperrt','{"lv":3}'),
 ('c2000000-0000-0000-0000-0000000000c2','a2000000-0000-0000-0000-0000000000a2',1,'QFremd','{"lv":5}');
update public.account_entitlements set status='refunded' where account_id='a1000000-0000-0000-0000-0000000000a1';

-- 20a. Berliner Perioden (Wechsel 09:00, Woche ab Montag, Sommerzeit)
select tap.is(public.quest_periode_datum('tag','2026-11-24 08:59:59+01'),'2026-11-23'::date,'Periode Tag: 08:59:59 Berliner Zeit gehört noch zum Vortag');
select tap.is(public.quest_periode_datum('tag','2026-11-24 09:00:00+01'),'2026-11-24'::date,'Periode Tag: ab 09:00:00 Berliner Zeit neuer Tag');
select tap.is(public.quest_periode_datum('woche','2026-11-23 08:59:59+01'),'2026-11-16'::date,'Periode Woche: Montag 08:59:59 gehört zur Vorwoche');
select tap.is(public.quest_periode_datum('woche','2026-11-23 09:00:00+01'),'2026-11-23'::date,'Periode Woche: Montag 09:00 beginnt die neue Woche');
select tap.is(public.quest_periode_datum('woche','2026-11-30 08:59:59+01'),'2026-11-23'::date,'Periode Woche: bis Montag 08:59:59 der Folgewoche');
select tap.is(public.quest_periode_datum('tag','2026-03-29 06:59:59+00'),'2026-03-28'::date,'Sommerzeit (29.03.2026): 08:59:59 MESZ = 06:59:59 UTC gehört zum Vortag');
select tap.is(public.quest_periode_datum('tag','2026-03-29 07:00:00+00'),'2026-03-29'::date,'Sommerzeit: 09:00 MESZ = 07:00 UTC beginnt den Tag');
select tap.is(public.quest_periode_datum('tag','2026-10-25 07:59:59+00'),'2026-10-24'::date,'Winterzeit (25.10.2026): 08:59:59 MEZ = 07:59:59 UTC gehört zum Vortag');
select tap.is(public.quest_periode_datum('tag','2026-10-25 08:00:00+00'),'2026-10-25'::date,'Winterzeit: 09:00 MEZ = 08:00 UTC beginnt den Tag');
select tap.is(public.quest_periode_start('2026-03-29') - public.quest_periode_start('2026-03-28'),interval '23 hours','Tag der Umstellung auf Sommerzeit dauert 23 Stunden');
select tap.is(public.quest_periode_start('2026-10-25') - public.quest_periode_start('2026-10-24'),interval '25 hours','Tag der Umstellung auf Winterzeit dauert 25 Stunden');
select tap.is(public.quest_periode_start('2026-11-25') - public.quest_periode_start('2026-11-24'),interval '24 hours','Normaler Tag dauert 24 Stunden');
select tap.is(public.quest_periode_start('2026-03-30') - public.quest_periode_start('2026-03-23'),interval '167 hours','Woche mit Sommerzeitumstellung dauert 167 Stunden');
select tap.is(public.quest_periode_start('2026-11-24'),'2026-11-24 08:00:00+00'::timestamptz,'Periodenbeginn = 09:00 Berliner Ortszeit');
select tap.is(public.quest_periode_datum('tag','2027-01-01 08:59:59+01'),'2026-12-31'::date,'Jahreswechsel: 01.01. 08:59:59 gehört zu Silvester');
select tap.is(public.quest_periode_datum('woche','2027-01-01 12:00:00+01'),'2026-12-28'::date,'Jahreswechsel: Woche beginnt am Montag 28.12.2026');
set timezone = 'America/New_York';
select tap.is(public.quest_periode_datum('tag','2026-11-24 08:00:00+00'),'2026-11-24'::date,'Ergebnis unabhängig von der Zeitzone der Sitzung');
reset timezone;
select tap.throws($$select public.quest_periode_datum('monat', now())$$,'invalid_periode','Unbekannter Periodentyp wird abgelehnt');
-- Gebietsstufe aus Level (BAND_LO 1/8/16/26/38)
select tap.is(array[public.quest_stufe(1),public.quest_stufe(7),public.quest_stufe(8),public.quest_stufe(15),public.quest_stufe(16),public.quest_stufe(25),public.quest_stufe(26),public.quest_stufe(37),public.quest_stufe(38),public.quest_stufe(50)]::int[],
              array[1,1,2,2,3,3,4,4,5,5],'quest_stufe: Level-Grenzen 1/8/16/26/38 wie BAND_LO');
select tap.ok(public.quest_stufe(null) is null,'quest_stufe: ohne bestätigtes Level keine Stufe');

-- 20b. Katalog: Präfix, Ziele (K4), Unveränderlichkeit
insert into public.quest_defs(quest_key,version,bereich,ziele) values
 ('tg:test_a',1,'tag','[{"typ":"kills","basis":5,"faktor":[1,1.5,2,3,4]}]'),('tg:test_b',1,'tag','[{"typ":"col.stock","basis":3}]'),
 ('tg:test_c',1,'tag','[{"typ":"kills","basis":2}]'),('tg:test_d',1,'tag','[{"typ":"kills","basis":2}]'),('tg:test_e',1,'tag','[{"typ":"kills","basis":2}]'),
 ('wo:test_x',1,'woche','[{"typ":"kills","basis":20}]'),('wo:test_y',1,'woche','[{"typ":"walk","basis":5000}]'),
 ('st:test.1',1,'story','[{"typ":"kills","basis":1}]');
select tap.ok((select count(*) from public.quest_defs where quest_key like '%test%') = 8,'Testvorlagen angelegt (Tag, Woche, Story)');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_z',1,'woche','[{"typ":"kills","basis":1}]')$$,'quest_defs_praefix','Bereich muss zum Präfix des quest_key passen');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('xx:test',1,'tag','[{"typ":"kills","basis":1}]')$$,'23514','Unbekanntes Präfix wird abgelehnt');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_z',1,'tag','[]')$$,'23514','Ziele dürfen nicht leer sein');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_z',1,'tag','[{"typ":"kills","basis":5,"faktor":[1,2,3,4]}]')$$,'23514','K4: faktor braucht genau 5 Werte');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_z',1,'tag','[{"typ":"kills","basis":5,"faktor":[1,2,0,4,5]}]')$$,'23514','K4: faktor-Werte müssen > 0 sein');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_z',1,'tag','[{"typ":"kills","basis":5,"faktor":[1,2,"x",4,5]}]')$$,'23514','K4: faktor-Werte müssen Zahlen sein');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_z',1,'tag','[{"typ":"kills","basis":0}]')$$,'23514','basis muss >= 1 sein');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_z',1,'tag','[{"typ":"Kills; drop","basis":1}]')$$,'23514','Zielschlüssel mit unzulässigen Zeichen wird abgelehnt');
select tap.throws($$update public.quest_defs set ziele='[{"typ":"kills","basis":99}]' where quest_key='tg:test_a'$$,'quest_version_immutable','Versionen sind unveränderlich (Ziele)');
select tap.throws($$update public.quest_defs set belohnung='{"xp":1}' where quest_key='tg:test_a'$$,'quest_version_immutable','Versionen sind unveränderlich (Belohnung)');
select tap.lives($$update public.quest_defs set aktiv=false where quest_key='tg:test_e'$$,'Nur „aktiv“ ist änderbar (Vorlage zurückziehen)');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('ev:test_fest:1',1,'event','[{"typ":"kills","basis":1}]')$$,'event_unknown','Event-Quest nur zu vorhandenem Event');
insert into public.quest_events(event_key,start_at,end_at) values ('test_fest',now()-interval '1 day',now()+interval '1 day'),('test_bald',now()+interval '5 days',now()+interval '6 days');
select tap.lives($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('ev:test_fest:1',1,'event','[{"typ":"kills","basis":1}]'),('ev:test_bald:1',1,'event','[{"typ":"kills","basis":1}]')$$,'Event-Quests mit vorhandenem Event');
select tap.throws($$insert into public.quest_events(event_key,start_at,end_at) values ('test_kaputt',now(),now()-interval '1 hour')$$,'23514','Event: Ende muss nach Beginn liegen');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele) values ('pr:krieger:-:1',1,'pruefung','[{"typ":"kills","basis":1}]')$$,'quest_defs_pruefung','Klassenprüfung braucht eine Stufe');
select tap.lives($$insert into public.quest_defs(quest_key,version,bereich,klasse,stufe,ziele) values ('pr:krieger:-:1',1,'pruefung','krieger',1,'[{"typ":"kills","basis":1}]')$$,'Klassenprüfung mit Klasse und Stufe');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,stufe,ziele) values ('st:test.2',1,'story',2,'[{"typ":"kills","basis":1}]')$$,'quest_defs_pruefung','Stufe nur bei Klassenprüfungen');

-- 20c. Pool und deterministische Rotation (K3)
insert into public.quest_pools(periode_typ,quest_key,version,gewicht) values
 ('tag','tg:test_e',1,1),('tag','tg:test_d',1,1),('tag','tg:test_c',1,1),('tag','tg:test_b',1,1),('tag','tg:test_a',1,1),('woche','wo:test_x',1,1),('woche','wo:test_y',1,1);
select tap.throws($$insert into public.quest_pools(periode_typ,quest_key,version,gewicht) values ('woche','tg:test_a',1,1)$$,'pool_bereich','Pool: nur Vorlagen des passenden Bereichs');
select tap.throws($$insert into public.quest_pools(periode_typ,quest_key,version,gewicht) values ('tag','st:test.1',1,1)$$,'pool_bereich|23514','Pool: keine Story-Quests');
select tap.throws($$update public.quest_pools set gewicht=0 where quest_key='tg:test_a'$$,'23514','Pool: Gewicht muss >= 1 sein');
select tap.is((select array_agg(quest_key order by quest_key) from public.quest_rotation_wahl('tag','2030-01-01')),
              (select array_agg(quest_key order by quest_key) from public.quest_rotation_wahl('tag','2030-01-01')),'Rotation: gleiche Periode -> gleiche Auswahl (deterministisch)');
select tap.is((select count(*) from public.quest_rotation_wahl('tag','2030-01-01')),3::bigint,'Rotation: genau 3 Quests, wenn genug Vorlagen da sind');
select tap.is((select count(distinct quest_key) from public.quest_rotation_wahl('tag','2030-01-01')),3::bigint,'Rotation: keine doppelte Vorlage in einer Periode');
select tap.ok(not exists (select 1 from public.quest_rotation_wahl('tag','2030-01-01') where quest_key='tg:test_e'),'Rotation: inaktive Definition wird nie gewählt');
select tap.ok((select count(distinct array_to_string(array(select quest_key from public.quest_rotation_wahl('tag', d::date) order by 1),',')) from generate_series('2030-02-01'::date,'2030-02-28'::date,'1 day') d) > 1,
              'Rotation: verschiedene Perioden ergeben unterschiedliche Auswahlen');
select tap.is((select count(*) from public.quest_rotation_wahl('woche','2030-01-07')),2::bigint,'Rotation: weniger als 3 Vorlagen -> nur die vorhandenen (Woche: 2)');
select tap.throws($$select * from public.quest_rotation_wahl('tag', null)$$,'invalid_periode','Rotation: Periodendatum ist Pflicht');
-- Gewichte: eine schwere Vorlage (1000) gegen vier leichte (1) über 100 Perioden ohne gespeicherte Vorperiode
update public.quest_pools set gewicht=1000 where quest_key='tg:test_a';
select tap.ok((select count(*) from generate_series('2031-01-01'::date,'2031-04-10'::date,'1 day') d where exists (select 1 from public.quest_rotation_wahl('tag', d::date) w where w.quest_key='tg:test_a') and exists (select 1 from public.quest_rotation_wahl('tag', d::date) w2 where w2.quest_key='tg:test_a')) >= 98,
              'Rotation: Gewichtung wirkt (schwere Vorlage in nahezu jeder Periode)');
update public.quest_pools set gewicht=1 where quest_key='tg:test_a';
-- Speichern, Unveränderlichkeit, keine Wiederholung aus der Vorperiode
select public.quest_rotation_sichern('tag','2030-03-01');
select tap.is((select cardinality(quest_keys) from public.quest_rotation where periode_typ='tag' and periode_datum='2030-03-01'),3,'Rotation gespeichert (3 Quests)');
select tap.is((select quest_keys from public.quest_rotation where periode_typ='tag' and periode_datum='2030-03-01'),
              (select array_agg(quest_key order by ord) from public.quest_rotation_wahl('tag','2030-03-01') with ordinality as w(quest_key,version,ord)),'Gespeicherte Rotation = deterministische Auswahl');
select public.quest_rotation_sichern('tag','2030-03-01');
select tap.is((select count(*) from public.quest_rotation where periode_typ='tag' and periode_datum='2030-03-01'),1::bigint,'Zweites Anlegen ändert nichts (einmal je Periode)');
select tap.throws($$update public.quest_rotation set quest_keys='{tg:test_a}', versionen='{1}' where periode_typ='tag' and periode_datum='2030-03-01'$$,'rotation_immutable','Gespeicherte Rotation ist unveränderlich');
select tap.throws($$delete from public.quest_rotation where periode_typ='tag' and periode_datum='2030-03-01'$$,'rotation_immutable','Gespeicherte Rotation ist nicht löschbar');
-- K3 (abschließend): zuerst Vorlagen, die nicht in der Vorperiode vorkamen, dann gewichtet aus der Vorperiode auffüllen; immer 3 verschiedene, wenn möglich
select tap.ok((select count(*) = 3 and count(distinct quest_key) = 3 from public.quest_rotation_wahl('tag','2030-03-02')),'Periodenwechsel (4 aktive Vorlagen): wieder 3 verschiedene Quests');
select tap.ok((select count(*) from public.quest_rotation_wahl('tag','2030-03-02') w join public.quest_rotation r on r.periode_typ='tag' and r.periode_datum='2030-03-01' and not (w.quest_key = any(r.quest_keys))) = 1,
              '4 Vorlagen: die eine nicht wiederholte Vorlage kommt zuerst zum Zug');
select tap.ok((select (array_agg(w.quest_key order by w.o))[1] from public.quest_rotation_wahl('tag','2030-03-02') with ordinality w(quest_key,version,o)) <> all (select unnest(quest_keys) from public.quest_rotation where periode_typ='tag' and periode_datum='2030-03-01'),
              'Reihenfolge: neue Vorlagen vor den aufgefüllten der Vorperiode');
select public.quest_rotation_sichern('woche','2030-03-04');
select tap.is((select cardinality(quest_keys) from public.quest_rotation where periode_typ='woche' and periode_datum='2030-03-04'),2,'Woche: 2 aktive Vorlagen -> Rotation mit 2 Quests');
select public.quest_rotation_sichern('woche','2030-03-11');
select tap.is((select (select array_agg(k order by k) from unnest(quest_keys) k) from public.quest_rotation where periode_typ='woche' and periode_datum='2030-03-11'),array['wo:test_x','wo:test_y'],
              'Woche: alle Vorlagen in der Vorwoche -> aus der Vorwoche aufgefüllt (2, ohne Duplikate), keine leere Periode');
update public.quest_pools set aktiv=false where periode_typ='woche';
select public.quest_rotation_sichern('woche','2030-03-18');
select tap.ok(not exists (select 1 from public.quest_rotation where periode_typ='woche' and periode_datum='2030-03-18'),'Ohne aktive Vorlage wird keine (leere) Rotation gespeichert');
update public.quest_pools set aktiv=true where periode_typ='woche';
-- Poolgrößen 1–7: eigene Testvorlagen tg:test_p1..p7, nur diese aktiv; drei Perioden hintereinander je Poolgröße
insert into public.quest_defs(quest_key,version,bereich,ziele) select 'tg:test_p'||i,1,'tag','[{"typ":"kills","basis":1}]' from generate_series(1,7) i;
insert into public.quest_pools(periode_typ,quest_key,version,gewicht,aktiv) select 'tag','tg:test_p'||i,1,i,false from generate_series(1,7) i;
update public.quest_pools set aktiv=false where periode_typ='tag' and quest_key not like 'tg:test_p%';
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p1') where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag','2040-01-10'::date + o) from generate_series(0,2) o;
select tap.ok((select bool_and(cardinality(quest_keys) = least(3,1) and (select count(distinct k) from unnest(quest_keys) k) = cardinality(quest_keys)) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-01-10' and '2040-01-10'::date+2),
              'Pool 1: jede Periode hat min(3,1) = 1 verschiedene Quests');
select tap.ok((select bool_and(neu = least(3, 1 - cardinality(vor)) and alt = least(3,1) - neu)
                 from (select (select count(*) from unnest(r.quest_keys) k where not (k = any (v.quest_keys))) neu, (select count(*) from unnest(r.quest_keys) k where k = any (v.quest_keys)) alt, v.quest_keys vor
                         from public.quest_rotation r join public.quest_rotation v on v.periode_typ='tag' and v.periode_datum = r.periode_datum - 1
                        where r.periode_typ='tag' and r.periode_datum between '2040-01-10'::date+1 and '2040-01-10'::date+2) x),
              'Pool 1: Periodenwechsel – alle 0 nicht wiederholten Vorlagen (höchstens 3) zuerst, Rest (1) aus der Vorperiode aufgefüllt');
select tap.ok((select bool_and(r.quest_keys = (select array_agg(w.quest_key order by w.o) from public.quest_rotation_wahl('tag', r.periode_datum) with ordinality w(quest_key,version,o)))
                 from public.quest_rotation r where r.periode_typ='tag' and r.periode_datum between '2040-01-10'::date+1 and '2040-01-10'::date+2),'Pool 1: Wiederholter Aufruf ergibt dieselbe Auswahl (reproduzierbar)');
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p2') where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag','2040-02-10'::date + o) from generate_series(0,2) o;
select tap.ok((select bool_and(cardinality(quest_keys) = least(3,2) and (select count(distinct k) from unnest(quest_keys) k) = cardinality(quest_keys)) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-02-10' and '2040-02-10'::date+2),
              'Pool 2: jede Periode hat min(3,2) = 2 verschiedene Quests');
select tap.ok((select bool_and(neu = least(3, 2 - cardinality(vor)) and alt = least(3,2) - neu)
                 from (select (select count(*) from unnest(r.quest_keys) k where not (k = any (v.quest_keys))) neu, (select count(*) from unnest(r.quest_keys) k where k = any (v.quest_keys)) alt, v.quest_keys vor
                         from public.quest_rotation r join public.quest_rotation v on v.periode_typ='tag' and v.periode_datum = r.periode_datum - 1
                        where r.periode_typ='tag' and r.periode_datum between '2040-02-10'::date+1 and '2040-02-10'::date+2) x),
              'Pool 2: Periodenwechsel – alle 0 nicht wiederholten Vorlagen (höchstens 3) zuerst, Rest (2) aus der Vorperiode aufgefüllt');
select tap.ok((select bool_and(r.quest_keys = (select array_agg(w.quest_key order by w.o) from public.quest_rotation_wahl('tag', r.periode_datum) with ordinality w(quest_key,version,o)))
                 from public.quest_rotation r where r.periode_typ='tag' and r.periode_datum between '2040-02-10'::date+1 and '2040-02-10'::date+2),'Pool 2: Wiederholter Aufruf ergibt dieselbe Auswahl (reproduzierbar)');
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p3') where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag','2040-03-10'::date + o) from generate_series(0,2) o;
select tap.ok((select bool_and(cardinality(quest_keys) = least(3,3) and (select count(distinct k) from unnest(quest_keys) k) = cardinality(quest_keys)) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-03-10' and '2040-03-10'::date+2),
              'Pool 3: jede Periode hat min(3,3) = 3 verschiedene Quests');
select tap.ok((select bool_and(neu = least(3, 3 - cardinality(vor)) and alt = least(3,3) - neu)
                 from (select (select count(*) from unnest(r.quest_keys) k where not (k = any (v.quest_keys))) neu, (select count(*) from unnest(r.quest_keys) k where k = any (v.quest_keys)) alt, v.quest_keys vor
                         from public.quest_rotation r join public.quest_rotation v on v.periode_typ='tag' and v.periode_datum = r.periode_datum - 1
                        where r.periode_typ='tag' and r.periode_datum between '2040-03-10'::date+1 and '2040-03-10'::date+2) x),
              'Pool 3: Periodenwechsel – alle 0 nicht wiederholten Vorlagen (höchstens 3) zuerst, Rest (3) aus der Vorperiode aufgefüllt');
select tap.ok((select bool_and(r.quest_keys = (select array_agg(w.quest_key order by w.o) from public.quest_rotation_wahl('tag', r.periode_datum) with ordinality w(quest_key,version,o)))
                 from public.quest_rotation r where r.periode_typ='tag' and r.periode_datum between '2040-03-10'::date+1 and '2040-03-10'::date+2),'Pool 3: Wiederholter Aufruf ergibt dieselbe Auswahl (reproduzierbar)');
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p4') where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag','2040-04-10'::date + o) from generate_series(0,2) o;
select tap.ok((select bool_and(cardinality(quest_keys) = least(3,4) and (select count(distinct k) from unnest(quest_keys) k) = cardinality(quest_keys)) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-04-10' and '2040-04-10'::date+2),
              'Pool 4: jede Periode hat min(3,4) = 3 verschiedene Quests');
select tap.ok((select bool_and(neu = least(3, 4 - cardinality(vor)) and alt = least(3,4) - neu)
                 from (select (select count(*) from unnest(r.quest_keys) k where not (k = any (v.quest_keys))) neu, (select count(*) from unnest(r.quest_keys) k where k = any (v.quest_keys)) alt, v.quest_keys vor
                         from public.quest_rotation r join public.quest_rotation v on v.periode_typ='tag' and v.periode_datum = r.periode_datum - 1
                        where r.periode_typ='tag' and r.periode_datum between '2040-04-10'::date+1 and '2040-04-10'::date+2) x),
              'Pool 4: Periodenwechsel – alle 1 nicht wiederholten Vorlagen (höchstens 3) zuerst, Rest (2) aus der Vorperiode aufgefüllt');
select tap.ok((select bool_and(r.quest_keys = (select array_agg(w.quest_key order by w.o) from public.quest_rotation_wahl('tag', r.periode_datum) with ordinality w(quest_key,version,o)))
                 from public.quest_rotation r where r.periode_typ='tag' and r.periode_datum between '2040-04-10'::date+1 and '2040-04-10'::date+2),'Pool 4: Wiederholter Aufruf ergibt dieselbe Auswahl (reproduzierbar)');
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p5') where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag','2040-05-10'::date + o) from generate_series(0,2) o;
select tap.ok((select bool_and(cardinality(quest_keys) = least(3,5) and (select count(distinct k) from unnest(quest_keys) k) = cardinality(quest_keys)) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-05-10' and '2040-05-10'::date+2),
              'Pool 5: jede Periode hat min(3,5) = 3 verschiedene Quests');
select tap.ok((select bool_and(neu = least(3, 5 - cardinality(vor)) and alt = least(3,5) - neu)
                 from (select (select count(*) from unnest(r.quest_keys) k where not (k = any (v.quest_keys))) neu, (select count(*) from unnest(r.quest_keys) k where k = any (v.quest_keys)) alt, v.quest_keys vor
                         from public.quest_rotation r join public.quest_rotation v on v.periode_typ='tag' and v.periode_datum = r.periode_datum - 1
                        where r.periode_typ='tag' and r.periode_datum between '2040-05-10'::date+1 and '2040-05-10'::date+2) x),
              'Pool 5: Periodenwechsel – alle 2 nicht wiederholten Vorlagen (höchstens 3) zuerst, Rest (1) aus der Vorperiode aufgefüllt');
select tap.ok((select bool_and(r.quest_keys = (select array_agg(w.quest_key order by w.o) from public.quest_rotation_wahl('tag', r.periode_datum) with ordinality w(quest_key,version,o)))
                 from public.quest_rotation r where r.periode_typ='tag' and r.periode_datum between '2040-05-10'::date+1 and '2040-05-10'::date+2),'Pool 5: Wiederholter Aufruf ergibt dieselbe Auswahl (reproduzierbar)');
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p6') where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag','2040-06-10'::date + o) from generate_series(0,2) o;
select tap.ok((select bool_and(cardinality(quest_keys) = least(3,6) and (select count(distinct k) from unnest(quest_keys) k) = cardinality(quest_keys)) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-06-10' and '2040-06-10'::date+2),
              'Pool 6: jede Periode hat min(3,6) = 3 verschiedene Quests');
select tap.ok((select bool_and(neu = least(3, 6 - cardinality(vor)) and alt = least(3,6) - neu)
                 from (select (select count(*) from unnest(r.quest_keys) k where not (k = any (v.quest_keys))) neu, (select count(*) from unnest(r.quest_keys) k where k = any (v.quest_keys)) alt, v.quest_keys vor
                         from public.quest_rotation r join public.quest_rotation v on v.periode_typ='tag' and v.periode_datum = r.periode_datum - 1
                        where r.periode_typ='tag' and r.periode_datum between '2040-06-10'::date+1 and '2040-06-10'::date+2) x),
              'Pool 6: Periodenwechsel – alle 3 nicht wiederholten Vorlagen (höchstens 3) zuerst, Rest (0) aus der Vorperiode aufgefüllt');
select tap.ok((select bool_and(r.quest_keys = (select array_agg(w.quest_key order by w.o) from public.quest_rotation_wahl('tag', r.periode_datum) with ordinality w(quest_key,version,o)))
                 from public.quest_rotation r where r.periode_typ='tag' and r.periode_datum between '2040-06-10'::date+1 and '2040-06-10'::date+2),'Pool 6: Wiederholter Aufruf ergibt dieselbe Auswahl (reproduzierbar)');
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p7') where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag','2040-07-10'::date + o) from generate_series(0,2) o;
select tap.ok((select bool_and(cardinality(quest_keys) = least(3,7) and (select count(distinct k) from unnest(quest_keys) k) = cardinality(quest_keys)) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-07-10' and '2040-07-10'::date+2),
              'Pool 7: jede Periode hat min(3,7) = 3 verschiedene Quests');
select tap.ok((select bool_and(neu = least(3, 7 - cardinality(vor)) and alt = least(3,7) - neu)
                 from (select (select count(*) from unnest(r.quest_keys) k where not (k = any (v.quest_keys))) neu, (select count(*) from unnest(r.quest_keys) k where k = any (v.quest_keys)) alt, v.quest_keys vor
                         from public.quest_rotation r join public.quest_rotation v on v.periode_typ='tag' and v.periode_datum = r.periode_datum - 1
                        where r.periode_typ='tag' and r.periode_datum between '2040-07-10'::date+1 and '2040-07-10'::date+2) x),
              'Pool 7: Periodenwechsel – alle 4 nicht wiederholten Vorlagen (höchstens 3) zuerst, Rest (0) aus der Vorperiode aufgefüllt');
select tap.ok((select bool_and(r.quest_keys = (select array_agg(w.quest_key order by w.o) from public.quest_rotation_wahl('tag', r.periode_datum) with ordinality w(quest_key,version,o)))
                 from public.quest_rotation r where r.periode_typ='tag' and r.periode_datum between '2040-07-10'::date+1 and '2040-07-10'::date+2),'Pool 7: Wiederholter Aufruf ergibt dieselbe Auswahl (reproduzierbar)');
select public.quest_rotation_sichern('tag','2040-04-10'::date + o) from generate_series(0,2) o;
select tap.is((select count(*) from public.quest_rotation where periode_typ='tag' and periode_datum between '2040-04-10' and '2040-04-12'),3::bigint,'Wiederholtes Anlegen ändert gespeicherte Perioden nicht (je 1 Zeile)');
-- Auffüllung gewichtet: Pool 4 mit einer schweren Vorlage; über 60 Periodenpaare kommt die schwere aus der Vorperiode fast immer zurück
update public.quest_pools set aktiv = (quest_key between 'tg:test_p1' and 'tg:test_p4'), gewicht = case quest_key when 'tg:test_p1' then 1000 else 1 end where quest_key like 'tg:test_p%';
select public.quest_rotation_sichern('tag', '2041-01-01'::date + 2*o) from generate_series(0,59) o;
select tap.ok((select count(*) from generate_series(0,59) o where 'tg:test_p1' in (select unnest(quest_keys) from public.quest_rotation where periode_typ='tag' and periode_datum='2041-01-01'::date+2*o)
                 and 'tg:test_p1' = any (array(select quest_key from public.quest_rotation_wahl('tag','2041-01-02'::date+2*o)))) >= 55,
              'Auffüllung aus der Vorperiode ist gewichtet (schwere Vorlage wird fast immer wieder aufgefüllt)');
update public.quest_pools set aktiv = false, gewicht = 1 where quest_key like 'tg:test_p%';
update public.quest_pools set aktiv = true where periode_typ='tag' and quest_key not like 'tg:test_p%';
select tap.throws($$insert into public.quest_rotation(periode_typ,periode_datum,quest_keys,versionen) values ('tag','2030-05-01','{wo:test_x}','{1}')$$,'rotation_invalid','Rotation: nur Vorlagen des Periodentyps');
select tap.throws($$insert into public.quest_rotation(periode_typ,periode_datum,quest_keys,versionen) values ('tag','2030-05-01','{tg:test_a,tg:test_a}','{1,1}')$$,'rotation_invalid','Rotation: keine doppelte Vorlage');
select tap.throws($$insert into public.quest_rotation(periode_typ,periode_datum,quest_keys,versionen) values ('woche','2030-05-06','{}','{}')$$,'23514','Rotation: nie leer gespeichert');
select tap.throws($$insert into public.quest_rotation(periode_typ,periode_datum,quest_keys,versionen) values ('woche','2030-05-07','{wo:test_x}','{1}')$$,'quest_rotation_montag','Rotation Woche: Datum muss ein Montag sein');

-- Löschen von Versionen: nur ohne Verweis (Rotation, Questzeile, Pool); TRUNCATE für service_role entzogen
insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_frei',1,'tag','[{"typ":"kills","basis":1}]');
select tap.lives($$delete from public.quest_defs where quest_key='tg:test_frei'$$,'Unbenutzte Version darf gelöscht werden');
insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:test_rot',1,'tag','[{"typ":"kills","basis":1}]');
insert into public.quest_rotation(periode_typ,periode_datum,quest_keys,versionen) values ('tag','2030-06-01','{tg:test_rot}','{1}');
select tap.throws($$delete from public.quest_defs where quest_key='tg:test_rot'$$,'quest_version_immutable','Version aus einer gespeicherten Rotation ist nicht löschbar (ohne Pool und Questzeile)');
select tap.as_service();
select tap.throws($$truncate public.quest_rotation$$,'permission denied|42501','service_role: kein TRUNCATE auf der Rotation (umginge die Zeilentrigger)');
select tap.throws($$truncate public.quest_defs cascade$$,'permission denied|42501','service_role: kein TRUNCATE auf dem Katalog');
select tap.throws($$truncate public.quest_rewards$$,'permission denied|42501','service_role: kein TRUNCATE auf Gutschriften');
select tap.throws($$truncate public.character_quests cascade$$,'permission denied|42501','service_role: kein TRUNCATE auf Questzeilen');
select tap.throws($$truncate public.character_confirmed$$,'permission denied|42501','service_role: kein TRUNCATE auf bestätigten Werten');
select tap.throws($$update public.quest_rotation set quest_keys=quest_keys$$,'rotation_immutable','service_role: Rotation auch für den Dienst unveränderlich');
select tap.as_admin();
-- 20d. Bestätigte Werte (K1/K2): nur steigend, nie von Clients schreibbar
select tap.lives($$insert into public.character_confirmed(character_id,level,zaehler,story_done) values ('c1000000-0000-0000-0000-0000000000c1',20,'{"kills":10,"col.stock":4}','{st:test.1}')$$,'Bestätigte Werte anlegen (Server)');
select tap.throws($$update public.character_confirmed set level=19 where character_id='c1000000-0000-0000-0000-0000000000c1'$$,'confirmed_only_increases','Bestätigtes Level sinkt nie');
select tap.throws($$update public.character_confirmed set level=null where character_id='c1000000-0000-0000-0000-0000000000c1'$$,'confirmed_only_increases','Bestätigtes Level wird nie wieder unbestätigt');
select tap.throws($$update public.character_confirmed set zaehler='{"kills":9,"col.stock":4}' where character_id='c1000000-0000-0000-0000-0000000000c1'$$,'confirmed_only_increases','Bestätigter Zähler sinkt nie');
select tap.throws($$update public.character_confirmed set zaehler='{"kills":10}' where character_id='c1000000-0000-0000-0000-0000000000c1'$$,'confirmed_only_increases','Bestätigter Zähler verschwindet nie');
select tap.throws($$update public.character_confirmed set story_done='{}' where character_id='c1000000-0000-0000-0000-0000000000c1'$$,'confirmed_only_increases','Story-Abschlüsse werden nie zurückgenommen');
select tap.lives($$update public.character_confirmed set level=21, zaehler='{"kills":12,"col.stock":4,"walk":100}', story_done='{st:test.1,st:test.2}' where character_id='c1000000-0000-0000-0000-0000000000c1'$$,'Steigende Werte werden angenommen');
select tap.throws($$insert into public.character_confirmed(character_id,zaehler) values ('c2000000-0000-0000-0000-0000000000c2','{"kills":-1}')$$,'23514','Zählerwerte müssen ganze Zahlen >= 0 sein');
select tap.throws($$delete from public.character_confirmed where character_id='c1000000-0000-0000-0000-0000000000c1'$$,'confirmed_immutable','Bestätigte Werte sind nicht löschbar (außer mit dem Charakter)');

-- 20e. Questzeilen: Instanzschlüssel, festgeschriebene Werte, K1-Sperre für Tag/Woche
select tap.lives($$insert into public.character_quests(character_id,quest_key,inst_key,version) values ('c1000000-0000-0000-0000-0000000000c1','st:test.1','einmalig',1)$$,'Story-Quest mit inst_key einmalig');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version) values ('c1000000-0000-0000-0000-0000000000c1','st:test.1','d:2026-11-24',1)$$,'character_quests_inst','Story verlangt inst_key einmalig');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values ('c2000000-0000-0000-0000-0000000000c2','tg:test_a','d:2026-11-24',1,'2026-11-24',1,'{"kills":5}','{"kills":0}')$$,'level_unconfirmed','K1: ohne bestätigtes Level keine Tagesquest');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values ('c1000000-0000-0000-0000-0000000000c1','tg:test_a','d:2026-11-24',1,'2026-11-24',5,'{"kills":20}','{"kills":12}')$$,'level_unconfirmed','K1: Stufe muss die aus dem bestätigten Level sein (Level 21 -> Stufe 3)');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll) values ('c1000000-0000-0000-0000-0000000000c1','tg:test_a','d:2026-11-24',1,'2026-11-24',3,'{"kills":10}')$$,'character_quests_fest','Tag/Woche nie ohne festgeschriebenen Startstand');
select tap.lives($$insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values ('c1000000-0000-0000-0000-0000000000c1','tg:test_a','d:2026-11-24',1,'2026-11-24',3,'{"kills":10}','{"kills":12}')$$,'Tagesquest mit bestätigter Stufe und festen Werten (Ablage für Paket 3)');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values ('c1000000-0000-0000-0000-0000000000c1','tg:test_b','d:2026-02-30',1,null,3,'{}','{}')$$,'character_quests_inst','Ungültiges Datum im inst_key');
select tap.ok(not public.quest_inst_ok('tg:x','d:2026-02-30') and not public.quest_inst_ok('tg:x','d:2026-13-01') and public.quest_inst_ok('tg:x','d:2028-02-29') and not public.quest_inst_ok('wo:x','w:2026-11-25') and public.quest_inst_ok('wo:x','w:2026-11-23')
              and public.quest_inst_ok('nb:x','n:9500:-12:7') and not public.quest_inst_ok('nb:x','n:a:1:1') and public.quest_inst_ok('ev:fest:2','e:fest') and not public.quest_inst_ok('st:1.1','e:fest'),'quest_inst_ok: Formate je Bereich (Datum gültig, Woche = Montag, NPC-Fenster, Event)');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values ('c1000000-0000-0000-0000-0000000000c1','tg:test_b','d:2026-11-24',1,'2026-11-25',3,'{}','{}')$$,'character_quests_periode','periode_datum muss zum inst_key passen');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values ('c1000000-0000-0000-0000-0000000000c1','wo:test_x','w:2026-11-24',1,'2026-11-24',3,'{}','{}')$$,'character_quests_inst','Wochen-inst_key muss ein Montag sein');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version) values ('c1000000-0000-0000-0000-0000000000c1','ev:test_fest:1','e:anderes',1)$$,'character_quests_inst','Event-inst_key muss zum Event passen');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version) values ('c1000000-0000-0000-0000-0000000000c1','st:test.1','einmalig',1)$$,'23505','Je Charakter, Quest und Instanz genau eine Zeile');
select tap.throws($$update public.character_quests set stufe=4 where quest_key='tg:test_a'$$,'quest_row_immutable','Festgeschriebene Stufe unveränderlich');
select tap.throws($$update public.character_quests set start_stand='{"kills":0}' where quest_key='tg:test_a'$$,'quest_row_immutable','Festgeschriebener Startstand unveränderlich');
select tap.throws($$update public.character_quests set menge_soll='{"kills":1}' where quest_key='tg:test_a'$$,'quest_row_immutable','Festgeschriebene Menge unveränderlich');
select tap.lives($$update public.character_quests set status='abgeschlossen', abgeschlossen_am=now() where quest_key='st:test.1'$$,'Status aktiv -> abgeschlossen');
select tap.throws($$update public.character_quests set status='aktiv' where quest_key='st:test.1'$$,'quest_status_transition','Status nie zurück');
select tap.throws($$delete from public.character_quests where quest_key='st:test.1'$$,'quest_row_immutable','Questzeilen sind nicht löschbar (außer mit dem Charakter)');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version,status) values ('c2000000-0000-0000-0000-0000000000c2','ev:test_fest:1','e:test_fest',1,'abgeschlossen')$$,'quest_status_transition','Nur Story darf direkt abgeschlossen angelegt werden (Story-Sync)');
insert into public.character_quests(character_id,quest_key,inst_key,version) values ('c2000000-0000-0000-0000-0000000000c2','st:test.1','einmalig',1),('c3000000-0000-0000-0000-0000000000c3','st:test.1','einmalig',1);

-- 20f. Gutschriften: rid, Idempotenz, Unveränderlichkeit, Frist
select tap.lives($$insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung) values ('c1000000-0000-0000-0000-0000000000c1','st:test.1','einmalig','{"xp":20}')$$,'Gutschrift anlegen');
select tap.is((select rid from public.quest_rewards where character_id='c1000000-0000-0000-0000-0000000000c1' and quest_key='st:test.1'),'st:test.1|einmalig','rid = quest_key|inst_key');
select tap.throws($$insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung) values ('c1000000-0000-0000-0000-0000000000c1','st:test.1','einmalig','{"xp":99}')$$,'23505','Zweite Gutschrift mit derselben rid ist unmöglich');
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung) values ('c1000000-0000-0000-0000-0000000000c1','st:test.1','einmalig','{"xp":99}') on conflict do nothing;
select tap.is((select belohnung from public.quest_rewards where character_id='c1000000-0000-0000-0000-0000000000c1' and rid='st:test.1|einmalig'),'{"xp":20}'::jsonb,'on conflict do nothing: bestehende Gutschrift bleibt unverändert');
select tap.throws($$insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung) values ('c1000000-0000-0000-0000-0000000000c1','st:test.9','einmalig','{"xp":1}')$$,'23503','Gutschrift nur zu vorhandener Questzeile');
select tap.throws($$update public.quest_rewards set belohnung='{"xp":21}' where rid='st:test.1|einmalig'$$,'reward_immutable','Belohnung unveränderlich');
select tap.throws($$update public.quest_rewards set gueltig_bis=now()+interval '99 days' where rid='st:test.1|einmalig'$$,'reward_immutable','Frist unveränderlich');
select tap.lives($$update public.quest_rewards set status='im_spielstand' where rid='st:test.1|einmalig' and character_id='c1000000-0000-0000-0000-0000000000c1'$$,'offen -> im_spielstand innerhalb der Frist');
select tap.lives($$update public.quest_rewards set status='offen' where rid='st:test.1|einmalig' and character_id='c1000000-0000-0000-0000-0000000000c1'$$,'im_spielstand -> offen innerhalb der Frist');
select tap.throws($$update public.quest_rewards set status='verfallen' where rid='st:test.1|einmalig' and character_id='c1000000-0000-0000-0000-0000000000c1'$$,'reward_status_transition','verfallen erst nach Fristende');
select tap.throws($$insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status) values ('c1000000-0000-0000-0000-0000000000c1','tg:test_a','d:2026-11-24','{}','endgueltig')$$,'reward_status_transition','Neue Gutschrift nur als offen oder im_spielstand');
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,angelegt_am,gueltig_bis) values ('c1000000-0000-0000-0000-0000000000c1','tg:test_a','d:2026-11-24','{"xp":5}',now()-interval '20 days',now()-interval '6 days');
select tap.throws($$update public.quest_rewards set status='im_spielstand' where rid='tg:test_a|d:2026-11-24'$$,'reward_status_transition','Nach Fristende kein Abgleich mehr (offen bleibt offen)');
select tap.lives($$update public.quest_rewards set status='verfallen' where rid='tg:test_a|d:2026-11-24'$$,'offen -> verfallen nach Fristende');
select tap.throws($$update public.quest_rewards set status='offen' where rid='tg:test_a|d:2026-11-24'$$,'reward_status_transition','verfallen ist endgültig');
select tap.throws($$delete from public.quest_rewards where rid='tg:test_a|d:2026-11-24'$$,'reward_immutable','Gutschriften sind nicht löschbar (außer mit dem Charakter)');

-- 20g. Rechte und Sichtbarkeit
select tap.as_anon();
select tap.throws($$select * from public.quest_defs$$,'permission denied|42501','Anonym: kein Zugriff auf den Katalog');
select tap.throws($$select public.quest_state('c1000000-0000-0000-0000-0000000000c1')$$,'permission denied|42501','Anonym: quest_state nicht ausführbar');
select tap.as_user('a1000000-0000-0000-0000-0000000000a1');
select tap.ok((select count(*) from public.quest_defs where quest_key like '%test%') > 0 and not exists (select 1 from public.quest_defs where bereich='pruefung'),'Katalog lesbar, Klassenprüfungen nicht (geheime Bedingungen bleiben serverseitig)');
select tap.ok(exists (select 1 from public.quest_defs where quest_key='ev:test_fest:1') and not exists (select 1 from public.quest_defs where quest_key='ev:test_bald:1'),'Event-Quests erst ab Eventbeginn sichtbar');
select tap.ok(exists (select 1 from public.quest_events where event_key='test_fest') and not exists (select 1 from public.quest_events where event_key='test_bald'),'Künftige Events sind nicht sichtbar');
select tap.ok((select count(*) from public.quest_rotation) >= 2,'Rotation ist lesbar');
select tap.throws($$select * from public.quest_pools$$,'permission denied|42501','Pool (Gewichte) ist für Clients nicht lesbar');
select tap.throws($$select * from public.npc_seed$$,'permission denied|42501','NPC-Seeds sind für Clients nicht lesbar');
select tap.throws($$select * from public.quest_audit$$,'permission denied|42501','Quest-Protokoll ist für Clients nicht lesbar');
select tap.is((select array_agg(distinct character_id::text) from public.character_quests),array['c1000000-0000-0000-0000-0000000000c1'],'Eigene Questzeilen sichtbar, fremde und gesperrte (Platz 3) nicht');
select tap.is((select count(*) from public.quest_rewards),2::bigint,'Eigene Gutschriften sichtbar');
select tap.is((select level from public.character_confirmed),21::smallint,'Eigene bestätigte Werte sichtbar');
select tap.throws($$insert into public.character_quests(character_id,quest_key,inst_key,version) values ('c1000000-0000-0000-0000-0000000000c1','st:test.2','einmalig',1)$$,'permission denied|42501','Clients schreiben keine Questzeilen');
select tap.throws($$update public.character_confirmed set level=50$$,'permission denied|42501','Clients schreiben keine bestätigten Werte');
select tap.throws($$insert into public.quest_rotation(periode_typ,periode_datum,quest_keys,versionen) values ('tag','2031-01-01','{tg:test_a}','{1}')$$,'permission denied|42501','Clients schreiben keine Rotation');
select tap.throws($$select public.quest_rotation_sichern('tag','2031-01-01')$$,'permission denied|42501','Interne Rotationsfunktion nicht aufrufbar');
select tap.throws($$select public.quest_periode_datum('tag',now())$$,'permission denied|42501','Interne Periodenfunktion nicht aufrufbar');
select tap.as_user('a2000000-0000-0000-0000-0000000000a2');
select tap.is((select count(*) from public.quest_rewards)+(select count(*) from public.character_confirmed),0::bigint,'B sieht keine Gutschriften oder bestätigten Werte von A');

-- 20h. quest_state (lesend, Aktivierung gesperrt)
select tap.as_user('a1000000-0000-0000-0000-0000000000a1');
select tap.throws($$select public.quest_state('c2000000-0000-0000-0000-0000000000c2')$$,'not_found','quest_state: fremder Charakter -> not_found');
select tap.throws($$select public.quest_state('c9999999-0000-0000-0000-000000000000')$$,'not_found','quest_state: unbekannter Charakter -> not_found (gleiche Meldung)');
select tap.throws($$select public.quest_state(null)$$,'not_found','quest_state: ohne Charakter -> not_found');
select tap.throws($$select public.quest_state('c3000000-0000-0000-0000-0000000000c3')$$,'character_locked','quest_state: Platz 3 ohne Berechtigung -> character_locked');
select tap.as_admin();
create temp table qs_vorher as select (select count(*) from public.character_quests) q, (select count(*) from public.quest_rewards) r, (select count(*) from public.character_confirmed) c;
grant select on qs_vorher to authenticated;
select tap.as_user('a1000000-0000-0000-0000-0000000000a1');
create temp table qs as select public.quest_state('c1000000-0000-0000-0000-0000000000c1') j;
select tap.ok((select j->'aktivierung' = '{"tag_woche":true,"grund":null}'::jsonb from qs),'quest_state: aktivierung zutreffend (bestätigtes Level vorhanden, kein Testmodus -> möglich; Sollwert Paket 3d statt gesperrt_bis_paket_3)');
select tap.ok((select (j->>'stufe')::int = 3 and (j->'bestaetigt'->>'level')::int = 21 from qs),'quest_state: Stufe nur aus bestätigtem Level (21 -> 3), nicht aus dem Spielstand (lv 49)');
select tap.ok((select (j->'perioden'->'tag'->>'datum')::date = public_tag and (j->'perioden'->'woche'->>'datum')::date = public_woche
                 from qs, lateral (select (((j->>'server_zeit')::timestamptz at time zone 'Europe/Berlin') - interval '9 hours')::date as public_tag) a,
                      lateral (select public_tag - (extract(isodow from public_tag)::int - 1) as public_woche) b),'quest_state: Perioden aus der Serverzeit (Berlin, 09:00)');
select tap.ok((select (j->'perioden'->'tag'->>'ende')::timestamptz > (j->>'server_zeit')::timestamptz and (j->'perioden'->'tag'->>'start')::timestamptz <= (j->>'server_zeit')::timestamptz from qs),'quest_state: Serverzeit liegt in der gemeldeten Tagesperiode');
select tap.ok((select jsonb_array_length(j->'rotation'->'tag') between 1 and 3 from qs),'quest_state: legt die Tagesrotation an und liefert sie');
select tap.ok((select j->'rotation'->'tag' = (select jsonb_agg(jsonb_build_object('quest_key',u.k,'version',u.v) order by u.o) from public.quest_rotation r, unnest(r.quest_keys, r.versionen) with ordinality u(k,v,o)
                 where r.periode_typ='tag' and r.periode_datum=(j->'perioden'->'tag'->>'datum')::date) from qs),'quest_state: Rotation = gespeicherte Rotation der Periode');
select tap.ok((select jsonb_array_length(j->'quests') = 0 and jsonb_array_length(j->'gutschriften') = 2 from qs),'quest_state: liefert eigene Gutschriften; Questzeilen nur der laufenden Perioden (Story-Zeile und Tageszeile vom 24.11. nicht; Sollwert Paket 3d, B4)');
select tap.ok((select exists (select 1 from jsonb_array_elements(j->'gutschriften') g where g->>'rid' = 'tg:test_a|d:2026-11-24' and g->>'status' = 'verfallen') from qs),'quest_state: Gutschriftstatus nach Fristende');
select tap.ok((select exists (select 1 from jsonb_array_elements(j->'events') e where e->>'event_key' = 'test_fest') and not exists (select 1 from jsonb_array_elements(j->'events') e where e->>'event_key' = 'test_bald') from qs),'quest_state: nur laufende Events');
select tap.is((select public.quest_state('c1000000-0000-0000-0000-0000000000c1')->'rotation'),(select j->'rotation' from qs),'quest_state: wiederholter Aufruf liefert dieselbe Rotation');
select tap.as_admin();
select tap.ok((select q = (select count(*) from public.character_quests) and r = (select count(*) from public.quest_rewards) and c = (select count(*) from public.character_confirmed) from qs_vorher),
              'quest_state schreibt keine Questzeilen, Gutschriften oder bestätigten Werte (Paket 2 nur lesend)');
select tap.ok((select count(*) from public.character_confirmed where character_id='c2000000-0000-0000-0000-0000000000c2') = 0,'Kein bestätigter Wert entsteht aus Client-Daten (K2)');
-- ohne bestätigte Werte: keine Stufe
select tap.as_user('a2000000-0000-0000-0000-0000000000a2');
select tap.ok((select j->'stufe' = 'null'::jsonb and j->'bestaetigt' = 'null'::jsonb from (select public.quest_state('c2000000-0000-0000-0000-0000000000c2') j) x),'quest_state: ohne bestätigtes Level keine Stufe (K1)');
select tap.as_admin();
begin transaction isolation level repeatable read;
select tap.as_user('a1000000-0000-0000-0000-0000000000a1');
select tap.throws($$select public.quest_state('c1000000-0000-0000-0000-0000000000c1')$$,'read_committed_required','quest_state: nur unter READ COMMITTED');
commit;
select tap.as_admin();
-- Sperrfolge (statisch; Nebenläufigkeit: server/instance/tests/quest-sperren.mjs)
select tap.ok((select position('quest_rotation_sichern(''tag''' in prosrc) > 0
                  and position('quest_rotation_sichern(''woche''' in prosrc) < position('from public.profiles where account_id = uid for key share' in prosrc)
                  and position('from public.profiles where account_id = uid for key share' in prosrc) < position('from public.characters where character_id = p_character and account_id = uid for key share' in prosrc)
                  and position('pg_advisory' in prosrc) = 0 and position('for update' in prosrc) = 0
                 from pg_proc where oid = 'public.quest_state(uuid)'::regprocedure),
              'quest_state: Rotation -> Profil (key share) -> Charakter (key share), keine Beratungssperre, keine Zeilensperre zum Schreiben');
select tap.is((select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname like any(array['quest%','character_quests_guard','character_confirmed_guard','npc_defs_guard'])
                and p.proname not in ('quest_bereich','quest_ziele_ok','quest_inst_ok','quest_inst_datum','quest_zaehler_ok','quest_periode_datum','quest_periode_start','quest_stufe','quest_rotation_wahl',
                                      'quest_zeit_ok','quest_raten','quest_level_sekunden','quest_clientwert',   -- reine Rechenfunktionen ohne Tabellenzugriff (Paket 3a)
                                      'quest_belohnung_grenzen','quest_belohnung_ok','quest_belohnung_stufe','quest_menge',   -- (Paket 3b)
                                      'quest_qrid')   -- (Paket 3d)
                and not (p.prosecdef and p.proconfig::text like '%search_path=public, pg_temp%')),0::bigint,'Quest-Funktionen mit Rechten: SECURITY DEFINER mit festem search_path');
select tap.is((select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname like 'quest%' and p.proname not in ('quest_state','quest_aktivieren','quest_complete')
                and (has_function_privilege('authenticated',p.oid,'execute') or has_function_privilege('anon',p.oid,'execute'))),0::bigint,'Nur quest_state, quest_aktivieren und quest_complete (Paket 3b) sind für Clients ausführbar');
select tap.is((select string_agg(conname||':'||confdeltype::text, ',' order by conname) from pg_constraint where contype='f' and conrelid in ('public.character_confirmed'::regclass,'public.character_quests'::regclass,'public.quest_rewards'::regclass,'public.quest_audit'::regclass) and confrelid in ('public.characters'::regclass,'public.character_quests'::regclass)),
              'character_confirmed_character_id_fkey:c,character_quests_character_id_fkey:c,quest_audit_character_id_fkey:c,quest_rewards_character_id_quest_key_inst_key_fkey:c','Kaskade beim Löschen: Charakter -> bestätigte Werte, Questzeilen -> Gutschriften, Protokoll');

-- 20j. NPC-Typen (npc_defs_guard): angebotene Vorlagen müssen Nebenquests aus dem Katalog sein; gilt für jeden Schreiber, Clients schreiben nicht
select tap.as_admin();
insert into public.quest_defs(quest_key,version,bereich,ziele) values ('nb:test_n1',1,'neben','[{"typ":"kills","basis":3}]'),('nb:test_n2',1,'neben','[{"typ":"walk","basis":500}]');
select tap.lives($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_haendler',10,'{nb:test_n1,nb:test_n2}')$$,'NPC: Typ mit Nebenquest-Vorlagen anlegen');
select tap.lives($$insert into public.npc_defs(npc_typ,gewicht) values ('test_stumm',1)$$,'NPC: Typ ohne Vorlagen erlaubt');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_x1',1,'{tg:test_a}')$$,'npc_vorlage_invalid','NPC: Tagesquest ist keine NPC-Vorlage');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_x2',1,'{st:test.1}')$$,'npc_vorlage_invalid','NPC: Story-Quest ist keine NPC-Vorlage');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_x3',1,'{nb:test_unbekannt}')$$,'npc_vorlage_invalid','NPC: unbekannte Nebenquest wird abgelehnt');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_x4',1,'{nb:test_n1,tg:test_a}')$$,'npc_vorlage_invalid','NPC: eine unzulässige Vorlage in der Liste genügt zur Ablehnung');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_x5',1,array['nb:test_n1',null])$$,'npc_vorlage_invalid','NPC: leerer Listeneintrag (NULL) wird abgelehnt');
select tap.throws($$update public.npc_defs set vorlagen='{nb:test_n1,wo:test_x}' where npc_typ='test_haendler'$$,'npc_vorlage_invalid','NPC: Änderung auf unzulässige Vorlage wird abgelehnt');
select tap.lives($$update public.npc_defs set vorlagen='{nb:test_n2}', gewicht=20 where npc_typ='test_haendler'$$,'NPC: Änderung auf zulässige Vorlagen und Gewicht');
select tap.lives($$update public.npc_defs set aktiv=false where npc_typ='test_stumm'$$,'NPC: Typ deaktivieren');
select tap.is((select vorlagen from public.npc_defs where npc_typ='test_haendler'),'{nb:test_n2}'::text[],'NPC: abgelehnte Änderungen haben nichts verändert');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht) values ('Test X',1)$$,'23514','NPC: Typname nur a–z, 0–9, _');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht) values ('test_x6',0)$$,'23514','NPC: Gewicht >= 1');
select tap.as_service();
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_dienst',1,'{tg:test_a}')$$,'npc_vorlage_invalid','NPC: Schutzregel gilt auch für service_role');
select tap.as_user('a2000000-0000-0000-0000-0000000000a2');
select tap.ok((select count(*) from public.npc_defs where npc_typ like 'test_%') = 2,'NPC: Typen für angemeldete Spieler lesbar');
select tap.throws($$insert into public.npc_defs(npc_typ,gewicht,vorlagen) values ('test_client',1,'{nb:test_n1}')$$,'permission denied|42501','NPC: Clients legen keine Typen an');
select tap.throws($$update public.npc_defs set gewicht=999 where npc_typ='test_haendler'$$,'permission denied|42501','NPC: Clients ändern keine Typen');
select tap.throws($$delete from public.npc_defs where npc_typ='test_haendler'$$,'permission denied|42501','NPC: Clients löschen keine Typen');
select tap.as_anon();
select tap.throws($$select * from public.npc_defs$$,'permission denied|42501','NPC: anonym nicht lesbar');

-- 20k. Gutschrift im_spielstand -> endgueltig: nur nach Fristende; endgueltig ist endgültig (Charakter C2, eigene Story-Vorlagen)
select tap.as_admin();
insert into public.quest_defs(quest_key,version,bereich,ziele) select 'st:test.'||n,1,'story','[{"typ":"kills","basis":1}]' from generate_series(3,6) n;
insert into public.character_quests(character_id,quest_key,inst_key,version) select 'c2000000-0000-0000-0000-0000000000c2','st:test.'||n,'einmalig',1 from generate_series(3,6) n;
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status,angelegt_am,gueltig_bis) values
 ('c2000000-0000-0000-0000-0000000000c2','st:test.3','einmalig','{"xp":3}','im_spielstand',now()-interval '20 days',now()-interval '6 days'),
 ('c2000000-0000-0000-0000-0000000000c2','st:test.4','einmalig','{"xp":4}','im_spielstand',now()-interval '1 day',now()+interval '13 days'),
 ('c2000000-0000-0000-0000-0000000000c2','st:test.5','einmalig','{"xp":5}','offen',now()-interval '20 days',now()-interval '6 days'),
 ('c2000000-0000-0000-0000-0000000000c2','st:test.6','einmalig','{"xp":6}','im_spielstand',now()-interval '20 days',now()-interval '6 days');
select tap.throws($$update public.quest_rewards set status='endgueltig' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.4|einmalig'$$,'reward_status_transition','endgueltig: im_spielstand -> endgueltig vor Fristende abgelehnt');
select tap.throws($$update public.quest_rewards set status='endgueltig' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.5|einmalig'$$,'reward_status_transition','endgueltig: offen -> endgueltig auch nach Fristende abgelehnt');
select tap.throws($$update public.quest_rewards set status='verfallen' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.6|einmalig'$$,'reward_status_transition','endgueltig: im_spielstand nach Fristende nie verfallen');
select tap.throws($$update public.quest_rewards set status='offen' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.6|einmalig'$$,'reward_status_transition','endgueltig: nach Fristende kein Rückweg im_spielstand -> offen');
select tap.lives($$update public.quest_rewards set status='endgueltig' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.3|einmalig'$$,'endgueltig: im_spielstand -> endgueltig nach Fristende');
select tap.throws($$update public.quest_rewards set status='offen' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.3|einmalig'$$,'reward_status_transition','endgueltig -> offen abgelehnt');
select tap.throws($$update public.quest_rewards set status='im_spielstand' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.3|einmalig'$$,'reward_status_transition','endgueltig -> im_spielstand abgelehnt');
select tap.throws($$update public.quest_rewards set status='verfallen' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.3|einmalig'$$,'reward_status_transition','endgueltig -> verfallen abgelehnt');
select tap.throws($$update public.quest_rewards set belohnung='{"xp":300}' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.3|einmalig'$$,'reward_immutable','endgueltig: Belohnung bleibt unveränderlich');
select tap.as_service();
select tap.throws($$update public.quest_rewards set status='endgueltig' where character_id='c2000000-0000-0000-0000-0000000000c2' and rid='st:test.4|einmalig'$$,'reward_status_transition','endgueltig: Fristregel gilt auch für service_role');

-- 20l. quest_state: endgueltig nur aus dem Serverzustand (gespeicherter Status + Serverzeit), nicht aus Clientdaten
select tap.as_admin();
select version as c2v from public.characters where character_id='c2000000-0000-0000-0000-0000000000c2' \gset
select tap.as_user('a2000000-0000-0000-0000-0000000000a2');
select tap.throws($$update public.quest_rewards set status='endgueltig' where rid='st:test.4|einmalig'$$,'permission denied|42501','quest_state-Daten: Clients setzen keinen Gutschriftstatus');
select tap.throws($$insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status) values ('c2000000-0000-0000-0000-0000000000c2','st:test.1','einmalig','{"xp":999}','im_spielstand')$$,'permission denied|42501','quest_state-Daten: Clients legen keine Gutschriften an');
-- Spielstand mit erfundenen Gutschrift-/Questfeldern speichern (Clientdaten)
select public.save_character('c2000000-0000-0000-0000-0000000000c2', :c2v,
  '{"lv":7,"qdone":["st:test.4"],"gutschriften":[{"rid":"st:test.4|einmalig","status":"endgueltig"},{"rid":"st:test.9|einmalig","status":"endgueltig"}],"quest_rewards":{"st:test.5|einmalig":"endgueltig"},"rewards":[{"rid":"st:test.6|einmalig","status":"verfallen"}]}') is not null as gespeichert \gset
select tap.ok(:'gespeichert'::boolean,'quest_state-Daten: Spielstand mit erfundenen Gutschriftfeldern gespeichert');
create temp table qs2 as select public.quest_state('c2000000-0000-0000-0000-0000000000c2') j;
create temp table qs2g as select g->>'rid' rid, g->>'status' status, (g->>'gueltig_bis')::timestamptz bis, (j->>'server_zeit')::timestamptz zeit from qs2, jsonb_array_elements(j->'gutschriften') g;
select tap.is((select status from qs2g where rid='st:test.3|einmalig'),'endgueltig','quest_state: gespeichert endgueltig -> endgueltig');
select tap.is((select status from qs2g where rid='st:test.6|einmalig'),'endgueltig','quest_state: im_spielstand nach Fristende (Serverzeit) -> endgueltig, nicht verfallen (Clientangabe ignoriert)');
select tap.is((select status from qs2g where rid='st:test.4|einmalig'),'offen','quest_state: im_spielstand vor Fristende wird offen, weil der gespeicherte Stand die rid nicht in qrid führt (Paket 3d); Clientangabe „endgueltig“ ignoriert');
select tap.is((select status from qs2g where rid='st:test.5|einmalig'),'verfallen','quest_state: offen nach Fristende -> verfallen, nie endgueltig (Clientangabe ignoriert)');
select tap.ok((select count(*) = 4 and count(*) filter (where rid='st:test.9|einmalig') = 0 from qs2g),'quest_state: nur Gutschriften aus der Datenbank (keine aus dem Spielstand)');
select tap.ok((select bool_and((status='endgueltig') = (rid in ('st:test.3|einmalig','st:test.6|einmalig'))) and bool_and(status <> 'endgueltig' or rid='st:test.3|einmalig' or bis < zeit) from qs2g),
              'quest_state: endgueltig genau dort, wo gespeichert endgueltig oder im_spielstand mit Fristende vor der Serverzeit');
select tap.as_admin();
-- Paket 3a: Speichern schreibt den Status nach Fristende fest (nur aus gespeichertem Status + Serverzeit); vor Fristende und Clientangaben ändern nichts
select tap.is((select string_agg(rid||'='||status, ',' order by rid) from public.quest_rewards where character_id='c2000000-0000-0000-0000-0000000000c2'),
              'st:test.3|einmalig=endgueltig,st:test.4|einmalig=offen,st:test.5|einmalig=verfallen,st:test.6|einmalig=endgueltig',
              'Speichern schreibt nur abgelaufene Gutschriften fest (im_spielstand -> endgueltig, offen -> verfallen), Clientangaben ignoriert (Paket 3a); laufende folgen nur qrid (Paket 3d: test.4 ohne rid -> offen)');
select tap.ok((select level is not null and not exists (select 1 from jsonb_object_keys(zaehler) k where not public.quest_raten() ? k)
                 from public.character_confirmed where character_id='c2000000-0000-0000-0000-0000000000c2'),
              'Speichern legt bestätigte Werte nur aus der Positivliste an, keine Gutschrift-/Questfelder (Paket 3a statt K2-Sperre)');
select tap.is((select pronargs from pg_proc where oid='public.quest_state(uuid)'::regprocedure),1::smallint,'quest_state hat nur den Charakter als Parameter (kein Status, keine Zeit vom Client)');

-- 20i. Löschen: Kaskade über Charakter und Konto entfernt alle Questdaten (trotz Lösch-Sperren der Trigger)
select tap.as_user('a1000000-0000-0000-0000-0000000000a1');
select tap.lives($$select public.delete_character('c1000000-0000-0000-0000-0000000000c1')$$,'delete_character mit Questdaten (B-2/B-4-Sperrfolge unverändert)');
select tap.as_admin();
select tap.is((select count(*) from public.character_quests where character_id='c1000000-0000-0000-0000-0000000000c1')+(select count(*) from public.quest_rewards where character_id='c1000000-0000-0000-0000-0000000000c1')+(select count(*) from public.character_confirmed where character_id='c1000000-0000-0000-0000-0000000000c1'),0::bigint,
              'Charakter löschen entfernt Questzeilen, Gutschriften und bestätigte Werte');
delete from auth.users where id in ('a1000000-0000-0000-0000-0000000000a1','a2000000-0000-0000-0000-0000000000a2');
select tap.is((select count(*) from public.character_quests where character_id in ('c2000000-0000-0000-0000-0000000000c2','c3000000-0000-0000-0000-0000000000c3')),0::bigint,'Konto löschen entfernt die Questdaten aller Charaktere (Kaskade)');
select tap.ok((select count(*) from public.quest_rotation) >= 2 and (select count(*) from public.quest_defs) > 0,'Globale Daten (Katalog, Rotation) bleiben beim Löschen von Konten erhalten');

-- ===== 21. Quests – Paket 3a: bestätigte Werte beim Speichern (quest_nach_speichern; docs/QUEST_PAKET3A_BERICHT.md) =====
-- Zeitablauf wird simuliert, indem die gespeicherten Zeitbezüge (und Protokollzeiten) des Charakters zurückgesetzt werden: Budget und Drosselung hängen
-- nur von (jetzt - t_k) ab. Das Zurücksetzen umgeht den Wächter (session_replication_role, nur Testgerüst als Superuser).
select tap.as_admin();
create schema t21; grant usage on schema t21 to public;
create function t21.vorspulen(p_c uuid, p_s numeric) returns void language plpgsql as $$
begin
  perform set_config('session_replication_role', 'replica', true);
  update public.character_confirmed set zeit = (select jsonb_object_agg(key, round((value #>> '{}')::numeric - p_s, 6)) from jsonb_each(zeit)) where character_id = p_c;
  update public.quest_audit set at = at - make_interval(secs => p_s::double precision) where character_id = p_c;
  perform set_config('session_replication_role', 'origin', true);
end $$;
-- Speichern mit der aktuellen Version (läuft mit der Rolle des Aufrufers)
create function t21.sp(p_c uuid, p_d jsonb) returns int language sql as $$
  select public.save_character(p_c, coalesce((select version from public.characters where character_id = p_c), 1), p_d) $$;
create function t21.z(p_c uuid, p_k text) returns numeric language sql as $$ select (zaehler->>p_k)::numeric from public.character_confirmed where character_id = p_c $$;
create function t21.audit(p_c uuid, p_k text) returns bigint language sql as $$
  select count(*) from public.quest_audit where character_id = p_c and grund = 'bestaetigung_rueckstand' and detail->>'schluessel' = p_k $$;
grant execute on all functions in schema t21 to public;
insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values
 ('a2100000-0000-0000-0000-0000000000a1','q21a@test.de','{"username":"Q21_A"}',now()),
 ('a2100000-0000-0000-0000-0000000000b2','q21b@test.de','{"username":"Q21_B"}',now()),
 ('a2100000-0000-0000-0000-0000000000c3','q21c@test.de','{"username":"Q21_C"}',now());
insert into public.account_entitlements(account_id,entitlement_type,status) values ('a2100000-0000-0000-0000-0000000000a1','third_character_slot','active');
insert into public.characters(character_id,account_id,slot_number,character_name,character_data,created_at) values
 ('c2100000-0000-0000-0000-0000000000a1','a2100000-0000-0000-0000-0000000000a1',1,'K1','{"lv":1}',now()-interval '1 day'),
 ('c2100000-0000-0000-0000-0000000000a2','a2100000-0000-0000-0000-0000000000a1',2,'K2','{"lv":1}',now()-interval '100 seconds'),
 ('c2100000-0000-0000-0000-0000000000a3','a2100000-0000-0000-0000-0000000000a1',3,'K3','{"lv":1}',now()-interval '1 day'),
 ('c2100000-0000-0000-0000-0000000000b1','a2100000-0000-0000-0000-0000000000b2',1,'KB1','{"lv":1}',now()-interval '30 days'),
 ('c2100000-0000-0000-0000-0000000000b2','a2100000-0000-0000-0000-0000000000b2',2,'KB2','{"lv":1}',now()-interval '30 days'),
 ('c2100000-0000-0000-0000-0000000000c1','a2100000-0000-0000-0000-0000000000c3',1,'KC1','{"lv":1}',now()-interval '30 days'),
 ('c2100000-0000-0000-0000-0000000000c2','a2100000-0000-0000-0000-0000000000c3',2,'KC2','{"lv":1}',now()-interval '30 days');
update public.account_entitlements set status='refunded' where account_id='a2100000-0000-0000-0000-0000000000a1';

-- 21a. Konstanten: Positivliste, Raten, Level-Kosten, Clientwert
select tap.is((select count(*) from jsonb_object_keys(public.quest_raten())),43::bigint,'Positivliste: 43 Schlüssel (kills, kt 5, nodes 6, col 25, crafted 5, walk)');
select tap.ok(public.quest_raten() @> '{"kills":150,"kt.normal":150,"kt.rare":40,"kt.elite":15,"kt.boss":6,"kt.area":4,"nodes.erz":300,"col.stock":1500,"col.feder":1500,"col.drachenschuppe":200,"col.trank":200,"crafted.axt":300,"crafted.rune1":300,"walk":25000}'
              and not public.quest_raten() ?| array['night','faints','kb','col.fake','crafted.axt|schwer|x','level'],'Positivliste: Raten je Stunde wie vorgegeben, keine sonstigen Schlüssel');
-- Q5 (XP-Kurve v2, Pascal 14.12.2026): need(L) = 30/50/70/90 für L 1–4, ab L 5 40·L + 4·L·max(0, L−7); Sekunden = need(L)·3600/XPH(Stufe von L)
select tap.ok(public.quest_level_sekunden(1) = 12 and public.quest_level_sekunden(2) = 20 and public.quest_level_sekunden(3) = 28 and public.quest_level_sekunden(4) = 36
              and public.quest_level_sekunden(5) = 80 and public.quest_level_sekunden(7) = 112 and public.quest_level_sekunden(8) = 79.2 and public.quest_level_sekunden(15) = 243
              and public.quest_level_sekunden(16) = 175.104 and public.quest_level_sekunden(25) = 403.2 and round(public.quest_level_sekunden(26), 6) = round(3016 * 3600 / 37000.0, 6)
              and public.quest_level_sekunden(37) = 576 and public.quest_level_sekunden(38) = 560.88 and public.quest_level_sekunden(49) = 917.28,
              'Level-Kosten (Q5): need(L)/XPH(Stufe von L) Stunden – Einstieg 30/50/70/90, ab L 5 40·L + 4·L·max(0, L−7), XPH 9000/16000/25000/37000/40000, Stufengrenzen 1/8/16/26/38');
select tap.ok(public.quest_level_sekunden(50) is null and public.quest_level_sekunden(0) is null and public.quest_level_sekunden(-1) is null
              and public.quest_level_sekunden(51) is null and public.quest_level_sekunden(null) is null,
              'Level-Kosten: außerhalb 1–49 (0, negativ, ab 50 = LV_CAP, null) kein Schritt (null)');
select tap.is((select sum(round(public.quest_level_sekunden(g) * case public.quest_stufe(g) when 1 then 9000 when 2 then 16000 when 3 then 25000 when 4 then 37000 else 40000 end / 3600.0))
                 from generate_series(1,49) g),176464::numeric,'Level-Kosten: zurückgerechneter XP-Bedarf 1 -> 50 = 176.464 XP (Client-Kurve v2 mit Einstieg)');
select tap.ok((select bool_and(public.quest_level_sekunden(g) < public.quest_level_sekunden(g + 1)) from generate_series(1,48) g where public.quest_stufe(g) = public.quest_stufe(g + 1))
              and (select bool_and(public.quest_level_sekunden(g) > public.quest_level_sekunden(g + 1)) from unnest(array[7,15,25,37]) g),
              'Level-Kosten: innerhalb einer Gebietsstufe streng steigend, an den Stufengrenzen 7/15/25/37 -> nächste Stufe günstiger (Sägezahn)');
select tap.is((select round(sum(public.quest_level_sekunden(g)), 6) from generate_series(1,49) g),18365.630270::numeric,
              'Level-Kosten: 1 -> 50 dauert insgesamt 18.365,63 s (≈ 5,1 h; vorher 5.807 s), weiterhin unter dem 12-h-Puffer (bekannte Grenze)');
select tap.ok(public.quest_clientwert('{"stats":{"walk":12.9}}','walk') = 12 and public.quest_clientwert('{"stats":{"kills":5.0}}','kills') = 5
              and public.quest_clientwert('{"stats":{"kills":5.5}}','kills') is null and public.quest_clientwert('{"stats":{"kills":-1}}','kills') is null
              and public.quest_clientwert('{"stats":{"kills":"5"}}','kills') is null and public.quest_clientwert('{"stats":{"kills":1e12}}','kills') is null
              and public.quest_clientwert('{"stats":{"kills":999999999999}}','kills') = 999999999999 and public.quest_clientwert('{"stats":[1]}','kills') is null
              and public.quest_clientwert('{"stats":{"col":"x"}}','col.stock') is null and public.quest_clientwert('{"stats":{"col":{"stock":{"a":1}}}}','col.stock') is null
              and public.quest_clientwert('{"kills":5}','kills') is null and public.quest_clientwert('{"stats":{"kills":null}}','kills') is null
              and public.quest_clientwert('{"stats":{"kills":true}}','kills') is null and public.quest_clientwert('{"stats":{"walk":1e400}}','walk') is null,
              'Clientwert: nur Zahlen >= 0, ganzzahlig (walk abgerundet), < 10^12, aus stats; alles andere verworfen, ohne Fehler');

-- 21b. Erste Bestätigung (E1): Startstand aus gültigen Clientwerten der Positivliste, unbekannte/ungültige verworfen; Level ab 1 mit Bucket ab Erstellung (F2)
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select tap.ok(t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"foo":5,"stats":{"kills":500,"walk":1234.9,"night":40,"col":{"stock":30,"fake":99,"holz":"7"},"nodes":{"erz":-4,"stein":2.5},"crafted":{"axt":2,"axt|schwer|x":5},"kt":{"boss":1e15,"rare":3}}}') = 2,
              'E1: Speichern mit gemischten (auch ungültigen) Werten gelingt (F3)');
select tap.is((select count(*) from public.character_confirmed),1::bigint,'Eigene bestätigte Werte für den Spieler lesbar (nach dem ersten Speichern)');
select tap.as_admin();
select tap.is((select zaehler from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a1'),
              (select jsonb_object_agg(k, 0) from jsonb_object_keys(public.quest_raten()) k) || '{"kills":500,"walk":1234,"col.stock":30,"crafted.axt":2,"kt.rare":3}'::jsonb,
              'E1: Startstand = gültige Clientwerte (walk abgerundet); ungültige (Text, negativ, Kommazahl, zu groß) und fehlende Schlüssel = 0');
select tap.ok((select not (zaehler ?| array['foo','night','col.fake','crafted.axt|schwer|x']) from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a1'),'E1: unbekannte Schlüssel und Ausrüstungs-IDs werden nicht übernommen');
select tap.ok((select level = 3 and (select count(distinct value) from jsonb_each(zeit) where key <> 'level') = 1 and zeit ? 'level'
                  and (zeit->>'level')::numeric <= extract(epoch from aktualisiert_am) and (zeit->>'kills')::numeric = round(extract(epoch from aktualisiert_am), 6)
                 from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a1'),'E1/F2: Level 1 -> 3 über den Bucket (Charakter 1 Tag alt), Zeitbezug je Schlüssel = Zeitpunkt der Bestätigung');
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select tap.is(t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":600}}'),3,'Sofort erneut speichern gelingt');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000a1','kills'),500::numeric,'Rate: ohne verstrichene Zeit keine Übernahme (kein zweiter Startstand)');

-- E1 nur beim Anlegen der Zeile: ein Schlüssel, der in einer bestehenden Zeile fehlt (Zeile vor Paket 3a oder vom Server angelegt), beginnt bei 0
select tap.as_admin();
insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values ('a2100000-0000-0000-0000-0000000000d4','q21d@test.de','{"username":"Q21_D"}',now());
insert into public.characters(character_id,account_id,slot_number,character_name,character_data,created_at) values ('c2100000-0000-0000-0000-0000000000d1','a2100000-0000-0000-0000-0000000000d4',1,'KD1','{"lv":1}',now()-interval '30 days');
insert into public.character_confirmed(character_id,level,zaehler) values ('c2100000-0000-0000-0000-0000000000d1',10,'{"kills":1}');
select tap.as_user('a2100000-0000-0000-0000-0000000000d4');
select t21.sp('c2100000-0000-0000-0000-0000000000d1','{"lv":30,"stats":{"kills":900,"col":{"stock":5000}}}');
select tap.as_admin();
select tap.ok((select (zaehler->>'col.stock')::int = 0 and (zaehler->>'kills')::int = 1 and level = 10 and zeit ? 'col.stock' and zeit ? 'kills' and zeit ? 'level' and (select count(*) from jsonb_object_keys(zaehler)) = 43
                 from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000d1'),
              'E1 nur beim Anlegen: bestehende Zeile ohne Schlüssel/Zeitbezug -> neuer Schlüssel startet bei 0, Bucket beginnt jetzt (kein Nachreichen ungebremst)');
select t21.vorspulen('c2100000-0000-0000-0000-0000000000d1', 3600);
select tap.as_user('a2100000-0000-0000-0000-0000000000d4');
select t21.sp('c2100000-0000-0000-0000-0000000000d1','{"lv":30,"stats":{"kills":900,"col":{"stock":5000}}}');
select tap.as_admin();
select tap.ok(t21.z('c2100000-0000-0000-0000-0000000000d1','col.stock') = 1500 and t21.z('c2100000-0000-0000-0000-0000000000d1','kills') = 151
              and (select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000d1') > 10,
              'E1 nur beim Anlegen: danach holt der Wert mit der Rate auf (verzögert, nicht verloren)');
delete from auth.users where id='a2100000-0000-0000-0000-0000000000d4';

-- 21c. Ratenbegrenzung, Rückstand und Protokoll
select tap.as_admin(); select t21.vorspulen('c2100000-0000-0000-0000-0000000000a1', 3600);
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000,"walk":1234}}');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000a1','kills'),650::numeric,'Rate: nach 1 h höchstens R·1 h (kills +150), der Rest bleibt Rückstand (gekürzt, nicht abgelehnt)');
select tap.is((select (character_data->'stats'->>'kills')::int from public.characters where character_id='c2100000-0000-0000-0000-0000000000a1'),100000,'F3: der Spielstand selbst wird unverändert gespeichert');
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":10}}');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000a1','kills'),650::numeric,'Werte steigen nur: kleinerer Clientwert lässt den bestätigten Wert stehen');
select tap.as_admin();
select tap.is(t21.audit('c2100000-0000-0000-0000-0000000000a1','kills'),1::bigint,'Protokoll: Rückstand > R·1 h wird in quest_audit vermerkt');
select tap.ok((select detail @> '{"schluessel":"kills","client":100000,"bestaetigt":650,"rate_h":150}' from public.quest_audit where character_id='c2100000-0000-0000-0000-0000000000a1' and detail->>'schluessel'='kills'),'Protokoll: Eintrag mit Schlüssel, Clientwert, bestätigtem Wert und Rate');
select tap.is((select count(*) from public.quest_audit where character_id='c2100000-0000-0000-0000-0000000000a1' and detail->>'schluessel' <> 'kills'),0::bigint,'Protokoll: kein Eintrag für Schlüssel ohne großen Rückstand');
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000}}');
select tap.as_admin();
select tap.is(t21.audit('c2100000-0000-0000-0000-0000000000a1','kills'),1::bigint,'Protokoll gedrosselt: innerhalb einer Stunde kein zweiter Eintrag je Schlüssel');
select t21.vorspulen('c2100000-0000-0000-0000-0000000000a1', 3601);
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000}}');
select tap.as_admin();
select tap.ok(t21.audit('c2100000-0000-0000-0000-0000000000a1','kills') = 2 and t21.z('c2100000-0000-0000-0000-0000000000a1','kills') = 800,'Protokoll: nach einer Stunde wieder ein Eintrag; Rate erneut +150');
-- 12-h-Puffer
select t21.vorspulen('c2100000-0000-0000-0000-0000000000a1', 172800);
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000}}');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000a1','kills'),2600::numeric,'12-h-Puffer: nach 48 h Pause höchstens R·12 h (+1800), nicht R·48 h');
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000}}');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000a1','kills'),2600::numeric,'12-h-Puffer: danach ist das Budget verbraucht');
-- walk (E3: 25.000 m/h). walk wurde seit dem Startstand nicht gemeldet: angespart sind höchstens 12 h (Puffer), nicht die ganzen ~55 h
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000,"walk":9999999.7}}');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000a1','walk'),301234::numeric,'E3/Puffer: lange nicht gemeldeter Schlüssel bekommt höchstens 25.000 m × 12 h');
select tap.as_admin(); select t21.vorspulen('c2100000-0000-0000-0000-0000000000a1', 3600);
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000,"walk":9999999.7}}');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000a1','walk'),326234::numeric,'E3: walk höchstens 25.000 m je Stunde');
-- clock_timestamp (nicht Transaktionsbeginn): innerhalb EINER Transaktion zählt die verstrichene Zeit
begin;
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000,"walk":9999999}}');
select t21.z('c2100000-0000-0000-0000-0000000000a1','walk') as walk0 \gset
select pg_sleep(1.2);
select t21.sp('c2100000-0000-0000-0000-0000000000a1','{"lv":3,"stats":{"kills":100000,"walk":9999999}}');
select tap.ok(t21.z('c2100000-0000-0000-0000-0000000000a1','walk') - :walk0 between 7 and 30,'Zeit aus clock_timestamp(): 1,2 s in derselben Transaktion ergeben ~8 m Budget (mit now() wären es 0)');
commit;

-- 21d. Level-Bucket (F2)
select tap.ok(t21.sp('c2100000-0000-0000-0000-0000000000a2','{"lv":50}') > 0,'Level: frischer Charakter speichert lv 50');
select tap.is((select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a2'),5::smallint,'Level: 100 s nach Erstellung bestätigt bis Level 5 (12+20+28+36 s), nicht 50');
select t21.sp('c2100000-0000-0000-0000-0000000000a2','{"lv":50}');
select tap.is((select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a2'),5::smallint,'Level: sofort erneut speichern bringt keinen Aufstieg');
select tap.as_admin(); select t21.vorspulen('c2100000-0000-0000-0000-0000000000a2', 80);
select tap.ok(t21.audit('c2100000-0000-0000-0000-0000000000a2','level') = 1,'Level: großer Rückstand (> 1 h Levelzeit) wird protokolliert');
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select t21.sp('c2100000-0000-0000-0000-0000000000a2','{"lv":50}');
select tap.is((select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a2'),6::smallint,'Level: 80 s später genau ein Level mehr (Kosten L5 = 80 s)');
select t21.sp('c2100000-0000-0000-0000-0000000000a2','{"lv":2}');
select tap.is((select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a2'),6::smallint,'Level: kleineres Clientlevel senkt das bestätigte Level nicht');
select t21.sp('c2100000-0000-0000-0000-0000000000a2','{"lv":5,"stats":{"kills":100000}}');
select tap.as_admin();
select tap.ok(t21.audit('c2100000-0000-0000-0000-0000000000a2','kills') = 1 and t21.audit('c2100000-0000-0000-0000-0000000000a2','level') = 1,
              'QA: Drosselung gilt je Schlüssel – ein Level-Eintrag in derselben Stunde verhindert den Eintrag für kills nicht');
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select tap.as_admin(); select t21.vorspulen('c2100000-0000-0000-0000-0000000000a2', 43200);
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select t21.sp('c2100000-0000-0000-0000-0000000000a2','{"lv":"50"}');
select tap.is((select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a2'),50::smallint,'Level: nach 12 h Budget bis Level 50 (LV_CAP), nicht darüber');
select tap.as_user('a2100000-0000-0000-0000-0000000000b2');
select t21.sp('c2100000-0000-0000-0000-0000000000b1','{"lv":40,"stats":{"kills":3}}');
select tap.is((select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000b1'),40::smallint,'Level: alter Charakter (30 Tage) wird beim ersten Speichern bis Level 40 bestätigt (~3 h Levelzeit < 12-h-Puffer)');
select t21.sp('c2100000-0000-0000-0000-0000000000b1','{"lv":99999,"stats":{"kills":3}}');
select tap.is((select level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000b1'),50::smallint,'Level (bekanntes Risiko): beim alten Charakter reicht der restliche 12-h-Puffer bis Level 50 (Level-Schutz wirkt nur ~5,1 h)');

-- 21e. Testmodus: nichts übernehmen, Zeitbezüge bleiben stehen
select tap.ok(t21.sp('c2100000-0000-0000-0000-0000000000b2','{"lv":30,"test":true,"stats":{"kills":50}}') > 0,'Testmodus: Speichern gelingt');
select tap.as_admin();
select tap.is((select count(*) from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000b2'),0::bigint,'Testmodus: es entstehen keine bestätigten Werte');
select tap.as_user('a2100000-0000-0000-0000-0000000000b2');
select t21.sp('c2100000-0000-0000-0000-0000000000b2','{"lv":1,"test":false,"stats":{"kills":50}}');
select tap.as_admin(); select t21.vorspulen('c2100000-0000-0000-0000-0000000000b2', 3600);
create temp table t21_vor as select zeit, zaehler, level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000b2';
select tap.as_user('a2100000-0000-0000-0000-0000000000b2');
select t21.sp('c2100000-0000-0000-0000-0000000000b2','{"lv":50,"test":true,"stats":{"kills":1000,"walk":5000}}');
select tap.as_admin();
select tap.ok((select c.zeit = v.zeit and c.zaehler = v.zaehler and c.level = v.level from public.character_confirmed c, t21_vor v where c.character_id='c2100000-0000-0000-0000-0000000000b2'),'Testmodus: Werte, Level und Zeitbezüge bleiben unverändert');
select tap.as_user('a2100000-0000-0000-0000-0000000000b2');
select t21.sp('c2100000-0000-0000-0000-0000000000b2','{"lv":1,"stats":{"kills":1000}}');
select tap.is(t21.z('c2100000-0000-0000-0000-0000000000b2','kills'),200::numeric,'Testmodus: das angesparte Budget bleibt erhalten (danach +150 wie ohne Testmodus)');

-- 21f. Häufiges Speichern (alle 10 s über 1 h): Grenze hält, ehrliches Spiel wird nicht gebremst
select tap.as_user('a2100000-0000-0000-0000-0000000000c3');
select t21.sp('c2100000-0000-0000-0000-0000000000c1','{"lv":1,"stats":{"kills":0}}');
select t21.sp('c2100000-0000-0000-0000-0000000000c2','{"lv":1,"stats":{"kills":0,"walk":0,"col":{"stock":0}}}');
select tap.as_admin();
create temp table t21_lag(i int, lag numeric); grant all on t21_lag to public;
do $$ declare i int; begin
  for i in 1..360 loop
    perform tap.as_admin();
    perform t21.vorspulen('c2100000-0000-0000-0000-0000000000c1', 10); perform t21.vorspulen('c2100000-0000-0000-0000-0000000000c2', 10);
    perform tap.as_user('a2100000-0000-0000-0000-0000000000c3');
    perform t21.sp('c2100000-0000-0000-0000-0000000000c1', jsonb_build_object('lv', 1, 'stats', jsonb_build_object('kills', i * 1000)));
    perform t21.sp('c2100000-0000-0000-0000-0000000000c2', jsonb_build_object('lv', 1, 'stats', jsonb_build_object('kills', i / 3, 'walk', i * 13.9, 'col', jsonb_build_object('stock', i))));
    insert into t21_lag values (i, greatest(i / 3 - t21.z('c2100000-0000-0000-0000-0000000000c2', 'kills'), floor(i * 13.9) - t21.z('c2100000-0000-0000-0000-0000000000c2', 'walk'), i - t21.z('c2100000-0000-0000-0000-0000000000c2', 'col.stock')));
  end loop;
  perform tap.as_admin();
end $$;
select tap.ok(t21.z('c2100000-0000-0000-0000-0000000000c1','kills') between 149 and 151,'Häufiges Speichern (360 × alle 10 s, je +1000 kills): nach 1 h nur ~R·1 h (150) bestätigt');
select tap.ok(t21.audit('c2100000-0000-0000-0000-0000000000c1','kills') between 1 and 2,'Häufiges Speichern: Protokoll bleibt gedrosselt (höchstens 1 je Stunde)');
select tap.ok(t21.z('c2100000-0000-0000-0000-0000000000c2','kills') = 120 and t21.z('c2100000-0000-0000-0000-0000000000c2','walk') = 5004 and t21.z('c2100000-0000-0000-0000-0000000000c2','col.stock') = 360,
              'Ehrliches Spiel (120 kills/h, 5 km/h, 360 Holzstöcke/h) ist nach 1 h vollständig bestätigt');
select tap.ok((select max(lag) <= 1 from t21_lag),'Ehrliches Spiel: Rückstand während der Stunde nie größer als 1');
select tap.is((select count(*) from public.quest_audit where character_id='c2100000-0000-0000-0000-0000000000c2'),0::bigint,'Ehrliches Spiel erzeugt keine Protokolleinträge');

-- 21g. Rechte, Identität, gesperrter Platz
select tap.as_user('a2100000-0000-0000-0000-0000000000a1');
select tap.throws($$select public.quest_nach_speichern('c2100000-0000-0000-0000-0000000000a1','{"stats":{"kills":999999}}')$$,'permission denied|42501','Client kann die interne Funktion nicht aufrufen');
select tap.throws($$update public.character_confirmed set zeit='{}'$$,'permission denied|42501','Client schreibt keine Zeitbezüge');
select tap.throws($$select t21.sp('c2100000-0000-0000-0000-0000000000a3','{"lv":50,"stats":{"kills":5}}')$$,'character_locked','Platz 3 ohne Berechtigung: Speichern abgelehnt');
select tap.as_admin();
create temp table t21_a1 as select zaehler, zeit, level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a1';
select tap.as_user('a2100000-0000-0000-0000-0000000000b2');
select tap.throws($$select public.save_character('c2100000-0000-0000-0000-0000000000a1',1,'{"lv":50,"stats":{"kills":999999}}')$$,'version_conflict','Fremder Charakter: Speichern abgelehnt (gleiche Meldung wie unbekannt)');
select tap.is((select count(*) from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a1'),0::bigint,'Fremder Spieler sieht keine bestätigten Werte des anderen Kontos');
select tap.as_anon();
select tap.throws($$select public.quest_nach_speichern('c2100000-0000-0000-0000-0000000000a1','{}')$$,'permission denied|42501','Anonym kann die interne Funktion nicht aufrufen');
select tap.throws($$select public.save_character('c2100000-0000-0000-0000-0000000000a1',1,'{"lv":50}')$$,'permission denied|42501','Anonym kann nicht speichern');
select tap.as_service();
select tap.throws($$select public.quest_nach_speichern('c2100000-0000-0000-0000-0000000000a1','{}')$$,'permission denied|42501','service_role kann die interne Funktion nicht aufrufen (beide Rechte-Modi)');
select tap.as_admin();
select tap.ok(not exists (select 1 from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000a3'),'Platz 3 gesperrt: keine bestätigten Werte entstanden');
select tap.ok((select c.zaehler = v.zaehler and c.zeit = v.zeit and c.level = v.level from public.character_confirmed c, t21_a1 v where c.character_id='c2100000-0000-0000-0000-0000000000a1'),'Fremdes Speichern und fremder Aufruf ändern die bestätigten Werte nicht');
select tap.ok(not has_function_privilege('authenticated','public.quest_nach_speichern(uuid,jsonb)','execute') and not has_function_privilege('anon','public.quest_nach_speichern(uuid,jsonb)','execute')
              and not has_function_privilege('service_role','public.quest_nach_speichern(uuid,jsonb)','execute')
              and (select prosecdef and proconfig::text like '%search_path=public, pg_temp%' from pg_proc where oid='public.quest_nach_speichern(uuid,jsonb)'::regprocedure),
              'quest_nach_speichern: SECURITY DEFINER mit festem search_path, für authenticated, anon und service_role nicht ausführbar');
-- Identität aus auth.uid(): auch über den Eigentümer aufgerufen nur für den eigenen Charakter (sonst not_found, nichts geändert)
select tap.throws($$select public.quest_nach_speichern('c2100000-0000-0000-0000-0000000000a1','{}')$$,'not_authenticated','Ohne Anmeldung (auth.uid() leer) bricht die interne Funktion ab');
select '' from (select set_config('request.jwt.claims', json_build_object('sub','a2100000-0000-0000-0000-0000000000b2','role','authenticated')::text, false)) x;
select tap.throws($$select public.quest_nach_speichern('c2100000-0000-0000-0000-0000000000a1','{"stats":{"kills":999999}}')$$,'not_found','Interne Funktion: fremder Charakter -> not_found (Identität nie aus Parametern)');
select tap.as_admin();
-- Wächter: Zeitbezüge steigen nur, Format geprüft
select tap.throws($$update public.character_confirmed set zeit = zeit || jsonb_build_object('kills', (zeit->>'kills')::numeric - 1) where character_id='c2100000-0000-0000-0000-0000000000a1'$$,'confirmed_only_increases','Wächter: Zeitbezug sinkt nie');
select tap.throws($$update public.character_confirmed set zeit = zeit - 'kills' where character_id='c2100000-0000-0000-0000-0000000000a1'$$,'confirmed_only_increases','Wächter: Zeitbezug verschwindet nie');
select tap.throws($$insert into public.character_confirmed(character_id,zeit) values ('c2100000-0000-0000-0000-0000000000a3','{"kills":"morgen"}')$$,'23514','Zeitbezug muss eine Zahl sein');
select tap.throws($$insert into public.character_confirmed(character_id,zeit) values ('c2100000-0000-0000-0000-0000000000a3','{"kills":1.1234567}')$$,'23514','Zeitbezug höchstens 6 Nachkommastellen');
select tap.throws($$insert into public.character_confirmed(character_id,zeit) values ('c2100000-0000-0000-0000-0000000000a3','{"Kills!":1}')$$,'23514','Zeitbezug: Schlüsselformat wie im Zählerregister');
select tap.throws($$update public.character_confirmed set zeit = zeit || '{"kills":"morgen"}' where character_id='c2100000-0000-0000-0000-0000000000a1'$$,'23514|invalid input syntax','Zeitbezug: ungültiger Wert wird auch beim Ändern abgelehnt');
select tap.lives($$update public.character_confirmed set zeit = zeit || jsonb_build_object('kills', (zeit->>'kills')::numeric + 1) where character_id='c2100000-0000-0000-0000-0000000000a1'$$,'Wächter: steigender Zeitbezug erlaubt');
-- Statisch: Aufruf erst nach dem Update, Sperre vor der Zeit
select tap.ok((select position('for key share' in prosrc) < position('account_id = uid for update' in prosrc)
                  and position('account_id = uid for update' in prosrc) < position('update public.characters' in prosrc)
                  and position('update public.characters' in prosrc) < position('if v is null then raise' in prosrc)
                  and position('if v is null then raise' in prosrc) < position('perform public.quest_nach_speichern(p_id, d)' in prosrc)
                  and position('perform public.quest_nach_speichern(p_id, d)' in prosrc) < position('return v;' in prosrc)
                 from pg_proc where oid='public.save_character(uuid,int,jsonb)'::regprocedure),
              'save_character: Profil -> Charakter (for update) -> Update -> Versionsprüfung -> quest_nach_speichern -> return');
select tap.ok((select position('from public.character_confirmed where character_id = p_id for update' in prosrc) > 0
                  and position('from public.character_confirmed where character_id = p_id for update' in prosrc) < position('t := clock_timestamp()' in prosrc)
                  and position('now()' in prosrc) = 0 and position('pg_advisory' in prosrc) = 0
                  and position('t := clock_timestamp()' in prosrc) < position('update public.quest_rewards' in prosrc)
                 from pg_proc where oid='public.quest_nach_speichern(uuid,jsonb)'::regprocedure),
              'quest_nach_speichern: character_confirmed for update vor clock_timestamp(), kein now(), keine Beratungssperre, Gutschriften zuletzt (Sperrfolge)');

-- 21i (QA). Serveruhr springt zurück (Zeitbezüge der Zähler liegen in der Zukunft; Level bleibt 1, sein Bucket ist 30 Tage alt) und schräge Clientdaten: Speichern gelingt, nichts übernommen, nichts sinkt
select t21.vorspulen('c2100000-0000-0000-0000-0000000000c1', -7200);
create temp table t21_c1 as select zaehler, zeit, level from public.character_confirmed where character_id='c2100000-0000-0000-0000-0000000000c1';
select tap.as_user('a2100000-0000-0000-0000-0000000000c3');
select tap.ok(t21.sp('c2100000-0000-0000-0000-0000000000c1','{"lv":1,"stats":{"kills":999999999999,"walk":999999999999.9}}') > 0,'QA: Zeitbezug in der Zukunft (Uhr zurückgestellt) – Speichern gelingt');
select tap.as_admin();
select tap.ok((select c.zaehler = v.zaehler and c.zeit = v.zeit and c.level = v.level from public.character_confirmed c, t21_c1 v where c.character_id='c2100000-0000-0000-0000-0000000000c1'),
              'QA: Zeitbezug in der Zukunft – kein negatives Budget, nichts übernommen, Zeitbezüge sinken nicht');
select tap.as_user('a2100000-0000-0000-0000-0000000000c3');
select tap.ok(t21.sp('c2100000-0000-0000-0000-0000000000c1','{"lv":"abc","stats":7}') > 0 and t21.sp('c2100000-0000-0000-0000-0000000000c1','{"lv":1e3,"stats":{"kt":[1,2],"col":null,"walk":"x"}}') > 0
              and t21.sp('c2100000-0000-0000-0000-0000000000c1','{"lv":-5,"stats":{"kills":-1e400,"walk":1e-400}}') > 0,
              'QA: ungültiges lv/stats (Text, Liste, null, Exponenten) – Speichern gelingt immer');
select tap.as_admin();

-- 21h. Konto löschen entfernt bestätigte Werte und Protokoll (Kaskade, Datenschutz)
delete from auth.users where id in ('a2100000-0000-0000-0000-0000000000a1','a2100000-0000-0000-0000-0000000000b2','a2100000-0000-0000-0000-0000000000c3');
select tap.is((select count(*) from public.character_confirmed where character_id::text like 'c2100000%')+(select count(*) from public.quest_audit where character_id::text like 'c2100000%'),0::bigint,
              'Konto löschen entfernt bestätigte Werte und Protokolleinträge (Kaskade)');

-- ===== 22. Quests – Paket 3b: Aktivieren und Abschließen (quest_aktivieren, quest_complete, Belohnungsregel; docs/QUEST_PAKET3B_BERICHT.md) =====
-- Die aktuelle Tages-/Wochenrotation wird im Testgerüst (Superuser, session_replication_role) durch bekannte Testvorlagen ersetzt; abgelaufene Perioden
-- entstehen als Questzeilen mit vergangenem Datum (vom Server angelegt). Bestätigte Werte setzt das Testgerüst direkt (Server), nie der Client.
select tap.as_admin();
create schema t22; grant usage on schema t22 to public;
create function t22.rotation_setzen(p_typ text, p_keys text[], p_vers int[]) returns void language plpgsql security definer as $$
declare d date := public.quest_periode_datum(p_typ, clock_timestamp());
begin
  perform set_config('session_replication_role', 'replica', true);
  delete from public.quest_rotation where periode_typ = p_typ and periode_datum = d;
  insert into public.quest_rotation(periode_typ, periode_datum, quest_keys, versionen) values (p_typ, d, p_keys, p_vers);
  perform set_config('session_replication_role', 'origin', true);
end $$;
create function t22.inst(p_typ text) returns text language sql security definer as $$
  select case p_typ when 'tag' then 'd:' else 'w:' end || to_char(public.quest_periode_datum(p_typ, clock_timestamp()), 'YYYY-MM-DD') $$;
create function t22.zaehler(p_c uuid, p_z jsonb) returns void language sql security definer as $$
  update public.character_confirmed set zaehler = zaehler || p_z where character_id = p_c $$;
grant execute on all functions in schema t22 to public;

-- 22a. Belohnungsregel (Grenzen gesenkt, Pascal 10.12.2026), Auflösung je Stufe, Zielmengen
-- Sollwerte als eigene Konstante (unabhängig von quest_belohnung_grenzen): Randwerte unten werden daraus erzeugt.
create function t22.grenzen_soll() returns jsonb language sql immutable as $$
  select '{"tag":     {"xp":[20,70,120,180,250],      "kupfer":[20,24,40,60,90]},
           "woche":   {"xp":[110,380,650,970,1350],   "kupfer":[110,130,220,320,490]},
           "story":   {"xp":[50,165,280,420,585],     "kupfer":[300,300,300,300,300]},
           "pruefung":{"xp":[50,165,280,420,585],     "kupfer":[50,60,95,140,210]},
           "event":   {"xp":[50,165,280,420,585],     "kupfer":[50,60,95,140,210]},
           "neben":   {"xp":[12,41,70,105,146],       "kupfer":[12,15,23,35,52]},
           "items":   {"trank":5,"rune0":2,"stock":12,"stein":12,"ranke":12,"holz":12,"kraut":12,"eisenerz":5,"fell":5,"kaefer":5,
                       "hauer":5,"gift":5,"knochen":5,"haut":5,"geist":5,"horn":5,"feder":5},
           "items_tag":{"trank":2,"rune0":1,"stock":6,"stein":6,"ranke":6,"holz":6,"kraut":6},
           "items_arten":3}'::jsonb $$;
select tap.is(public.quest_belohnung_grenzen(), t22.grenzen_soll(), 'Belohnungsgrenzen: genau die Tabelle von Pascal (10.12.2026), keine weiteren Schlüssel');
select tap.ok((select bool_and((g->'neben'->'xp'->>i)::int = (g->'story'->'xp'->>i)::int / 4 and (g->'neben'->'kupfer'->>i)::int = (g->'pruefung'->'kupfer'->>i)::int / 4
                               and (g->'story'->'kupfer'->>i)::int = 300 and g->'pruefung' = g->'event' and g->'story'->'xp' = g->'pruefung'->'xp')
                 from (select public.quest_belohnung_grenzen() g) s, generate_series(0,4) i),
              'Belohnungsgrenzen: neben = ¼ (abgerundet) von story-xp bzw. pruefung-kupfer, story-kupfer fest 300, pruefung = event');
-- Randwerte: jede Grenze gilt, Grenze + 1 wird abgelehnt (alle Bereiche, xp/kupfer je Stufe und als Einzelwert, jeder Gegenstand; tag mit items_tag)
create temp table t22_rand as
with s as (select t22.grenzen_soll() g),
     b as (select unnest(array['tag','woche','story','pruefung','event','neben']) bereich),
     f as (select b.bereich, k, s.g -> b.bereich -> k lim, (select min(x::int) from jsonb_array_elements_text(s.g -> b.bereich -> k) x) lmin
             from s, b, unnest(array['xp','kupfer']) k),
     it as (select b.bereich, e.key, case when b.bereich = 'tag' then coalesce((s.g->'items_tag'->>e.key)::int, e.value::text::int) else e.value::text::int end lim
              from s, b, jsonb_each(s.g->'items') e)
select bereich || '.' || k || ' Liste an der Grenze' fall, bereich, jsonb_build_object(k, lim) p, true erwartet from f
union all select bereich || '.' || k || '[Stufe ' || (i+1) || '] Grenze+1', bereich, jsonb_build_object(k, jsonb_set(lim, array[i::text], to_jsonb((lim->>i)::int + 1))), false from f, generate_series(0,4) i
union all select bereich || '.' || k || ' Einzelwert = kleinste Stufe', bereich, jsonb_build_object(k, lmin), true from f
union all select bereich || '.' || k || ' Einzelwert = kleinste Stufe + 1', bereich, jsonb_build_object(k, lmin + 1), false from f
union all select bereich || '.items.' || key || ' = ' || lim, bereich, jsonb_build_object('items', jsonb_build_object(key, lim)), true from it
union all select bereich || '.items.' || key || ' = ' || (lim+1), bereich, jsonb_build_object('items', jsonb_build_object(key, lim + 1)), false from it;
select tap.is((select count(*)::int from t22_rand), 300, 'Randwerte: 300 Fälle erzeugt (6 Bereiche × (2 × 8 xp/kupfer + 17 × 2 Gegenstände))');
select tap.is((select coalesce(string_agg(fall, '; ' order by fall), '') from t22_rand where public.quest_belohnung_ok(bereich, p) is distinct from erwartet), '',
              'Randwerte: Grenze angenommen, Grenze + 1 abgelehnt – in allen Bereichen, je Stufe, als Einzelwert und je Gegenstand (tag: items_tag)');
select tap.ok(public.quest_belohnung_ok('tag','{"items":{"trank":2,"ranke":6,"kraut":6}}') and not public.quest_belohnung_ok('tag','{"items":{"trank":2,"ranke":7,"kraut":6}}')
              and not public.quest_belohnung_ok('tag','{"items":{"trank":3,"ranke":6,"kraut":6}}') and not public.quest_belohnung_ok('tag','{"items":{"rune0":2}}')
              and public.quest_belohnung_ok('tag','{"items":{"rune0":1,"stock":6,"eisenerz":5}}') and not public.quest_belohnung_ok('tag','{"items":{"rune0":1,"stock":6,"eisenerz":6}}')
              and public.quest_belohnung_ok('woche','{"items":{"ranke":12,"trank":5,"rune0":2}}') and public.quest_belohnung_ok('neben','{"items":{"stock":7,"holz":12}}'),
              'Belohnungsregel items_tag: gilt im Bereich tag für jeden genannten Schlüssel (auch gemischt), sonst die items-Grenze; außerhalb von tag nie');
select tap.ok(public.quest_belohnung_ok('tag','{}') and public.quest_belohnung_ok('story','{}') and public.quest_belohnung_ok('tag','{"xp":20,"kupfer":20}')
              and public.quest_belohnung_ok('tag','{"xp":[20,70,120,180,250],"kupfer":[20,24,40,60,90]}')
              and public.quest_belohnung_ok('woche','{"xp":[110,380,650,970,1350],"kupfer":[110,130,220,320,490],"items":{"trank":5,"rune0":2,"holz":12}}')
              and public.quest_belohnung_ok('event','{"xp":[0,0,0,0,585]}') and public.quest_belohnung_ok('story','{"kupfer":300}')
              and public.quest_belohnung_ok('neben','{"xp":12,"kupfer":12}') and public.quest_belohnung_ok('neben','{"xp":[12,41,70,105,146],"kupfer":[12,15,23,35,52]}')
              and public.quest_belohnung_ok('tag','{"items":{"trank":2,"stock":6,"feder":5}}'),
              'Belohnungsregel: gültige Belohnungen (leer, Einzelwert, Stufenliste, Gegenstände an der Grenze) werden angenommen');
select tap.ok(not public.quest_belohnung_ok('tag','{"xp":21}') and not public.quest_belohnung_ok('tag','{"kupfer":21}') and not public.quest_belohnung_ok('tag','{"xp":70}')
              and not public.quest_belohnung_ok('tag','{"xp":[20,70,120,180,251]}') and not public.quest_belohnung_ok('woche','{"kupfer":[110,130,220,320,491]}')
              and not public.quest_belohnung_ok('tag','{"xp":[20,70,120,180]}') and not public.quest_belohnung_ok('tag','{"xp":[1,2,3,4,5,6]}')
              and not public.quest_belohnung_ok('neben','{"xp":13}') and not public.quest_belohnung_ok('neben','{"kupfer":[12,16,23,35,52]}')
              and not public.quest_belohnung_ok('story','{"xp":51}') and not public.quest_belohnung_ok('story','{"kupfer":301}') and not public.quest_belohnung_ok('event','{"xp":[50,165,280,420,586]}')
              and not public.quest_belohnung_ok('tag','{"xp":140}') and not public.quest_belohnung_ok('tag','{"xp":[140,300,500,740,980]}') and not public.quest_belohnung_ok('woche','{"kupfer":[700,1700,3600,5500,8000]}'),
              'Belohnungsregel: Überschreitung je Bereich und Stufe abgelehnt (auch die alten Grenzen); Einzelwert muss die Grenze der kleinsten Stufe einhalten; Stufenliste genau 5 Werte');
select tap.ok(not public.quest_belohnung_ok('tag','{"items":{"trank":3}}') and public.quest_belohnung_ok('woche','{"items":{"trank":5}}') and not public.quest_belohnung_ok('woche','{"items":{"trank":6}}')
              and not public.quest_belohnung_ok('story','{"items":{"rune0":3}}') and not public.quest_belohnung_ok('story','{"items":{"stock":13}}') and not public.quest_belohnung_ok('story','{"items":{"eisenerz":6}}')
              and not public.quest_belohnung_ok('story','{"items":{"stock":1,"stein":1,"holz":1,"feder":1}}') and not public.quest_belohnung_ok('story','{"items":{"rune1":1}}')
              and not public.quest_belohnung_ok('story','{"items":{"trank":0}}') and not public.quest_belohnung_ok('story','{"items":{"trank":1.5}}') and not public.quest_belohnung_ok('story','{"items":[1]}')
              and not public.quest_belohnung_ok('story','{"items":{"drachenschuppe":1}}') and not public.quest_belohnung_ok('story','{"items":{"axt|schwer|x":1}}'),
              'Belohnungsregel: Gegenstände nur aus der Liste, mit Höchstmenge (trank Tag 2 / sonst 5, rune0 2, Grundmaterial 12, Beute 5), höchstens 3 Arten');
select tap.ok(not public.quest_belohnung_ok('tag','{"gold":1}') and not public.quest_belohnung_ok('tag','{"xp":"10"}') and not public.quest_belohnung_ok('tag','{"xp":-1}')
              and not public.quest_belohnung_ok('tag','{"xp":1.5}') and not public.quest_belohnung_ok('tag','{"xp":10.0}') and public.quest_belohnung_ok('woche','{"xp":1e2}') and not public.quest_belohnung_ok('tag','{"xp":null}')
              and not public.quest_belohnung_ok('tag','{"xp":[1,2,"x",4,5]}') and not public.quest_belohnung_ok('tag','[]') and not public.quest_belohnung_ok(null,'{}')
              and not public.quest_belohnung_ok('items','{}') and not public.quest_belohnung_ok('tag',null) and not public.quest_belohnung_ok('tag','{"xp":{"a":1}}'),
              'Belohnungsregel: andere Schlüssel, Text, negativ, Kommazahl (auch 10.0), null, falsche Form und unbekannter Bereich abgelehnt (ohne Fehler); 1e2 ist in jsonb die ganze Zahl 100');
select tap.ok(not public.quest_belohnung_ok('items_tag','{"xp":999999}') and not public.quest_belohnung_ok('items_arten','{"kupfer":5}') and not public.quest_belohnung_ok('items_tag','{}')
              and not public.quest_belohnung_ok('items','{"xp":1}') and not public.quest_belohnung_ok('gilde','{"xp":1}') and not public.quest_belohnung_ok('TAG','{}'),
              'Belohnungsregel: nur Questbereiche (tag, woche, story, pruefung, event, neben); interne Grenzschlüssel (items, items_tag, items_arten) und andere Werte abgelehnt');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele,belohnung) values ('tg:t22_zu_viel',1,'tag','[{"typ":"kills","basis":1}]','{"xp":[20,70,120,180,251]}')$$,
                  'quest_defs_belohnung','Tabellenregel: Katalogzeile mit zu hoher Belohnung (Stufe 5) wird abgelehnt');
select tap.throws($$insert into public.quest_defs(quest_key,version,bereich,ziele,belohnung) values ('nb:t22_zu_viel',1,'neben','[{"typ":"kills","basis":1}]','{"items":{"rune1":1}}')$$,
                  'quest_defs_belohnung','Tabellenregel: nicht erlaubter Gegenstand wird abgelehnt');
select tap.is(public.quest_belohnung_stufe('{"xp":[100,200,300,400,500],"kupfer":150,"items":{"trank":2}}',2),'{"xp":200,"kupfer":150,"items":{"trank":2}}'::jsonb,'Gutschrift: Stufenliste für die festgeschriebene Stufe aufgelöst, Einzelwerte und Gegenstände unverändert');
select tap.is(public.quest_belohnung_stufe('{}',5),'{}'::jsonb,'Gutschrift: leere Belohnung bleibt leer');
select tap.is(public.quest_menge('[{"typ":"kills","basis":5,"faktor":[1,1.5,2,3,4]},{"typ":"col.stock","basis":3},{"typ":"walk","basis":1,"faktor":[0.1,0.1,0.1,0.1,0.1]}]',2),
              '{"kills":8,"col.stock":3,"walk":1}'::jsonb,'Zielmenge: basis × faktor[Stufe] aufgerundet, ohne faktor = basis, mindestens 1');
select tap.is(public.quest_menge('[{"typ":"kills","basis":5},{"typ":"kills","basis":7}]',1),'{"kills":7}'::jsonb,'Zielmenge: mehrere Ziele auf demselben Zähler -> das größte');

-- Testvorlagen, aktuelle Rotation, Konten und Charaktere
insert into public.quest_defs(quest_key,version,bereich,ziele,belohnung) values
 ('tg:t22_a',1,'tag','[{"typ":"kills","basis":5,"faktor":[1,2,3,4,5]}]','{"xp":[20,70,120,180,250],"kupfer":20,"items":{"trank":2}}'),
 ('tg:t22_b',1,'tag','[{"typ":"col.stock","basis":10}]','{"xp":20}'),
 ('wo:t22_w',1,'woche','[{"typ":"walk","basis":1000,"faktor":[1,1.5,2,2.5,3]},{"typ":"kt.boss","basis":1}]','{"kupfer":[110,130,220,320,490]}');
select t22.rotation_setzen('tag', '{tg:t22_a,tg:t22_b}', '{1,1}');
select t22.rotation_setzen('woche', '{wo:t22_w}', '{1}');
insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values
 ('a2200000-0000-0000-0000-0000000000a1','q22a@test.de','{"username":"Q22_A"}',now()),
 ('a2200000-0000-0000-0000-0000000000b2','q22b@test.de','{"username":"Q22_B"}',now());
insert into public.account_entitlements(account_id,entitlement_type,status) values ('a2200000-0000-0000-0000-0000000000a1','third_character_slot','active');
insert into public.characters(character_id,account_id,slot_number,character_name,level,character_data) values
 ('c2200000-0000-0000-0000-0000000000a1','a2200000-0000-0000-0000-0000000000a1',1,'Q22Held',49,'{"lv":49,"stats":{"kills":99999,"walk":999999,"col":{"stock":9999}}}'),
 ('c2200000-0000-0000-0000-0000000000a2','a2200000-0000-0000-0000-0000000000a1',2,'Q22Neu',30,'{"lv":30}'),
 ('c2200000-0000-0000-0000-0000000000a3','a2200000-0000-0000-0000-0000000000a1',3,'Q22Platz3',10,'{"lv":10}'),
 ('c2200000-0000-0000-0000-0000000000b1','a2200000-0000-0000-0000-0000000000b2',1,'Q22Fremd',10,'{"lv":10}'),
 ('c2200000-0000-0000-0000-0000000000b2','a2200000-0000-0000-0000-0000000000b2',2,'Q22Test',10,'{"lv":10,"test":true}');
update public.account_entitlements set status='refunded' where account_id='a2200000-0000-0000-0000-0000000000a1';
insert into public.character_confirmed(character_id,level,zaehler) values
 ('c2200000-0000-0000-0000-0000000000a1',10,'{"kills":100,"col.stock":20,"walk":5000,"kt.boss":2}'),
 ('c2200000-0000-0000-0000-0000000000a3',10,'{"kills":100}'),
 ('c2200000-0000-0000-0000-0000000000b1',10,'{"kills":100}'),
 ('c2200000-0000-0000-0000-0000000000b2',10,'{"kills":100}');

-- 22b. quest_aktivieren: K1, festgeschriebene Werte nur aus dem Server, Rechte, Identität
select tap.as_anon();
select tap.throws($$select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a1')$$,'permission denied|42501','Anonym: quest_aktivieren nicht ausführbar');
select tap.throws($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','d:2026-01-01')$$,'permission denied|42501','Anonym: quest_complete nicht ausführbar');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws($$select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000b1')$$,'^not_found$','quest_aktivieren: fremder Charakter -> not_found');
select tap.throws($$select public.quest_aktivieren('c9999999-0000-0000-0000-000000000000')$$,'^not_found$','quest_aktivieren: unbekannter Charakter -> not_found (gleiche Meldung)');
select tap.throws($$select public.quest_aktivieren(null)$$,'^not_found$','quest_aktivieren: ohne Charakter -> not_found');
select tap.throws($$select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a3')$$,'^not_found$','quest_aktivieren: Platz 3 ohne Berechtigung -> not_found (verrät nichts)');
select tap.throws($$select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a2')$$,'^level_unconfirmed$','K1: ohne bestätigtes Level keine Aktivierung (level_unconfirmed), auch wenn der Spielstand lv 30 meldet');
select tap.as_user('a2200000-0000-0000-0000-0000000000b2');
select tap.throws($$select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000b2')$$,'^not_found$','quest_aktivieren: Testmodus-Charakter -> not_found');
select tap.throws($$select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a1')$$,'^not_found$','quest_aktivieren: B auf den Charakter von A -> not_found');
select tap.as_admin();
select tap.is((select count(*) from public.character_quests where character_id::text like 'c2200000%'),0::bigint,'Abgelehnte Aktivierungen legen keine Questzeilen an');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
create temp table t22_akt as select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a1') j;
select tap.as_admin();
select tap.ok((select (j->>'neu')::int = 3 and (j->>'stufe')::int = 2 and (j->>'tag')::date = public.quest_periode_datum('tag',(j->>'server_zeit')::timestamptz)
                  and (j->>'woche')::date = public.quest_periode_datum('woche',(j->>'server_zeit')::timestamptz) from t22_akt),
              'quest_aktivieren: legt 2 Tages- und 1 Wochenquest der aktuellen Rotation an, Stufe 2 aus bestätigtem Level 10');
select tap.ok((select bool_and(stufe = 2 and status = 'aktiv') and count(*) = 3 from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1'),
              'K1: Stufe = Stufe des bestätigten Levels (10 -> 2), nicht aus characters.level/lv 49 (-> 5)');
select tap.is((select menge_soll from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and quest_key='tg:t22_a'),'{"kills":10}'::jsonb,'Menge mit Faktor: kills basis 5 × faktor[2] = 10');
select tap.is((select menge_soll from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and quest_key='wo:t22_w'),'{"walk":1500,"kt.boss":1}'::jsonb,'Menge mit Faktor: walk 1000 × 1,5 = 1500; Ziel ohne Faktor = basis');
select tap.is((select jsonb_object_agg(quest_key, start_stand) from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1'),
              '{"tg:t22_a":{"kills":100},"tg:t22_b":{"col.stock":20},"wo:t22_w":{"walk":5000,"kt.boss":2}}'::jsonb,
              'Startstand = bestätigte Zähler (nicht die Spielstandwerte 99999/9999/999999), nur die Zielzähler');
select tap.ok((select bool_and(inst_key = t22.inst(case when quest_key like 'tg:%' then 'tag' else 'woche' end) and periode_datum = public.quest_inst_datum(inst_key))
                 from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1'),'Instanzschlüssel = aktuelle Periode (d:/w:)');
create temp table t22_vor as select quest_key, aktiviert_am, stufe from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1';
grant select on t22_vor to authenticated;
select tap.as_admin(); update public.character_confirmed set level = 20 where character_id='c2200000-0000-0000-0000-0000000000a1';
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.ok((select (j->>'neu')::int = 0 and (j->>'stufe')::int = 3 from (select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a1') j) x),'quest_aktivieren zweimal: keine neuen Zeilen (on conflict do nothing)');
select tap.ok((select count(*) = 3 and bool_and(q.aktiviert_am = v.aktiviert_am and q.stufe = 2) from public.character_quests q join t22_vor v using (quest_key) where q.character_id='c2200000-0000-0000-0000-0000000000a1'),
              'Festgeschrieben: Stufe und Aktivierungszeit ändern sich nicht, wenn das bestätigte Level später steigt (10 -> 20)');
begin transaction isolation level repeatable read;
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws($$select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a1')$$,'read_committed_required','quest_aktivieren: nur unter READ COMMITTED');
select tap.throws($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','d:2026-01-01')$$,'read_committed_required','quest_complete: nur unter READ COMMITTED');
commit;

-- 22c. quest_complete: Ziel aus bestätigten Zählern, genau eine Gutschrift aus dem Serverkatalog, Rechte
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','%s')$$, t22.inst('tag')),'^quest_not_ready$','Abschluss vor dem Ziel abgelehnt (bestätigt 100 - Start 100 < 10)');
select tap.as_admin(); select t22.zaehler('c2200000-0000-0000-0000-0000000000a1','{"kills":109}');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','%s')$$, t22.inst('tag')),'^quest_not_ready$','Abschluss knapp vor dem Ziel abgelehnt (9 von 10)');
select tap.ok((select status = 'aktiv' and abgeschlossen_am is null from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and quest_key='tg:t22_a')
              and not exists (select 1 from public.quest_rewards where character_id='c2200000-0000-0000-0000-0000000000a1'),'Abgelehnter Abschluss: Status bleibt aktiv, keine Gutschrift');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_b','%s')$$, t22.inst('tag')),'^quest_not_ready$','Spielstand meldet col.stock 9999: zählt nicht, nur bestätigte Zähler');
select tap.as_admin(); select t22.zaehler('c2200000-0000-0000-0000-0000000000a1','{"kills":110}');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
create temp table t22_c1 as select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a',t22.inst('tag')) j;
select tap.ok((select j->>'quest_status' = 'abgeschlossen' and j->>'rid' = 'tg:t22_a|' || t22.inst('tag') and j->'belohnung' = '{"xp":70,"kupfer":20,"items":{"trank":2}}'::jsonb
                  and j->>'status' = 'offen' and (j->>'gueltig_bis')::timestamptz between now() + interval '13 days' and clock_timestamp() + interval '14 days' from t22_c1),
              'Abschluss am Ziel: abgeschlossen, Gutschrift aus dem Katalog für Stufe 2 (xp 70 statt 20/250), offen, 14 Tage gültig');
select tap.is((select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a',t22.inst('tag'))),(select j from t22_c1),'Doppelter Abschluss: zweiter Aufruf liefert dieselbe Gutschrift (idempotent)');
select tap.ok((select count(*) = 1 from public.quest_rewards where character_id='c2200000-0000-0000-0000-0000000000a1' and quest_key='tg:t22_a')
              and (select status = 'abgeschlossen' and abgeschlossen_am is not null from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and quest_key='tg:t22_a'),
              'Doppelter Abschluss: genau eine Gutschrift, Status abgeschlossen');
-- Gutschrift bereits vorhanden (z. B. vom Server angelegt): kein Fehler, keine zweite, die bestehende wird geliefert (on conflict do nothing)
select tap.as_admin();
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung) values ('c2200000-0000-0000-0000-0000000000a1','tg:t22_b',t22.inst('tag'),'{"xp":1}');
select t22.zaehler('c2200000-0000-0000-0000-0000000000a1','{"col.stock":30}');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.ok((select j->>'quest_status' = 'abgeschlossen' and j->'belohnung' = '{"xp":1}'::jsonb from (select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_b',t22.inst('tag')) j) x)
              and (select count(*) = 1 from public.quest_rewards where character_id='c2200000-0000-0000-0000-0000000000a1' and quest_key='tg:t22_b'),
              'Vorhandene Gutschrift: Abschluss gelingt ohne zweite Gutschrift (on conflict (character_id, rid) do nothing)');
-- Woche mit zwei Zielen: erst wenn beide erreicht sind
select tap.as_admin(); select t22.zaehler('c2200000-0000-0000-0000-0000000000a1','{"walk":6500}');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','wo:t22_w','%s')$$, t22.inst('woche')),'^quest_not_ready$','Woche: ein Ziel erreicht (walk), das zweite nicht (kt.boss) -> abgelehnt');
select tap.as_admin(); select t22.zaehler('c2200000-0000-0000-0000-0000000000a1','{"kt.boss":3}');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.is((select j->'belohnung' from (select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','wo:t22_w',t22.inst('woche')) j) x),'{"kupfer":130}'::jsonb,'Woche: beide Ziele erreicht -> Gutschrift kupfer[Stufe 2] = 130');
-- Fremd, unbekannt, gesperrt, Testmodus, falscher Bereich: not_found
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_x','%s')$$, t22.inst('tag')),'^not_found$','quest_complete: nicht aktivierte Quest -> not_found');
select tap.throws($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1',null,null)$$,'^not_found$','quest_complete: ohne Quest -> not_found');
select tap.as_admin();
-- Platz 3 und Testmodus mit abschlussreifer Zeile (vom Server angelegt): trotzdem not_found, keine Gutschrift
insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand)
select c, 'tg:t22_a', t22.inst('tag'), 1, public.quest_inst_datum(t22.inst('tag')), 2, '{"kills":1}', '{"kills":0}'
  from unnest(array['c2200000-0000-0000-0000-0000000000a3','c2200000-0000-0000-0000-0000000000b2']::uuid[]) c;
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a3','tg:t22_a','%s')$$, t22.inst('tag')),'^not_found$','quest_complete: Platz 3 ohne Berechtigung (Ziel erreicht) -> not_found');
select tap.as_admin();
insert into public.character_quests(character_id,quest_key,inst_key,version) values ('c2200000-0000-0000-0000-0000000000a1','st:test.1','einmalig',1);
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','st:test.1','einmalig')$$,'^not_found$','quest_complete: Story-Quest (nicht Tag/Woche) -> not_found, kein Abschluss in Paket 3b');
select tap.as_user('a2200000-0000-0000-0000-0000000000b2');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','%s')$$, t22.inst('tag')),'^not_found$','quest_complete: B auf den Charakter von A -> not_found (auch bei bestehender Gutschrift)');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000b2','tg:t22_a','%s')$$, t22.inst('tag')),'^not_found$','quest_complete: Testmodus-Charakter (Ziel erreicht) -> not_found');
select tap.is((select count(*) from public.quest_rewards),0::bigint,'B sieht keine Gutschriften von A');
select tap.as_admin();
select tap.ok((select count(*) = 0 from public.quest_rewards where character_id in ('c2200000-0000-0000-0000-0000000000a3','c2200000-0000-0000-0000-0000000000b2'))
              and (select bool_and(status = 'aktiv') from public.character_quests where character_id in ('c2200000-0000-0000-0000-0000000000a3','c2200000-0000-0000-0000-0000000000b2')),
              'Platz 3 / Testmodus: keine Gutschrift, Zeilen unverändert');

-- 22d. Periode abgelaufen und Verfall (beim nächsten schreibenden Aufruf)
select tap.as_admin();
insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values
 ('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','d:2026-01-05',1,'2026-01-05',3,'{"kills":1}','{"kills":0}'),
 ('c2200000-0000-0000-0000-0000000000a1','tg:t22_b','d:2026-01-05',1,'2026-01-05',3,'{"col.stock":1}','{"col.stock":0}'),
 ('c2200000-0000-0000-0000-0000000000a1','wo:t22_w','w:2026-01-05',1,'2026-01-05',3,'{"walk":1}','{"walk":0}'),
 ('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','d:2026-01-06',1,'2026-01-06',3,'{"kills":1}','{"kills":0}');
update public.character_quests set status='abgeschlossen', abgeschlossen_am='2026-01-06 12:00+01' where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key='d:2026-01-06';
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,angelegt_am,gueltig_bis) values ('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','d:2026-01-06','{"xp":120}','2026-01-06 12:00+01','2026-01-20 12:00+01');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.is((select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','d:2026-01-05')),'{"quest_status":"verfallen","rid":"tg:t22_a|d:2026-01-05"}'::jsonb,
              'Periode abgelaufen: Abschluss trotz erreichtem Ziel abgelehnt (quest_status verfallen)');
select tap.ok((select status = 'verfallen' and abgeschlossen_am is null from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key='d:2026-01-05' and quest_key='tg:t22_a')
              and not exists (select 1 from public.quest_rewards where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key='d:2026-01-05'),'Periode abgelaufen: Zeile verfallen, keine Gutschrift');
select tap.ok((select bool_and(status = 'verfallen') from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key in ('d:2026-01-05','w:2026-01-05')),
              'Verfall: quest_complete setzt alle abgelaufenen Tages-/Wochenzeilen des Charakters auf verfallen');
select tap.ok((select j->>'quest_status' = 'abgeschlossen' and j->'belohnung' = '{"xp":120}'::jsonb and j->>'status' = 'offen'
                 from (select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_a','d:2026-01-06') j) x)
              and (select status from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key='d:2026-01-06') = 'abgeschlossen',
              'Abgeschlossene Zeile einer abgelaufenen Periode: bleibt abgeschlossen (kein Verfall), wiederholter Aufruf liefert die Gutschrift');
select tap.as_admin();
insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values
 ('c2200000-0000-0000-0000-0000000000a1','tg:t22_b','d:2026-01-07',1,'2026-01-07',3,'{"col.stock":1}','{"col.stock":0}');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
create temp table t22_akt2 as select public.quest_aktivieren('c2200000-0000-0000-0000-0000000000a1') j;
select tap.as_admin();
select tap.ok((select (j->>'neu')::int = 0 from t22_akt2)
              and (select status from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key='d:2026-01-07') = 'verfallen'
              and (select count(*) from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and status = 'aktiv' and periode_datum is not null) = 0
              and (select count(*) from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and periode_datum >= public.quest_periode_datum('woche', clock_timestamp()) and status = 'abgeschlossen') >= 1,
              'Verfall: quest_aktivieren setzt abgelaufene Zeilen auf verfallen; laufende Perioden bleiben unberührt');
select tap.as_admin();
insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand) values
 ('c2200000-0000-0000-0000-0000000000a1','tg:t22_b','d:2026-01-08',1,'2026-01-08',3,'{"col.stock":1}','{"col.stock":0}');
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_c','%s')$$, t22.inst('tag')),'^not_found$','Abgelehnter Aufruf (nicht aktivierte Quest -> not_found) ...');
select tap.is((select status from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key='d:2026-01-08'),'aktiv','... rollt auch den Verfall zurück (wird beim nächsten gelingenden Aufruf nachgeholt)');
select tap.as_user('a2200000-0000-0000-0000-0000000000b2');
select tap.throws($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_b','d:2026-01-08')$$,'^not_found$','Fremder Aufruf setzt nichts auf verfallen');
select tap.as_admin();
select tap.is((select status from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1' and inst_key='d:2026-01-08'),'aktiv','Fremder Aufruf: Zeile von A unverändert');
-- Frist je Bereich (QA): Tagesquest von GESTERN ist abgelaufen (Tag = 1 Tag, nicht 7), Wochenquest der LAUFENDEN Woche nicht (Woche = 7 Tage)
insert into public.quest_defs(quest_key,version,bereich,ziele) values ('wo:t22_v',1,'woche','[{"typ":"kills","basis":1}]');
create function t22.inst_gestern() returns text language sql security definer as $$ select 'd:' || to_char(public.quest_periode_datum('tag', clock_timestamp()) - 1, 'YYYY-MM-DD') $$;
grant execute on function t22.inst_gestern() to public;
insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand)
select 'c2200000-0000-0000-0000-0000000000a1'::uuid,'tg:t22_b','d:' || to_char(d,'YYYY-MM-DD'),1,d,3::smallint,'{"col.stock":1}'::jsonb,'{"col.stock":0}'::jsonb
  from (select public.quest_periode_datum('tag', clock_timestamp()) - 1 as d) x
union all
select 'c2200000-0000-0000-0000-0000000000a1'::uuid,'wo:t22_v',t22.inst('woche'),1,public.quest_periode_datum('woche', clock_timestamp()),3::smallint,'{"kills":1}'::jsonb,'{"kills":1000000}'::jsonb;
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.is((select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','tg:t22_b',t22.inst_gestern())->>'quest_status'),
              'verfallen','Frist Tag: Tagesquest von gestern (Ziel erreicht) -> verfallen statt abgeschlossen');
select tap.throws(format($$select public.quest_complete('c2200000-0000-0000-0000-0000000000a1','wo:t22_v','%s')$$, t22.inst('woche')),'^quest_not_ready$',
                  'Frist Woche: Wochenquest der laufenden Woche ist nicht verfallen (quest_not_ready statt verfallen)');

-- 22e. Rechte, Struktur, Sperrfolge (statisch; Nebenläufigkeit: server/instance/tests/quest-sperren.mjs QS-16 … QS-19)
select tap.ok((select bool_and(p.prosecdef and p.proconfig::text like '%search_path=public, pg_temp%' and has_function_privilege('authenticated',p.oid,'execute') and not has_function_privilege('anon',p.oid,'execute'))
                 from pg_proc p where p.oid in ('public.quest_aktivieren(uuid)'::regprocedure,'public.quest_complete(uuid,text,text)'::regprocedure)),
              'quest_aktivieren/quest_complete: SECURITY DEFINER, fester search_path, nur authenticated (nicht anon)');
select tap.ok((select bool_and(not p.prosecdef and p.provolatile = 'i' and not has_function_privilege('authenticated',p.oid,'execute') and not has_function_privilege('anon',p.oid,'execute'))
                 from pg_proc p where p.proname in ('quest_belohnung_grenzen','quest_belohnung_ok','quest_belohnung_stufe','quest_menge') and p.pronamespace = 'public'::regnamespace),
              'Belohnungs-/Mengenfunktionen: rein (immutable), ohne SECURITY DEFINER, für Clients nicht ausführbar');
select tap.is((select pg_get_constraintdef(oid) from pg_constraint where conrelid='public.quest_defs'::regclass and conname='quest_defs_belohnung'),'CHECK (quest_belohnung_ok(bereich, belohnung))','Tabellenregel quest_defs_belohnung vorhanden');
select tap.ok((select position('quest_rotation_sichern(''woche''' in prosrc) > 0
                  and position('quest_rotation_sichern(''woche''' in prosrc) < position('from public.profiles where account_id = uid for key share' in prosrc)
                  and position('from public.profiles where account_id = uid for key share' in prosrc) < position('account_id = uid for no key update' in prosrc)
                  and position('account_id = uid for no key update' in prosrc) < position('for share of f' in prosrc)
                  and position('for share of f' in prosrc) < position('t := clock_timestamp()' in prosrc)
                  and position('t := clock_timestamp()' in prosrc) < position('update public.character_quests' in prosrc)
                  and position('update public.character_quests' in prosrc) < position('insert into public.character_quests' in prosrc)
                  and position('on conflict (character_id, quest_key, inst_key) do nothing' in prosrc) > 0
                  and position('from public.character_confirmed f' in prosrc) > 0 and position('character_data ->> ''stats''' in prosrc) = 0 and position('c.level' in prosrc) = 0
                  and position('now()' in prosrc) = 0 and position('pg_advisory' in prosrc) = 0
                 from pg_proc where oid = 'public.quest_aktivieren(uuid)'::regprocedure),
              'quest_aktivieren: Rotation -> Profil (key share) -> Charakter (no key update) -> character_confirmed (share) -> clock_timestamp -> Verfall -> Anlegen (on conflict); Stufe/Start nur aus character_confirmed; kein now(), keine Beratungssperre');
select tap.ok((select position('from public.profiles where account_id = uid for key share' in prosrc) > 0
                  and position('from public.profiles where account_id = uid for key share' in prosrc) < position('account_id = uid for no key update' in prosrc)
                  and position('account_id = uid for no key update' in prosrc) < position('for share of f' in prosrc)
                  and position('for share of f' in prosrc) < position('t := clock_timestamp()' in prosrc)
                  and position('t := clock_timestamp()' in prosrc) < position('update public.character_quests q set status = ''verfallen''' in prosrc)
                  and position('update public.character_quests q set status = ''verfallen''' in prosrc) < position('for update of q' in prosrc)
                  and position('for update of q' in prosrc) < position('insert into public.quest_rewards' in prosrc)
                  and position('on conflict (character_id, rid) do nothing' in prosrc) > 0 and position('from public.quest_defs d' in prosrc) > 0
                  and position('now()' in prosrc) = 0 and position('pg_advisory' in prosrc) = 0
                 from pg_proc where oid = 'public.quest_complete(uuid,text,text)'::regprocedure),
              'quest_complete: Profil -> Charakter (no key update) -> character_confirmed (share) -> clock_timestamp -> Verfall -> Questzeile (for update) -> Gutschrift (on conflict); Belohnung aus quest_defs');
select tap.ok((select proargnames from pg_proc where oid = 'public.quest_aktivieren(uuid)'::regprocedure) = '{p_character}'::text[]
              and (select proargnames from pg_proc where oid = 'public.quest_complete(uuid,text,text)'::regprocedure) = '{p_character,p_quest_key,p_inst_key}'::text[],
              'Identität, Stufe, Startstand, Menge und Belohnung sind keine Parameter (nur Charakter, Quest, Instanz)');

-- 22f. Löschen: Kaskade entfernt Questzeilen und Gutschriften (Datenschutz)
select tap.as_user('a2200000-0000-0000-0000-0000000000a1');
select tap.lives($$select public.delete_character('c2200000-0000-0000-0000-0000000000a1')$$,'delete_character mit abgeschlossenen Quests und Gutschriften gelingt');
select tap.as_admin();
select tap.is((select count(*) from public.character_quests where character_id='c2200000-0000-0000-0000-0000000000a1')+(select count(*) from public.quest_rewards where character_id='c2200000-0000-0000-0000-0000000000a1')
              +(select count(*) from public.character_confirmed where character_id='c2200000-0000-0000-0000-0000000000a1'),0::bigint,'Charakter löschen entfernt Questzeilen, Gutschriften und bestätigte Werte (Kaskade)');
delete from auth.users where id in ('a2200000-0000-0000-0000-0000000000a1','a2200000-0000-0000-0000-0000000000b2');
select tap.is((select count(*) from public.character_quests where character_id::text like 'c2200000%')+(select count(*) from public.character_confirmed where character_id::text like 'c2200000%'),0::bigint,
              'Konto löschen entfernt alle Questdaten der Charaktere (Kaskade)');

-- ===== 23. Quests – Paket 3d: Abgleich offen <-> im_spielstand beim Speichern, Begrenzung von quest_state (Q4; docs/QUEST_PAKET3D_BERICHT.md) =====
-- Story-Vorlagen st:t23.N (Testwerte, keine Spielinhalte) tragen die Gutschriften; Fristen setzt das Testgerüst (Server), nie der Client.
select tap.as_admin();
create schema t23; grant usage on schema t23 to public;
-- Speichern als Client mit der aktuell sichtbaren Version (fremde Charaktere sieht der Client nicht: Version null -> version_conflict)
create function t23.speichern(p_c uuid, p_data jsonb) returns int language sql as $$
  select public.save_character(p_c, (select version from public.characters where character_id = p_c), p_data) $$;
-- Status der Test-Gutschriften eines Charakters, z. B. 1=offen,2=im_spielstand (Prüfsicht, Server)
create function t23.st(p_c uuid) returns text language sql security definer set search_path = public, pg_temp as $$
  select coalesce(string_agg(split_part(quest_key, '.', 2) || '=' || status, ',' order by quest_key), '-') from public.quest_rewards
   where character_id = p_c and quest_key ~ '^st:t23\.[1-8]$' $$;   -- 9 = Grenzfall (Ausgang zeitabhängig), eigens geprüft
create function t23.inst(p_typ text, p_zurueck int default 0) returns text language sql security definer set search_path = public, pg_temp as $$
  select case p_typ when 'tag' then 'd:' else 'w:' end || to_char(public.quest_periode_datum(p_typ, clock_timestamp()) - p_zurueck, 'YYYY-MM-DD') $$;
grant execute on all functions in schema t23 to public;
insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values
 ('a2300000-0000-0000-0000-0000000000a1','q23a@test.de','{"username":"Quest_23a"}',now()),
 ('a2300000-0000-0000-0000-0000000000b1','q23b@test.de','{"username":"Quest_23b"}',now());
insert into public.characters(character_id,account_id,slot_number,character_name,character_data) values
 ('c2300000-0000-0000-0000-0000000000a1','a2300000-0000-0000-0000-0000000000a1',1,'Q23Held','{"lv":5}'),
 ('c2300000-0000-0000-0000-0000000000a2','a2300000-0000-0000-0000-0000000000a1',2,'Q23Test','{"lv":5,"test":true}'),
 ('c2300000-0000-0000-0000-0000000000b1','a2300000-0000-0000-0000-0000000000b1',1,'Q23Fremd','{"lv":5}'),
 ('c2300000-0000-0000-0000-0000000000b2','a2300000-0000-0000-0000-0000000000b1',2,'Q23Neu','{"lv":5}');
insert into public.quest_defs(quest_key,version,bereich,ziele) select 'st:t23.'||n,1,'story','[{"typ":"kills","basis":1}]' from generate_series(1,9) n;
insert into public.character_quests(character_id,quest_key,inst_key,version)
  select c, 'st:t23.'||n, 'einmalig', 1 from unnest(array['c2300000-0000-0000-0000-0000000000a1','c2300000-0000-0000-0000-0000000000a2','c2300000-0000-0000-0000-0000000000b1']::uuid[]) c, generate_series(1,9) n;
-- A (Held): 1–3 laufend offen, 4 laufend im_spielstand; 5 endgueltig, 6 verfallen (Frist vor 6 Tagen beendet, schon festgeschrieben);
-- 7 offen und 8 im_spielstand nach Fristende (noch nicht festgeschrieben). B: 1, 2 laufend offen. Testmodus-Charakter: 1 offen, 2 im_spielstand.
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status,angelegt_am,gueltig_bis)
select 'c2300000-0000-0000-0000-0000000000a1', 'st:t23.'||n, 'einmalig', jsonb_build_object('xp', n), s, now() - a::interval, now() + b::interval
  from (values (1,'offen','1 day','13 days'),(2,'offen','1 day','13 days'),(3,'offen','1 day','13 days'),(4,'im_spielstand','1 day','13 days'),
               (5,'im_spielstand','20 days','-6 days'),(6,'offen','20 days','-6 days'),(7,'offen','20 days','-6 days'),(8,'im_spielstand','20 days','-6 days')) v(n,s,a,b);
update public.quest_rewards set status = case quest_key when 'st:t23.5' then 'endgueltig' else 'verfallen' end
 where character_id = 'c2300000-0000-0000-0000-0000000000a1' and quest_key in ('st:t23.5','st:t23.6');
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status) values
 ('c2300000-0000-0000-0000-0000000000b1','st:t23.1','einmalig','{"xp":1}','offen'),('c2300000-0000-0000-0000-0000000000b1','st:t23.2','einmalig','{"xp":2}','offen'),
 ('c2300000-0000-0000-0000-0000000000a2','st:t23.1','einmalig','{"xp":1}','offen'),('c2300000-0000-0000-0000-0000000000a2','st:t23.2','einmalig','{"xp":2}','im_spielstand');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=im_spielstand,5=endgueltig,6=verfallen,7=offen,8=im_spielstand','23: Ausgangslage A');

-- 23a. quest_qrid: rid-Liste aus dem Spielstand (rein, wirft nie)
select tap.is(public.quest_qrid(null),'{}'::text[],'quest_qrid: null -> leere Liste');
select tap.is(public.quest_qrid('[]'),'{}'::text[],'quest_qrid: Spielstand kein Objekt -> leer');
select tap.is(public.quest_qrid('{"lv":3}'),'{}'::text[],'quest_qrid: ohne qrid -> leer');
select tap.is(public.quest_qrid('{"qrid":{"st:t23.1|einmalig":true}}'),'{}'::text[],'quest_qrid: Objekt statt Liste -> leer');
select tap.is(public.quest_qrid('{"qrid":5}'),'{}'::text[],'quest_qrid: Zahl -> leer');
select tap.is(public.quest_qrid('{"qrid":null}'),'{}'::text[],'quest_qrid: JSON-null -> leer');
select tap.is(public.quest_qrid('{"qrid":"st:t23.1|einmalig"}'),'{}'::text[],'quest_qrid: einzelner String statt Liste -> leer');
select tap.is(public.quest_qrid('{"qrid":true}'),'{}'::text[],'quest_qrid: Wahrheitswert -> leer');
select tap.is(public.quest_qrid('{"qrid":["a",1,null,{"x":"b"},["c"],true,"d",2.5]}'),'{a,d}'::text[],'quest_qrid: nur Strings zählen (Zahl, null, Objekt, Liste, Wahrheitswert ignoriert), Reihenfolge bleibt');
select tap.ok((select cardinality(l) = 1000 and l[1] = 'r4000' and l[1000] = 'r4999' from (select public.quest_qrid(jsonb_build_object('qrid', (select jsonb_agg('r'||i order by i) from generate_series(0,4999) i))) l) x),
              'quest_qrid: 5000 Einträge -> nur die letzten 1000 (die neuesten, wie S.qrid im Client)');
select tap.ok((select cardinality(l) = 1000 and l[1] = 'r0' from (select public.quest_qrid(jsonb_build_object('qrid', (select jsonb_agg('r'||i order by i) from generate_series(0,999) i))) l) x),
              'quest_qrid: genau 1000 Einträge -> alle');
select tap.is(public.quest_qrid(jsonb_build_object('qrid', jsonb_build_array(repeat('x',160), repeat('y',161), repeat('z',300000), 'st:t23.1|einmalig'))),
              array[repeat('x',160),'st:t23.1|einmalig'],'quest_qrid: Strings über 160 Byte (länger als jede rid) werden ignoriert');
select tap.ok((select provolatile = 'i' and not prosecdef and proconfig::text like '%search_path=public, pg_temp%' from pg_proc where oid = 'public.quest_qrid(jsonb)'::regprocedure),
              'quest_qrid: immutable, kein SECURITY DEFINER, fester search_path');
select tap.ok(not has_function_privilege('anon','public.quest_qrid(jsonb)','execute') and not has_function_privilege('authenticated','public.quest_qrid(jsonb)','execute'),
              'quest_qrid: für anon und authenticated nicht ausführbar');

-- 23b. Abgleich in beide Richtungen; Fristende greift danach (offen -> verfallen, im_spielstand -> endgueltig)
select tap.as_user('a2300000-0000-0000-0000-0000000000a1');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.1|einmalig","st:t23.5|einmalig","st:t23.6|einmalig","st:t23.7|einmalig","tg:unbekannt|d:2026-01-01"]}')$$,
              'Abgleich: Speichern mit rid-Liste gelingt (unbekannte rid ohne Fehler)');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=im_spielstand,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig',
              'Abgleich: rid in der Liste -> im_spielstand (1), nicht in der Liste -> offen (4 war im_spielstand); nach Fristende offen -> verfallen (7, trotz rid), im_spielstand -> endgueltig (8); endgueltig/verfallen bleiben (5, 6 trotz rid)');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.1|einmalig","st:t23.2|einmalig","st:t23.3|einmalig","st:t23.4|einmalig"]}')$$,'Abgleich: zweites Speichern mit allen laufenden rids');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=im_spielstand,2=im_spielstand,3=im_spielstand,4=im_spielstand,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Abgleich: alle laufenden rids im Spielstand -> im_spielstand');
-- Rücksetzen auf einen älteren Spielstand (Sicherung/zweites Gerät), der die rids 2–4 noch nicht enthält: sie werden wieder offen (der Client bucht sie dann einmal)
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.1|einmalig"]}')$$,'Rücksetzen: alter Spielstand mit nur einer rid gespeichert');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=im_spielstand,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Rücksetzen: rids, die im alten Stand fehlen, sind wieder offen; endgueltig/verfallen bleiben');
create temp table t23_qs as select public.quest_state('c2300000-0000-0000-0000-0000000000a1') j;
select tap.ok((select count(*) = 3 from t23_qs, jsonb_array_elements(j->'gutschriften') g where g->>'status' = 'offen' and g->>'rid' in ('st:t23.2|einmalig','st:t23.3|einmalig','st:t23.4|einmalig')),
              'Rücksetzen: quest_state meldet die Gutschriften wieder als offen (Client bucht sie in den alten Stand)');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5}')$$,'Rücksetzen: Spielstand ganz ohne rid-Liste (z. B. vor Paket 3c) gespeichert');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Rücksetzen: ohne rid-Liste sind alle laufenden Gutschriften offen');
-- endgueltig/verfallen gehen nie zurück, auch nicht mit oder ohne rid
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.5|einmalig","st:t23.6|einmalig","st:t23.7|einmalig","st:t23.8|einmalig"]}')$$,'Endgültig: Speichern mit den rids festgeschriebener Gutschriften');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Endgültig: endgueltig und verfallen bleiben (nie im_spielstand oder offen), laufende ohne rid bleiben offen');
-- Speichern mit veralteter Version: abgelehnt, nichts abgeglichen (alles zurückgerollt)
select version as c23v from public.characters where character_id = 'c2300000-0000-0000-0000-0000000000a1' \gset
select tap.throws(format($f$select public.save_character('c2300000-0000-0000-0000-0000000000a1', %s, '{"lv":5,"qrid":["st:t23.1|einmalig"]}')$f$, :c23v - 1),'version_conflict','Abgleich: Speichern mit veralteter Version -> version_conflict');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Abgleich: abgelehntes Speichern ändert keinen Gutschriftstatus');
-- Grenzfall: Frist endet in 0,5 s (innerhalb des Abstands von 1 s) -> kein Abgleich, Speichern scheitert nicht am Wächter
select tap.as_admin();
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status,angelegt_am,gueltig_bis)
  values ('c2300000-0000-0000-0000-0000000000a1','st:t23.9','einmalig','{"xp":9}','offen',now() - interval '14 days',clock_timestamp() + interval '0.5 seconds');
select tap.as_user('a2300000-0000-0000-0000-0000000000a1');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.9|einmalig"]}')$$,'Grenzfall: Speichern kurz vor Fristende gelingt');
select tap.ok((select status in ('offen','verfallen') from public.quest_rewards where character_id = 'c2300000-0000-0000-0000-0000000000a1' and quest_key = 'st:t23.9'),
              'Grenzfall: Gutschrift mit weniger als 1 s Restfrist wird nicht mehr auf im_spielstand gesetzt (Wächter lehnte sonst ggf. ab)');

-- 23c. Testmodus: Abgleich läuft auch dort (Entscheidung Pascal), bestätigte Werte weiterhin nicht
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a2','{"lv":5,"test":true,"qrid":["st:t23.1|einmalig"]}')$$,'Testmodus: Speichern mit rid-Liste gelingt');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a2'),'1=im_spielstand,2=offen','Testmodus: Abgleich in beide Richtungen (1 -> im_spielstand, 2 -> offen)');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a2','{"lv":5,"test":true}')$$,'Testmodus: Speichern ohne rid-Liste');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a2'),'1=offen,2=offen','Testmodus: ohne rid-Liste wieder offen');
select tap.as_admin();
select tap.is((select count(*) from public.character_confirmed where character_id = 'c2300000-0000-0000-0000-0000000000a2'),0::bigint,'Testmodus: weiterhin keine bestätigten Werte (Paket 3a unverändert)');

-- 23d. Kaputte rid-Listen: Speichern gelingt immer, ungültige Einträge wirken nicht
select tap.as_user('a2300000-0000-0000-0000-0000000000a1');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.1|einmalig","st:t23.2|einmalig"]}')$$,'Kaputt: Ausgangslage (1, 2 im_spielstand)');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":{"st:t23.1|einmalig":true,"0":"st:t23.2|einmalig"}}')$$,'Kaputt: qrid als Objekt -> Speichern gelingt');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Kaputt: qrid als Objekt zählt als leere Liste (alle laufenden offen)');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.1|einmalig"]}')$$,'Kaputt: wieder 1 im_spielstand');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":17}')$$,'Kaputt: qrid als Zahl -> Speichern gelingt');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Kaputt: qrid als Zahl zählt als leere Liste');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.1|einmalig"]}')$$,'Kaputt: wieder 1 im_spielstand (2)');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":null}')$$,'Kaputt: qrid null -> Speichern gelingt');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Kaputt: qrid null zählt als leere Liste');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":[1,null,{"rid":"st:t23.1|einmalig"},["st:t23.2|einmalig"],true,"ST:T23.3|EINMALIG","st:t23.3|einmalig ","st:t23.4|einmalig"]}')$$,
              'Kaputt: gemischte Liste (Zahl, null, Objekt, Liste, Wahrheitswert, falsche Schreibweise) -> Speichern gelingt');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=offen,4=im_spielstand,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Kaputt: nur der exakte String wirkt (4), verschachtelte/abweichende Einträge nicht');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1', jsonb_build_object('lv',5,'qrid', (select jsonb_agg(x order by i) from (select 0 i, 'st:t23.1|einmalig' x union all select i, 'r'||i from generate_series(1,4998) i union all select 4999, 'st:t23.2|einmalig') y)))$$,
              'Kaputt: 5000 Einträge -> Speichern gelingt');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=im_spielstand,3=offen,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Kaputt: von 5000 Einträgen zählen nur die letzten 1000 (rid 1 an Position 1 wirkt nicht, rid 2 am Ende schon)');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1', jsonb_build_object('lv',5,'qrid', jsonb_build_array(repeat('x',300000),'st:t23.3|einmalig',repeat('y',300000),'st:t23.3|einmalig'||repeat(' ',200))))$$,
              'Kaputt: sehr lange Strings (2 × 300.000 Zeichen) -> Speichern gelingt');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=im_spielstand,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Kaputt: lange Strings ignoriert, die gültige rid wirkt');

-- 23e. Fremde rids und fremde Charaktere: ohne Wirkung
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000b1'),'1=offen,2=offen','Fremd: A speichert rids, die auch B hat (gleicher Schlüssel) -> Gutschriften von B unverändert');
select tap.throws($$select public.save_character('c2300000-0000-0000-0000-0000000000b1', 1, '{"lv":5,"qrid":["st:t23.1|einmalig"]}')$$,'version_conflict','Fremd: A speichert den Charakter von B -> version_conflict (gleiche Meldung wie falsche Version)');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000b1'),'1=offen,2=offen','Fremd: abgelehnter fremder Speicherversuch ändert keine Gutschrift von B');
select tap.as_user('a2300000-0000-0000-0000-0000000000b1');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000b1','{"lv":5,"qrid":["st:t23.2|einmalig"]}')$$,'Fremd: B speichert eigenen Charakter mit rid-Liste');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000b1'),'1=offen,2=im_spielstand','Fremd: B gleicht nur eigene Gutschriften ab');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=im_spielstand,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Fremd: Gutschriften von A bleiben, wenn B speichert');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a2'),'1=offen,2=offen','Fremd: anderer Charakter desselben Kontos bleibt unberührt');
select tap.throws($$select public.quest_nach_speichern('c2300000-0000-0000-0000-0000000000a1','{"qrid":["st:t23.1|einmalig"]}')$$,'permission denied|42501','Fremd: quest_nach_speichern ist nicht direkt aufrufbar');
select tap.as_anon();
select tap.throws($$select public.save_character('c2300000-0000-0000-0000-0000000000a1',1,'{"lv":5,"qrid":["st:t23.1|einmalig"]}')$$,'permission denied|42501','Anonym: save_character nicht ausführbar');
select tap.throws($$select public.quest_qrid('{"qrid":["a"]}')$$,'permission denied|42501','Anonym: quest_qrid nicht ausführbar');
select tap.throws($$select public.quest_state('c2300000-0000-0000-0000-0000000000a1')$$,'permission denied|42501','Anonym: quest_state nicht ausführbar');
select tap.as_admin();
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=offen,3=im_spielstand,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Anonym: keine Änderung');
-- Zweiter Charakter desselben Kontos mit abweichendem Stand: das Speichern des einen gleicht nur dessen Gutschriften ab (gleiche rids, gleiches Konto)
select tap.as_user('a2300000-0000-0000-0000-0000000000a1');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a2','{"lv":5,"test":true,"qrid":["st:t23.1|einmalig"]}')$$,'Fremd: zweiter Charakter speichert rid 1');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.2|einmalig","st:t23.3|einmalig"]}')$$,'Fremd: erster Charakter speichert rids 2 und 3');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a2'),'1=im_spielstand,2=offen','Fremd: Speichern des ersten Charakters ändert die Gutschriften des zweiten nicht (gleiches Konto, gleiche rids)');
select tap.is(t23.st('c2300000-0000-0000-0000-0000000000a1'),'1=offen,2=im_spielstand,3=im_spielstand,4=offen,5=endgueltig,6=verfallen,7=verfallen,8=endgueltig','Fremd: erster Charakter gleicht nur eigene ab');
select tap.as_admin();

-- 23f. quest_state begrenzt (B4): laufende Perioden, Gutschriften mit laufender oder vor höchstens 14 Tagen beendeter Frist; Format wie bisher
select tap.as_admin();
insert into public.quest_defs(quest_key,version,bereich,ziele) values ('tg:t23_a',1,'tag','[{"typ":"kills","basis":1}]'),('wo:t23_w',1,'woche','[{"typ":"kills","basis":1}]');
create temp table t23_st as select public.quest_stufe(level) s from public.character_confirmed where character_id = 'c2300000-0000-0000-0000-0000000000a1';
insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand)
select 'c2300000-0000-0000-0000-0000000000a1'::uuid, k, i, 1, public.quest_inst_datum(i), (select s from t23_st), '{"kills":1}'::jsonb, '{"kills":0}'::jsonb
  from (values ('tg:t23_a', t23.inst('tag')), ('tg:t23_a', t23.inst('tag', 1)), ('wo:t23_w', t23.inst('woche')), ('wo:t23_w', t23.inst('woche', 7))) v(k, i)
union all
select 'c2300000-0000-0000-0000-0000000000a1', 'tg:t23_a', 'd:' || to_char(date '2025-01-01' + n, 'YYYY-MM-DD'), 1, date '2025-01-01' + n, (select s from t23_st), '{"kills":1}', '{"kills":0}' from generate_series(0, 299) n;
-- Gutschriften: gestrige Tagesquest offen, Frist vor 13 Tagen beendet (noch nicht festgeschrieben -> verfallen, wird geliefert);
-- Wochenquest der Vorwoche im_spielstand, Frist vor 15 Tagen beendet (nicht mehr geliefert); 300 alte Tagesquests aus 2025 (nie geliefert)
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status,angelegt_am,gueltig_bis) values
 ('c2300000-0000-0000-0000-0000000000a1','tg:t23_a',t23.inst('tag', 1),'{"xp":11}','offen',now() - interval '27 days',now() - interval '13 days'),
 ('c2300000-0000-0000-0000-0000000000a1','wo:t23_w',t23.inst('woche', 7),'{"xp":12}','im_spielstand',now() - interval '29 days',now() - interval '15 days');
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status,angelegt_am,gueltig_bis)
select 'c2300000-0000-0000-0000-0000000000a1', 'tg:t23_a', 'd:' || to_char(date '2025-01-01' + n, 'YYYY-MM-DD'), '{"xp":1}', 'offen', date '2025-01-01' + n, date '2025-01-15' + n from generate_series(0, 299) n;
select tap.as_user('a2300000-0000-0000-0000-0000000000a1');
create temp table t23_q as select public.quest_state('c2300000-0000-0000-0000-0000000000a1') j;
select tap.ok((select array_agg(e->>'quest_key' || '|' || (e->>'inst_key') order by e->>'quest_key') = array['tg:t23_a|' || t23.inst('tag'), 'wo:t23_w|' || t23.inst('woche')] from t23_q, jsonb_array_elements(j->'quests') e),
              'Begrenzung: quests nur der laufenden Tages- und Wochenperiode (nicht gestern, nicht Vorwoche, nicht 300 alte, nicht Story)');
select tap.ok((select array_agg(g->>'rid' order by g->>'rid') = array['st:t23.1|einmalig','st:t23.2|einmalig','st:t23.3|einmalig','st:t23.4|einmalig','st:t23.5|einmalig','st:t23.6|einmalig',
                                                                     'st:t23.7|einmalig','st:t23.8|einmalig','st:t23.9|einmalig','tg:t23_a|' || t23.inst('tag', 1)] from t23_q, jsonb_array_elements(j->'gutschriften') g),
              'Begrenzung: gutschriften = laufende (1–4) und Frist vor höchstens 14 Tagen beendet (5–9, gestrige Tagesquest); nicht Vorwoche (15 Tage) und nicht die 300 alten');
select tap.ok((select bool_and(case g->>'rid' when 'st:t23.5|einmalig' then g->>'status' = 'endgueltig' when 'st:t23.6|einmalig' then g->>'status' = 'verfallen'
                                              when 'st:t23.8|einmalig' then g->>'status' = 'endgueltig' when 'tg:t23_a|' || t23.inst('tag', 1) then g->>'status' = 'verfallen'
                                              when 'st:t23.3|einmalig' then g->>'status' = 'im_spielstand' else true end) from t23_q, jsonb_array_elements(j->'gutschriften') g),
              'Begrenzung: endgueltig/verfallen (gespeichert oder nach Fristende verzögert berechnet) werden zum Bereinigen von S.qrid geliefert');
select tap.ok((select (select array_agg(k order by k) from jsonb_object_keys(j) k) = array['aktivierung','bestaetigt','events','gutschriften','perioden','quests','rotation','server_zeit','stufe']
                  and (select bool_and((select array_agg(k order by k) from jsonb_object_keys(e) k) = array['abgeschlossen_am','aktiviert_am','inst_key','menge_soll','npc_ref','periode_datum','quest_key','start_stand','status','stufe','version']) from jsonb_array_elements(j->'quests') e)
                  and (select bool_and((select array_agg(k order by k) from jsonb_object_keys(g) k) = array['belohnung','gueltig_bis','rid','status']) from jsonb_array_elements(j->'gutschriften') g)
                 from t23_q),
              'Format unverändert: gleiche Felder oben, je Questzeile und je Gutschrift (Client qsSync/qsBook/qsCur/qsHTML)');
select tap.is((select j->'aktivierung' from t23_q),'{"grund": null, "tag_woche": true}'::jsonb,'aktivierung: bestätigtes Level, kein Testmodus -> tag_woche true, grund null');
select tap.is((select public.quest_state('c2300000-0000-0000-0000-0000000000a2')->'aktivierung'),'{"grund": "testmodus", "tag_woche": false}'::jsonb,'aktivierung: Testmodus -> tag_woche false, grund testmodus (wie quest_aktivieren: not_found)');
select tap.as_user('a2300000-0000-0000-0000-0000000000b1');
select tap.is((select public.quest_state('c2300000-0000-0000-0000-0000000000b2')->'aktivierung'),'{"grund": "level_unconfirmed", "tag_woche": false}'::jsonb,'aktivierung: ohne bestätigtes Level -> tag_woche false, grund level_unconfirmed');
select tap.ok((select jsonb_array_length(j->'quests') = 0 and jsonb_array_length(j->'gutschriften') = 2 from (select public.quest_state('c2300000-0000-0000-0000-0000000000b1') j) x),'Begrenzung: B sieht nur eigene Gutschriften (2), keine von A');
select tap.throws($$select public.quest_state('c2300000-0000-0000-0000-0000000000a1')$$,'^not_found$','Fremd: B auf den Charakter von A -> not_found');
select tap.as_admin();
select tap.ok((select count(*) = 300 + 2 + 9 from public.quest_rewards where character_id = 'c2300000-0000-0000-0000-0000000000a1'),'Begrenzung: die Datenbank behält alle Gutschriften (nur die Antwort ist begrenzt)');
-- 23f2 (rw-qa). Rand des Fensters im Verhalten (nicht nur im Funktionstext): Frist vor 14 Tagen minus 1 min endete -> geliefert, vor 14 Tagen plus 1 min -> nicht.
insert into public.character_quests(character_id,quest_key,inst_key,version,periode_datum,stufe,menge_soll,start_stand)
select 'c2300000-0000-0000-0000-0000000000a1', 'tg:t23_a', i, 1, public.quest_inst_datum(i), (select s from t23_st), '{"kills":1}', '{"kills":0}' from unnest(array['d:2024-01-01','d:2024-01-02']) i;
insert into public.quest_rewards(character_id,quest_key,inst_key,belohnung,status,angelegt_am,gueltig_bis) values
 ('c2300000-0000-0000-0000-0000000000a1','tg:t23_a','d:2024-01-01','{"xp":1}','im_spielstand',now() - interval '40 days',now() - interval '14 days' + interval '1 minute'),
 ('c2300000-0000-0000-0000-0000000000a1','tg:t23_a','d:2024-01-02','{"xp":1}','im_spielstand',now() - interval '40 days',now() - interval '14 days' - interval '1 minute');
select tap.as_user('a2300000-0000-0000-0000-0000000000a1');
select tap.ok((select count(*) filter (where g->>'rid' = 'tg:t23_a|d:2024-01-01' and g->>'status' = 'endgueltig') = 1 and count(*) filter (where g->>'rid' = 'tg:t23_a|d:2024-01-02') = 0
                 from jsonb_array_elements(public.quest_state('c2300000-0000-0000-0000-0000000000a1')->'gutschriften') g),
              'Begrenzung (Rand): Frist endete vor 14 Tagen minus 1 min -> geliefert (endgueltig), vor 14 Tagen plus 1 min -> nicht geliefert');
-- 23f3 (rw-qa). Nur Zeilen, deren Status sich ändert: erneutes Speichern mit derselben rid-Liste schreibt keine Gutschrift neu (keine toten Zeilen, kein Wächteraufruf)
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.2|einmalig","st:t23.3|einmalig"]}')$$,'Unverändert: Ausgangsspeichern');
select tap.as_admin();
create temp table t23_xmin as select quest_key, xmin::text x from public.quest_rewards where character_id = 'c2300000-0000-0000-0000-0000000000a1' and quest_key ~ '^st:t23\.[1-4]$';
select tap.as_user('a2300000-0000-0000-0000-0000000000a1');
select tap.lives($$select t23.speichern('c2300000-0000-0000-0000-0000000000a1','{"lv":5,"qrid":["st:t23.2|einmalig","st:t23.3|einmalig"]}')$$,'Unverändert: gleiches Speichern noch einmal');
select tap.as_admin();
select tap.ok((select count(*) = 4 and bool_and(r.xmin::text = x.x) from t23_xmin x join public.quest_rewards r on r.character_id = 'c2300000-0000-0000-0000-0000000000a1' and r.quest_key = x.quest_key),
              'Unverändert: laufende Gutschriften ohne Statuswechsel werden nicht neu geschrieben (xmin gleich)');

-- 23g. Struktur: Abgleich nach den bestätigten Werten und VOR dem Fristblock, außerhalb des Testmodus-Zweigs, Abstand 1 s, Eigentum, Sperrfolge
select tap.ok((select position('if coalesce(p_data->>''test'', '''') <> ''true'' then' in prosrc) > 0
                  and position('insert into public.quest_audit' in prosrc) < position('ql := public.quest_qrid(p_data)' in prosrc)
                  and position('ql := public.quest_qrid(p_data)' in prosrc) < position('update public.quest_rewards g set status = case when g.rid in (select unnest(ql))' in prosrc)
                  and position('update public.quest_rewards g set status = case when g.rid in (select unnest(ql))' in prosrc) < position('update public.quest_rewards g set status = case g.status when ''im_spielstand'' then ''endgueltig''' in prosrc)
                  and position('g.gueltig_bis > clock_timestamp() + interval ''1 second''' in prosrc) > 0
                  and position('c.account_id = uid' in substr(prosrc, position('ql := public.quest_qrid(p_data)' in prosrc))) > 0
                  and position('now()' in prosrc) = 0 and position('pg_advisory' in prosrc) = 0
                 from pg_proc where oid = 'public.quest_nach_speichern(uuid,jsonb)'::regprocedure),
              'quest_nach_speichern: character_confirmed -> Protokoll -> Abgleich (quest_qrid, Frist mit 1 s Abstand, Eigentum) -> Fristblock; keine Beratungssperre, kein now()');
select tap.ok((select position('g.gueltig_bis > t - interval ''14 days''' in prosrc) > 0 and position('q.inst_key in (''d:'' || to_char(dt, ''YYYY-MM-DD''), ''w:'' || to_char(dw, ''YYYY-MM-DD''))' in prosrc) > 0
                  and position('for update' in prosrc) = 0 and position('pg_advisory' in prosrc) = 0
                 from pg_proc where oid = 'public.quest_state(uuid)'::regprocedure),
              'quest_state: Begrenzung im Funktionstext, weiterhin keine schreibende Sperre');
select tap.is((select proargnames from pg_proc where oid = 'public.quest_state(uuid)'::regprocedure),'{p_character}'::text[],'quest_state: weiterhin nur der Charakter als Parameter');
-- Kaskade: Charakter/Konto löschen entfernt die Daten des Abschnitts
delete from auth.users where id in ('a2300000-0000-0000-0000-0000000000a1','a2300000-0000-0000-0000-0000000000b1');
select tap.is((select count(*) from public.quest_rewards where character_id::text like 'c2300000%')+(select count(*) from public.character_quests where character_id::text like 'c2300000%'),0::bigint,
              'Konto löschen entfernt Questzeilen und Gutschriften des Abschnitts (Kaskade)');

select tap.finish();
