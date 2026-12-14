// Quest-System Paket 2 (docs/QUEST_PAKET2_BERICHT.md): Sperrreihenfolge von public.quest_state gegen Speichern und Löschen (B-4/B-6),
// Wettlauf beim Anlegen der Rotation und Gleichwertigkeit von migration_q1/rollback_q1 mit supabase/schema.sql.
// Paket 3a (docs/QUEST_PAKET3A_BERICHT.md): QS-13 save_character mit Bestätigung (character_confirmed, quest_audit, quest_rewards) gegen Löschen und
// quest_state, QS-14 Katalogvergleich Q1 + Q2 = schema.sql und Rollback Q2 = Q1-Stand, QS-15 lock_timeout und Vorprüfungen (B4, Q1, Q2) von Migration/Rollback Q2.
// Paket 3b (docs/QUEST_PAKET3B_BERICHT.md): QS-16 quest_complete ∥ quest_complete (genau eine Gutschrift), QS-17 quest_aktivieren ∥ save_character über eine
// Stufengrenze, QS-18 quest_complete ∥ delete_account/delete_character/Mehrzeilen-DELETE, QS-19 Mischlast, QS-20 Katalogvergleich, lock_timeout und Vorprüfungen Q3.
// Paket 3d (docs/QUEST_PAKET3D_BERICHT.md): QS-21 save_character mit rid-Liste (Abgleich offen <-> im_spielstand) ∥ quest_complete, beide Reihenfolgen und
// Mischlast; QS-22 Katalogvergleich Q4 (Q1 -> Q4 in QS-10/14), lock_timeout und Vorprüfungen von Migration/Rollback Q4, rollback_q3 verweigert bei Q4.
// Q5 (docs/QUEST_Q5_LEVELKURVE.md): QS-23 Levelbremse nach XP-Kurve v2 – Katalogvergleich Q4 + Q5 = schema.sql (in QS-10), lock_timeout, Vorprüfungen
// (md5 der Ausgangs-/Zielfassung) von Migration/Rollback Q5, Wirkung auf das bestätigte Level, rollback_q4 verweigert bei Q5.
// Lokales PostgreSQL mit Attrappe der Supabase-Rollen (prod-env.mjs: schema.sql + rwi 01–05). NICHT ECHT: kein GoTrue, kein PostgREST.
// Haltepunkte nur in der Testdatenbank (Schema testhook): eine Sitzung hält ihre Sperren an einem Tor, bis der Test es öffnet.
import { setup, counter, STUB, SCHEMA } from './prod-env.mjs';
import { startCluster } from './pg.mjs';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
const ROOT = join(dirname(fileURLToPath(import.meta.url)), '../../..');
const PORT = +(process.env.PORT || 54791);
const MIX = +(process.env.Q_MIX || 40);
const { ok, done } = counter();
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const E = await setup(PORT); const { q, cl } = E;
const dl = (r) => /deadlock detected/.test(r.err || '');
const line = (r) => ((r.err || r.out || '').split('\n').find((l) => /ERROR/.test(l)) || (r.err || r.out || '')).slice(0, 140);
const S = (name, body, o = {}) => cl.psql([`set application_name = '${name}';`, `set statement_timeout = '40s';`,
  o.role ? `set role ${o.role}; set search_path = "$user", public;` : '', o.claims ? `set request.jwt.claims = '${JSON.stringify(o.claims)}';` : '', body].join('\n'));
const user = (a, extra = {}) => ({ role: 'authenticated', claims: { sub: a.id, role: 'authenticated', ...extra } });
const state = async (name) => q(`select coalesce(string_agg(coalesce(wait_event_type,'') || ':' || coalesce(wait_event,'') || ':' || state, ','),'') from pg_stat_activity where application_name = '${name}'`);
const waitState = async (name, re, ms = 15000) => { const t0 = Date.now(); let s = ''; while (Date.now() - t0 < ms) { s = await state(name); if (re.test(s)) return s; await sleep(40); } throw new Error(`Zeitüberschreitung: ${name} erreicht ${re} nicht (zuletzt ${s})`); };
const LOCKROW = /Lock:(tuple|transactionid)/, GATE = /Lock:advisory/;
let gk = 700000, nacc = 0;
await q(`create schema testhook; grant usage on schema testhook to public;
create function testhook.gate(k bigint) returns void language plpgsql as $$ begin perform pg_advisory_lock_shared(k); perform pg_advisory_unlock_shared(k); end $$;
grant execute on all functions in schema testhook to public;`);
// Tor: hält eine exklusive Beratungssperre; Sitzungen, die testhook.gate(k) aufrufen, warten dort (mit allen bis dahin genommenen Sperren)
const gate = async () => { const k = ++gk; const p = cl.psql(`set application_name = 'GATE${k}'; select pg_advisory_lock(${k}); select pg_sleep(600);`);
  const t0 = Date.now(); while (+(await q(`select count(*) from pg_locks where locktype='advisory' and objid=${k} and granted`)) === 0) { if (Date.now() - t0 > 10000) throw new Error('Tor nicht gesetzt'); await sleep(30); }
  return { k, open: async () => { await q(`select pg_terminate_backend(pid) from pg_stat_activity where application_name = 'GATE${k}'`); await p; } }; };
const acc = async (n = 1) => { const a = await E.account(`qsp${++nacc}`, n);
  for (const c of a.chars) await q(`insert into public.character_confirmed(character_id, level, zaehler) values ('${c}', 30, '{"kills":5}');
    insert into public.character_quests(character_id, quest_key, inst_key, version) values ('${c}', 'st:test.1', 'einmalig', 1);
    insert into public.quest_rewards(character_id, quest_key, inst_key, belohnung) values ('${c}', 'st:test.1', 'einmalig', '{"xp":1}');`);
  return a; };
const session = async (a) => { const sid = await q(`select gen_random_uuid()`); await q(`insert into auth.sessions(id,user_id,created_at) values ('${sid}','${a.id}', now()); insert into auth.mfa_amr_claims(session_id,authentication_method,created_at) values ('${sid}','password', now())`); return sid; };
const QS = (a, c) => `select public.quest_state('${c}')`;
const leftovers = async (a) => +(await q(`select (select count(*) from public.character_quests q where not exists (select 1 from public.characters c where c.character_id = q.character_id))
  + (select count(*) from public.quest_rewards r where not exists (select 1 from public.characters c where c.character_id = r.character_id))
  + (select count(*) from public.character_confirmed f where not exists (select 1 from public.characters c where c.character_id = f.character_id))
  + (select count(*) from public.quest_audit u where not exists (select 1 from public.characters c where c.character_id = u.character_id))`));
const scen = async (name, fn) => { try { await fn(); } catch (e) { ok(false, `${name}: Ablauf`, e.message.slice(0, 160)); } };

// Testkatalog (keine Spielinhalte): Story-Vorlage für Questzeilen, Tagesvorlagen für die Rotation
await q(`insert into public.quest_defs(quest_key,version,bereich,ziele) values ('st:test.1',1,'story','[{"typ":"kills","basis":1}]'),('st:test.2',1,'story','[{"typ":"kills","basis":1}]'),
  ('tg:test_a',1,'tag','[{"typ":"kills","basis":5}]'),('tg:test_b',1,'tag','[{"typ":"kills","basis":5}]'),('tg:test_c',1,'tag','[{"typ":"kills","basis":5}]'),('tg:test_d',1,'tag','[{"typ":"kills","basis":5}]');
  insert into public.quest_pools(periode_typ,quest_key,version,gewicht) values ('tag','tg:test_a',1,1),('tag','tg:test_b',1,2),('tag','tg:test_c',1,3),('tag','tg:test_d',1,4);`);

// QS-1/QS-2: quest_state ∥ delete_account (Profil exklusiv), beide Reihenfolgen
await scen('QS-1', async () => { const A = await acc(1), g = await gate(), sid = await session(A);
  const H = S('QS', `begin; ${QS(A, A.chars[0])}; select testhook.gate(${g.k}); commit;`, user(A)); await waitState('QS', GATE);
  const D = S('DA', `select public.delete_account('${A.name}')`, user(A, { session_id: sid })); const ws = await waitState('DA', LOCKROW);
  await g.open(); const [rh, rd] = await Promise.all([H, D]);
  ok(!dl(rh) && !dl(rd) && rh.code === 0 && rd.code === 0 && (await q(`select count(*) from public.profiles where account_id='${A.id}'`)) === '0' && (await leftovers()) === 0,
     `QS-1: quest_state hält Profil (key share) und Charakter ∥ delete_account – Löschung wartet am Profil (${ws}), 0 × 40P01, Questdaten mit dem Konto entfernt`, `${line(rh)} | ${line(rd)}`); });
await scen('QS-2', async () => { const A = await acc(1), g = await gate(), sid = await session(A);
  const D = S('DA', `begin; select public.delete_account('${A.name}'); select testhook.gate(${g.k}); commit;`, user(A, { session_id: sid })); await waitState('DA', GATE);
  const H = S('QS', QS(A, A.chars[0]), user(A)); const ws = await waitState('QS', LOCKROW);
  await g.open(); const [rd, rh] = await Promise.all([D, H]);
  ok(!dl(rh) && !dl(rd) && rd.code === 0 && /not_found/.test(rh.err) && (await leftovers()) === 0,
     `QS-2: delete_account hält Profil (exklusiv) ∥ quest_state – quest_state wartet am Profil (${ws}), danach not_found, 0 × 40P01`, `${line(rd)} | ${line(rh)}`); });
// QS-3/QS-4: quest_state ∥ save_character (Profil key share -> Charakter for update), beide Reihenfolgen
await scen('QS-3', async () => { const A = await acc(1), g = await gate(); const v = await q(`select version from public.characters where character_id='${A.chars[0]}'`);
  const H = S('QS', `begin; ${QS(A, A.chars[0])}; select testhook.gate(${g.k}); commit;`, user(A)); await waitState('QS', GATE);
  const W = S('SC', `select public.save_character('${A.chars[0]}', ${v}, '{"lv":31}')`, user(A)); const ws = await waitState('SC', LOCKROW);
  await g.open(); const [rh, rw] = await Promise.all([H, W]);
  ok(!dl(rh) && !dl(rw) && rh.code === 0 && rw.code === 0 && (await q(`select level from public.characters where character_id='${A.chars[0]}'`)) === '31',
     `QS-3: quest_state hält Charakter (key share) ∥ save_character – Speichern wartet kurz (${ws}) und gelingt, 0 × 40P01`, `${line(rh)} | ${line(rw)}`); });
await scen('QS-4', async () => { const A = await acc(1), g = await gate(); const v = await q(`select version from public.characters where character_id='${A.chars[0]}'`);
  const W = S('SC', `begin; select public.save_character('${A.chars[0]}', ${v}, '{"lv":32}'); select testhook.gate(${g.k}); commit;`, user(A)); await waitState('SC', GATE);
  const H = S('QS', QS(A, A.chars[0]), user(A)); const ws = await waitState('QS', LOCKROW);
  await g.open(); const [rw, rh] = await Promise.all([W, H]);
  const st = rh.code === 0 ? JSON.parse(rh.out.split('\n').pop()) : null;
  ok(!dl(rh) && !dl(rw) && rw.code === 0 && st && st.stufe === 4 && st.bestaetigt.level === 30,
     `QS-4: save_character hält Charakter (for update) ∥ quest_state – quest_state wartet (${ws}), Stufe bleibt aus dem bestätigten Level (30 -> 4), nicht aus dem gespeicherten lv 32`, `${line(rw)} | ${line(rh)}`); });
// QS-5/QS-6: quest_state ∥ delete_character (Profil key share -> Charakter -> Beratungssperre -> Löschen, B-2/B-5), beide Reihenfolgen
await scen('QS-5', async () => { const A = await acc(1), g = await gate();
  const H = S('QS', `begin; ${QS(A, A.chars[0])}; select testhook.gate(${g.k}); commit;`, user(A)); await waitState('QS', GATE);
  const D = S('DC', `select public.delete_character('${A.chars[0]}')`, user(A)); const ws = await waitState('DC', LOCKROW);
  await g.open(); const [rh, rd] = await Promise.all([H, D]);
  ok(!dl(rh) && !dl(rd) && rh.code === 0 && rd.code === 0 && (await leftovers()) === 0,
     `QS-5: quest_state hält Charakter ∥ delete_character – Löschung wartet an der Charakterzeile (${ws}), danach Questdaten per Kaskade entfernt, 0 × 40P01`, `${line(rh)} | ${line(rd)}`); });
await scen('QS-6', async () => { const A = await acc(1), g = await gate();
  const D = S('DC', `begin; select public.delete_character('${A.chars[0]}'); select testhook.gate(${g.k}); commit;`, user(A)); await waitState('DC', GATE);
  const H = S('QS', QS(A, A.chars[0]), user(A)); const ws = await waitState('QS', LOCKROW);
  await g.open(); const [rd, rh] = await Promise.all([D, H]);
  ok(!dl(rh) && !dl(rd) && rd.code === 0 && /not_found/.test(rh.err) && (await leftovers()) === 0,
     `QS-6: delete_character hält Charakter ∥ quest_state – quest_state wartet (${ws}), danach not_found, 0 × 40P01`, `${line(rd)} | ${line(rh)}`); });
// QS-7: mehrzeiliges DELETE (B-6, Übergangstabelle + sortierte Beratungssperren) hält ∥ quest_state auf einem der Charaktere
await scen('QS-7', async () => { const A = await acc(2), g = await gate();
  const D = S('MD', `begin; delete from public.characters where character_id in ('${A.chars[0]}','${A.chars[1]}'); select testhook.gate(${g.k}); commit;`); await waitState('MD', GATE);
  const H = S('QS', QS(A, A.chars[1]), user(A)); const ws = await waitState('QS', LOCKROW);
  await g.open(); const [rd, rh] = await Promise.all([D, H]);
  ok(!dl(rh) && !dl(rd) && rd.code === 0 && /not_found/.test(rh.err) && (await leftovers()) === 0,
     `QS-7: Mehrzeilen-DELETE auf characters (B-6) ∥ quest_state – quest_state wartet (${ws}), danach not_found; Kaskade entfernt Questdaten, 0 × 40P01`, `${line(rd)} | ${line(rh)}`); });
// QS-8: Rotation gleichzeitig anlegen (zwei Sitzungen, gleiche neue Periode) – genau eine Zeile, gleiche Auswahl; nach Abbruch der ersten legt die zweite an
await scen('QS-8', async () => { const g = await gate(), d = '2032-06-01';
  const R1 = S('R1', `begin; select public.quest_rotation_sichern('tag','${d}'); select testhook.gate(${g.k}); commit;`); await waitState('R1', GATE);
  const R2 = S('R2', `select public.quest_rotation_sichern('tag','${d}')`); const ws = await waitState('R2', LOCKROW);
  await g.open(); const [r1, r2] = await Promise.all([R1, R2]);
  const n = await q(`select count(*) from public.quest_rotation where periode_typ='tag' and periode_datum='${d}'`);
  const same = await q(`select (select quest_keys from public.quest_rotation where periode_typ='tag' and periode_datum='${d}') = (select array_agg(quest_key order by o) from public.quest_rotation_wahl('tag','${d}') with ordinality w(quest_key,version,o))`);
  ok(r1.code === 0 && r2.code === 0 && n === '1' && same === 't', `QS-8: gleichzeitiges Anlegen der Rotation – zweite Sitzung wartet am Schlüssel (${ws}) und ändert nichts; genau 1 Zeile = deterministische Auswahl`, `${line(r1)} | ${line(r2)} | n=${n}`);
  const g2 = await gate(), d2 = '2032-06-03';
  const A1 = S('R3', `begin; select public.quest_rotation_sichern('tag','${d2}'); select testhook.gate(${g2.k}); rollback;`); await waitState('R3', GATE);
  const A2 = S('R4', `select public.quest_rotation_sichern('tag','${d2}')`); await waitState('R4', LOCKROW);
  await g2.open(); await Promise.all([A1, A2]);
  ok((await q(`select count(*) from public.quest_rotation where periode_typ='tag' and periode_datum='${d2}'`)) === '1', 'QS-8b: bricht die erste Sitzung ab, legt die wartende Sitzung die Rotation an (genau 1 Zeile)'); });
// QS-9: Mischlast ohne Tor – quest_state, save_character, delete_character, delete_account gleichzeitig
await scen('QS-9', async () => { let n40 = 0, bad = 0;
  for (let i = 0; i < MIX; i++) { const A = await acc(2), sid = await session(A); const v = await q(`select version from public.characters where character_id='${A.chars[0]}'`);
    const set = (a) => `set role authenticated; set search_path = "$user", public; set request.jwt.claims = '${JSON.stringify(a)}';`;
    const rs = await E.parallel([
      `${set({ sub: A.id, role: 'authenticated' })} ${QS(A, A.chars[0])}`,
      `${set({ sub: A.id, role: 'authenticated' })} ${QS(A, A.chars[1])}`,
      `${set({ sub: A.id, role: 'authenticated' })} select public.save_character('${A.chars[0]}', ${v}, '{"lv":33}')`,
      i % 2 ? `${set({ sub: A.id, role: 'authenticated' })} select public.delete_character('${A.chars[1]}')` : `${set({ sub: A.id, role: 'authenticated', session_id: sid })} select public.delete_account('${A.name}')`], 300);
    n40 += rs.filter(dl).length; bad += rs.filter((r) => r.code && !/not_found|version_conflict/.test(r.err)).length; }
  ok(n40 === 0 && bad === 0 && (await leftovers()) === 0, `QS-9: Mischlast (${MIX} Runden: 2 × quest_state ∥ save_character ∥ delete_character/delete_account) – 0 × 40P01, nur erwartete Meldungen, keine verwaisten Questdaten`, `40P01=${n40} andere=${bad}`); });

// QS-13 (Paket 3a): save_character schreibt jetzt nach dem Update character_confirmed (for update), quest_audit und abgelaufene Gutschriften.
// Gegen delete_account, delete_character, Mehrzeilen-DELETE und quest_state, je beide Reihenfolgen, mit Haltepunkt NACH dem Speichern (alle Sperren gehalten).
const acc13 = async (n = 1) => { const a = await acc(n);
  for (const c of a.chars) await q(`insert into public.character_quests(character_id, quest_key, inst_key, version) values ('${c}', 'st:test.2', 'einmalig', 1);
    insert into public.quest_rewards(character_id, quest_key, inst_key, belohnung, status, angelegt_am, gueltig_bis) values ('${c}', 'st:test.2', 'einmalig', '{"xp":2}', 'im_spielstand', now() - interval '20 days', now() - interval '6 days');`);
  return a; };
const SAVE13 = (c, v) => `select public.save_character('${c}', ${v}, '{"lv":33,"stats":{"kills":99999,"walk":5}}')`;
const ver = (c) => q(`select version from public.characters where character_id='${c}'`);
const bestaetigt = (c) => q(`select coalesce((select (zaehler->>'kills') || '/' || (select status from public.quest_rewards where character_id='${c}' and quest_key='st:test.2') || '/' || (select count(*) from public.quest_audit where character_id='${c}') from public.character_confirmed where character_id='${c}'), '-')`);
// Achtung: das Promise der haltenden Sitzung in ein Objekt packen (eine async-Funktion, die ein Promise zurückgibt, würde dessen Ende mit abwarten)
const halten = async (name, body, o, g) => { const p = S(name, `begin; ${body}; select testhook.gate(${g.k}); commit;`, o); await waitState(name, GATE); return { p }; };
await scen('QS-13a', async () => { const A = await acc13(1), g = await gate(), sid = await session(A), v = await ver(A.chars[0]);
  const { p: W } = await halten('SC', SAVE13(A.chars[0], v), user(A), g);
  const D = S('DA', `select public.delete_account('${A.name}')`, user(A, { session_id: sid })); const ws = await waitState('DA', LOCKROW);
  await g.open(); const [rw, rd] = await Promise.all([W, D]);
  ok(!dl(rw) && !dl(rd) && rw.code === 0 && rd.code === 0 && (await q(`select count(*) from public.profiles where account_id='${A.id}'`)) === '0' && (await leftovers()) === 0,
     `QS-13a: save_character mit Bestätigung hält Profil/Charakter/character_confirmed ∥ delete_account – Löschung wartet (${ws}), 0 × 40P01, bestätigte Werte und Protokoll mit dem Konto entfernt`, `${line(rw)} | ${line(rd)}`); });
await scen('QS-13b', async () => { const A = await acc13(1), g = await gate(), sid = await session(A), v = await ver(A.chars[0]);
  const { p: D } = await halten('DA', `select public.delete_account('${A.name}')`, user(A, { session_id: sid }), g);
  const W = S('SC', SAVE13(A.chars[0], v), user(A)); const ws = await waitState('SC', LOCKROW);
  await g.open(); const [rd, rw] = await Promise.all([D, W]);
  ok(!dl(rw) && !dl(rd) && rd.code === 0 && /version_conflict/.test(rw.err) && (await leftovers()) === 0,
     `QS-13b: delete_account hält Profil ∥ save_character – Speichern wartet am Profil (${ws}), danach version_conflict, 0 × 40P01`, `${line(rd)} | ${line(rw)}`); });
await scen('QS-13c', async () => { const A = await acc13(1), g = await gate(), v = await ver(A.chars[0]);
  const { p: W } = await halten('SC', SAVE13(A.chars[0], v), user(A), g);
  const D = S('DC', `select public.delete_character('${A.chars[0]}')`, user(A)); const ws = await waitState('DC', LOCKROW);
  await g.open(); const [rw, rd] = await Promise.all([W, D]);
  ok(!dl(rw) && !dl(rd) && rw.code === 0 && rd.code === 0 && (await leftovers()) === 0,
     `QS-13c: save_character mit Bestätigung ∥ delete_character – Löschung wartet an der Charakterzeile (${ws}), Kaskade entfernt bestätigte Werte und Protokoll, 0 × 40P01`, `${line(rw)} | ${line(rd)}`); });
await scen('QS-13d', async () => { const A = await acc13(1), g = await gate(), v = await ver(A.chars[0]);
  const { p: D } = await halten('DC', `select public.delete_character('${A.chars[0]}')`, user(A), g);
  const W = S('SC', SAVE13(A.chars[0], v), user(A)); const ws = await waitState('SC', LOCKROW);
  await g.open(); const [rd, rw] = await Promise.all([D, W]);
  ok(!dl(rw) && !dl(rd) && rd.code === 0 && /version_conflict/.test(rw.err) && (await leftovers()) === 0,
     `QS-13d: delete_character hält Charakter ∥ save_character – Speichern wartet (${ws}), danach version_conflict, 0 × 40P01`, `${line(rd)} | ${line(rw)}`); });
await scen('QS-13e', async () => { const A = await acc13(2), g = await gate(), v = await ver(A.chars[1]);
  const { p: W } = await halten('SC', SAVE13(A.chars[1], v), user(A), g);
  const D = S('MD', `delete from public.characters where character_id in ('${A.chars[0]}','${A.chars[1]}')`); const ws = await waitState('MD', LOCKROW);
  await g.open(); const [rw, rd] = await Promise.all([W, D]);
  ok(!dl(rw) && !dl(rd) && rw.code === 0 && rd.code === 0 && (await leftovers()) === 0,
     `QS-13e: save_character mit Bestätigung ∥ Mehrzeilen-DELETE (B-6) – DELETE wartet (${ws}), Kaskade vollständig, 0 × 40P01`, `${line(rw)} | ${line(rd)}`); });
await scen('QS-13f', async () => { const A = await acc13(2), g = await gate(), v = await ver(A.chars[1]);
  const { p: D } = await halten('MD', `delete from public.characters where character_id in ('${A.chars[0]}','${A.chars[1]}')`, {}, g);
  const W = S('SC', SAVE13(A.chars[1], v), user(A)); const ws = await waitState('SC', LOCKROW);
  await g.open(); const [rd, rw] = await Promise.all([D, W]);
  ok(!dl(rw) && !dl(rd) && rd.code === 0 && /version_conflict/.test(rw.err) && (await leftovers()) === 0,
     `QS-13f: Mehrzeilen-DELETE hält Charaktere ∥ save_character – Speichern wartet (${ws}), danach version_conflict, 0 × 40P01`, `${line(rd)} | ${line(rw)}`); });
await scen('QS-13g', async () => { const A = await acc13(1), g = await gate(), v = await ver(A.chars[0]);
  const { p: W } = await halten('SC', SAVE13(A.chars[0], v), user(A), g);
  const H = S('QS', QS(A, A.chars[0]), user(A)); const ws = await waitState('QS', LOCKROW);
  await g.open(); const [rw, rh] = await Promise.all([W, H]);
  const st = rh.code === 0 ? JSON.parse(rh.out.split('\n').pop()) : null;
  ok(!dl(rw) && !dl(rh) && rw.code === 0 && st && Object.keys(st.bestaetigt.zaehler).length === 43 && st.bestaetigt.zaehler.kills === 5 && st.bestaetigt.level === 30,
     `QS-13g: save_character mit Bestätigung ∥ quest_state – quest_state wartet (${ws}) und sieht danach den neuen bestätigten Stand (alle 43 Schlüssel; kills und Level unverändert: Zeile ohne Zeitbezug, Bucket beginnt jetzt), 0 × 40P01`, `${line(rw)} | ${line(rh)}`); });
await scen('QS-13h', async () => { const A = await acc13(1), g = await gate(), v = await ver(A.chars[0]);
  const { p: H } = await halten('QS', QS(A, A.chars[0]), user(A), g);
  const W = S('SC', SAVE13(A.chars[0], v), user(A)); const ws = await waitState('SC', LOCKROW);
  await g.open(); const [rh, rw] = await Promise.all([H, W]); const b = await bestaetigt(A.chars[0]);
  ok(!dl(rw) && !dl(rh) && rh.code === 0 && rw.code === 0 && /^5\/endgueltig\/1$/.test(b),
     `QS-13h: quest_state hält Charakter (key share) ∥ save_character – Speichern wartet (${ws}) und gelingt: Gutschrift nach Fristende endgueltig, Rückstand protokolliert (${b}), 0 × 40P01`, `${line(rh)} | ${line(rw)}`); });
await scen('QS-13i', async () => { let n40 = 0, bad = 0, erst = '';
  for (let i = 0; i < MIX; i++) { const A = await acc13(2), sid = await session(A); const v0 = await ver(A.chars[0]), v1 = await ver(A.chars[1]);
    const set = (a) => `set role authenticated; set search_path = "$user", public; set request.jwt.claims = '${JSON.stringify(a)}';`, me = { sub: A.id, role: 'authenticated' };
    const rs = await E.parallel([
      `${set(me)} ${SAVE13(A.chars[0], v0)}`, `${set(me)} ${SAVE13(A.chars[0], v0)}`, `${set(me)} ${SAVE13(A.chars[1], v1)}`,
      `${set(me)} ${QS(A, A.chars[0])}`, `${set(me)} ${QS(A, A.chars[1])}`,
      i % 3 === 0 ? `${set({ ...me, session_id: sid })} select public.delete_account('${A.name}')`
        : i % 3 === 1 ? `${set(me)} select public.delete_character('${A.chars[1]}')` : `delete from public.characters where character_id in ('${A.chars[0]}','${A.chars[1]}')`], 300);
    // email_not_verified: save_character prüft is_verified vor der Profilsperre (B4-Bestand); ist das Konto gerade gelöscht, kommt diese Meldung statt
    // version_conflict (wie die erlaubten Meldungen in b2-sperren.mjs, V6-13). Keine Änderung durch Paket 3a.
    const b = rs.filter((r) => r.code && !/not_found|version_conflict|email_not_verified/.test(r.err)); if (b.length && !erst) erst = line(b[0]);
    n40 += rs.filter(dl).length; bad += b.length; }
  ok(n40 === 0 && bad === 0 && (await leftovers()) === 0, `QS-13i: Mischlast (${MIX} Runden: 3 × save_character mit Bestätigung ∥ 2 × quest_state ∥ delete_account/delete_character/Mehrzeilen-DELETE) – 0 × 40P01, nur erwartete Meldungen, keine verwaisten Questdaten`, `40P01=${n40} andere=${bad} ${erst}`); });

// QS-16 … QS-19 (Paket 3b): quest_aktivieren/quest_complete sperren Profil (key share) -> Charakter (for no key update) -> character_confirmed (for share)
// -> Questzeilen -> Gutschriften. Konten aus acc() haben bestätigtes Level 30 und kills 5; die Tagesrotation stammt aus dem Testpool (kills, basis 5).
const QC = (c, k, i) => `select public.quest_complete('${c}', '${k}', '${i}')`;
const QA = (c) => `select public.quest_aktivieren('${c}')`;
const jline = (r) => (r.out || '').split('\n').find((l) => l.startsWith('{')) || '';
const acc16 = async (n = 1) => { const a = await acc(n);
  for (const c of a.chars) { const r = await E.as('authenticated', a.id, QA(c)); if (r.code) throw new Error('Aktivierung: ' + r.err.slice(0, 160));
    await q(`update public.character_confirmed set zaehler = zaehler || '{"kills":50}' where character_id='${c}'`); }
  return a; };
const ersteQuest = async (c) => (await q(`select quest_key || ' ' || inst_key from public.character_quests where character_id='${c}' and periode_datum is not null order by quest_key limit 1`)).split(' ');
const gutschriften = (c) => q(`select count(*) from public.quest_rewards where character_id='${c}' and inst_key like 'd:%'`);
await scen('QS-16', async () => { const A = await acc16(1), [k, i] = await ersteQuest(A.chars[0]), g = await gate();
  const { p: H } = await halten('QC1', QC(A.chars[0], k, i), user(A), g);
  const W = S('QC2', QC(A.chars[0], k, i), user(A)); const ws = await waitState('QC2', LOCKROW);
  await g.open(); const [r1, r2] = await Promise.all([H, W]); const j1 = jline(r1), j2 = jline(r2);
  ok(!dl(r1) && !dl(r2) && r1.code === 0 && r2.code === 0 && j1 && j1 === j2 && JSON.parse(j1).quest_status === 'abgeschlossen' && (await gutschriften(A.chars[0])) === '1',
     `QS-16: quest_complete hält Charakter/Questzeile ∥ quest_complete – zweiter Aufruf wartet (${ws}), liefert dieselbe Gutschrift, genau 1 Gutschrift, 0 × 40P01`, `${line(r1)} | ${line(r2)} | ${j1} / ${j2}`);
  const B = await acc16(1), [kb, ib] = await ersteQuest(B.chars[0]);
  const set = `set role authenticated; set search_path = "$user", public; set request.jwt.claims = '${JSON.stringify({ sub: B.id, role: 'authenticated' })}';`;
  const rs = await E.parallel(Array.from({ length: 6 }, () => `${set} ${QC(B.chars[0], kb, ib)}`), 300);
  const js = new Set(rs.map(jline));
  ok(rs.every((r) => r.code === 0 && !dl(r)) && js.size === 1 && (await gutschriften(B.chars[0])) === '1',
     'QS-16b: 6 × quest_complete gleichzeitig (ohne Tor) – alle gelingen mit identischer Antwort, genau 1 Gutschrift', `${rs.filter((r) => r.code).map(line).join(' | ')} antworten=${js.size}`); });
// QS-17: quest_aktivieren ∥ save_character über eine Stufengrenze (bestätigtes Level 15 = Stufe 2; das Speichern hebt es über den Level-Bucket auf 20 = Stufe 3).
// Die festgeschriebene Stufe ist immer die des bestätigten Levels zum Zeitpunkt der Aktivierung (K1-Wächter gilt), beide Reihenfolgen, 0 × 40P01.
const acc17 = async () => { const a = await E.account(`qsp${++nacc}`, 1);
  await q(`insert into public.character_confirmed(character_id, level, zaehler, zeit) values ('${a.chars[0]}', 15, '{"kills":5}', jsonb_build_object('level', round(extract(epoch from clock_timestamp())::numeric - 43200, 6)))`);
  return a; };
const stufen = (c) => q(`select coalesce(string_agg(distinct stufe::text, ','), '-') || '/' || (select level from public.character_confirmed where character_id='${c}') from public.character_quests where character_id='${c}' and periode_datum is not null`);
const SAVE17 = (c, v) => `select public.save_character('${c}', ${v}, '{"lv":20}')`;
await scen('QS-17a', async () => { const A = await acc17(), g = await gate(), v = await ver(A.chars[0]);
  const { p: W } = await halten('SC', SAVE17(A.chars[0], v), user(A), g);
  const H = S('QA', QA(A.chars[0]), user(A)); const ws = await waitState('QA', LOCKROW);
  await g.open(); const [rw, rh] = await Promise.all([W, H]); const st = await stufen(A.chars[0]);
  ok(!dl(rw) && !dl(rh) && rw.code === 0 && rh.code === 0 && st === '3/20',
     `QS-17a: save_character (Level 15 -> 20) hält Charakter ∥ quest_aktivieren – Aktivierung wartet (${ws}) und schreibt Stufe 3 aus dem neuen bestätigten Level fest (${st}), 0 × 40P01`, `${line(rw)} | ${line(rh)}`); });
await scen('QS-17b', async () => { const A = await acc17(), g = await gate(), v = await ver(A.chars[0]);
  const { p: H } = await halten('QA', QA(A.chars[0]), user(A), g);
  const W = S('SC', SAVE17(A.chars[0], v), user(A)); const ws = await waitState('SC', LOCKROW);
  await g.open(); const [rh, rw] = await Promise.all([H, W]); const st = await stufen(A.chars[0]);
  ok(!dl(rw) && !dl(rh) && rw.code === 0 && rh.code === 0 && st === '2/20',
     `QS-17b: quest_aktivieren hält Charakter/character_confirmed ∥ save_character – Speichern wartet (${ws}); Stufe 2 bleibt festgeschrieben, Level danach 20 (${st}), 0 × 40P01`, `${line(rh)} | ${line(rw)}`); });
// QS-18: quest_complete ∥ delete_account / delete_character / Mehrzeilen-DELETE, je beide Reihenfolgen
const fall18 = async (name, del, haltComplete, n = 1) => scen(name, async () => {
  const A = await acc16(n), c = A.chars[n - 1], [k, i] = await ersteQuest(c), sid = await session(A), g = await gate();
  const D = del === 'DA' ? [`select public.delete_account('${A.name}')`, user(A, { session_id: sid })] : del === 'DC' ? [`select public.delete_character('${c}')`, user(A)]
    : [`delete from public.characters where character_id in (${A.chars.map((x) => `'${x}'`).join(',')})`, {}];
  let r1, r2, ws;
  if (haltComplete) { const { p } = await halten('QC', QC(c, k, i), user(A), g); const d = S(del, D[0], D[1]); ws = await waitState(del, LOCKROW); await g.open(); [r1, r2] = await Promise.all([p, d]); }
  else { const { p } = await halten(del, D[0], D[1], g); const h = S('QC', QC(c, k, i), user(A)); ws = await waitState('QC', LOCKROW); await g.open(); [r2, r1] = await Promise.all([p, h]); }
  const erwartet = haltComplete ? r1.code === 0 && /abgeschlossen/.test(jline(r1)) : /not_found/.test(r1.err);
  ok(!dl(r1) && !dl(r2) && r2.code === 0 && erwartet && (await leftovers()) === 0,
     `${name}: ${haltComplete ? `quest_complete hält ∥ ${del} – Löschung wartet (${ws}), danach Questzeilen und Gutschrift per Kaskade entfernt` : `${del} hält ∥ quest_complete – Abschluss wartet (${ws}), danach not_found`}, 0 × 40P01`, `${line(r1)} | ${line(r2)}`); });
await fall18('QS-18a', 'DA', true); await fall18('QS-18b', 'DA', false);
await fall18('QS-18c', 'DC', true); await fall18('QS-18d', 'DC', false);
await fall18('QS-18e', 'MD', true, 2); await fall18('QS-18f', 'MD', false, 2);
// QS-19: Mischlast – 2 × quest_complete, quest_aktivieren, save_character, quest_state auf Charakter 1; quest_complete auf Charakter 2 ∥ Löschen
await scen('QS-19', async () => { let n40 = 0, bad = 0, erst = '', gs = 0, ungleich = 0;
  for (let i = 0; i < MIX; i++) { const A = await acc16(2), sid = await session(A); const [k0, i0] = await ersteQuest(A.chars[0]), [k1, i1] = await ersteQuest(A.chars[1]), v0 = await ver(A.chars[0]);
    const set = (a) => `set role authenticated; set search_path = "$user", public; set request.jwt.claims = '${JSON.stringify(a)}';`, me = { sub: A.id, role: 'authenticated' };
    const rs = await E.parallel([
      `${set(me)} ${QC(A.chars[0], k0, i0)}`, `${set(me)} ${QC(A.chars[0], k0, i0)}`, `${set(me)} ${QA(A.chars[0])}`, `${set(me)} ${SAVE13(A.chars[0], v0)}`, `${set(me)} ${QS(A, A.chars[0])}`,
      `${set(me)} ${QC(A.chars[1], k1, i1)}`,
      i % 3 === 0 ? `${set({ ...me, session_id: sid })} select public.delete_account('${A.name}')`
        : i % 3 === 1 ? `${set(me)} select public.delete_character('${A.chars[1]}')` : `delete from public.characters where character_id in ('${A.chars[0]}','${A.chars[1]}')`], 300);
    // email_not_verified: wie QS-13i (save_character prüft is_verified vor der Profilsperre, B4-Bestand)
    const b = rs.filter((r) => r.code && !/not_found|version_conflict|email_not_verified/.test(r.err)); if (b.length && !erst) erst = line(b[0]);
    n40 += rs.filter(dl).length; bad += b.length;
    if (rs[0].code === 0 && rs[1].code === 0 && jline(rs[0]) !== jline(rs[1])) ungleich++;
    const da = await q(`select count(*) from public.characters where character_id='${A.chars[0]}'`);
    if ((await gutschriften(A.chars[0])) !== (da === '1' && (rs[0].code === 0 || rs[1].code === 0) ? '1' : '0')) gs++; }
  ok(n40 === 0 && bad === 0 && gs === 0 && ungleich === 0 && (await leftovers()) === 0,
     `QS-19: Mischlast (${MIX} Runden: 2 × quest_complete ∥ quest_aktivieren ∥ save_character ∥ quest_state ∥ quest_complete ∥ delete_account/delete_character/Mehrzeilen-DELETE) – 0 × 40P01, nur erwartete Meldungen, je Quest höchstens 1 Gutschrift, gleiche Antworten, keine verwaisten Questdaten`,
     `40P01=${n40} andere=${bad} gutschriften=${gs} ungleich=${ungleich} ${erst}`); });

// QS-21 (Paket 3d): save_character mit rid-Liste (Abgleich offen <-> im_spielstand in quest_nach_speichern) ∥ quest_complete. Beide sperren zuerst Profil und
// Charakterzeile (for update bzw. for no key update) und berühren quest_rewards zuletzt; der Abgleich sieht die Gutschrift genau dann, wenn quest_complete
// vorher festgeschrieben hat (READ COMMITTED, neuer Schnappschuss je Anweisung). Danach gleicht jedes weitere Speichern ab.
const SAVE21 = (c, v, rids) => `select public.save_character('${c}', ${v}, '${JSON.stringify({ lv: 30, stats: { kills: 50 }, ...(rids ? { qrid: rids } : {}) })}')`;
const status21 = (c, rid) => q(`select coalesce((select status from public.quest_rewards where character_id='${c}' and rid='${rid}'), '-') || '/' || (select count(*) from public.quest_rewards where character_id='${c}' and rid='${rid}')`);
await scen('QS-21a', async () => { const A = await acc16(1), c = A.chars[0], [k, i] = await ersteQuest(c), rid = `${k}|${i}`, g = await gate(), v = await ver(c);
  const { p: H } = await halten('QC', QC(c, k, i), user(A), g);
  const W = S('SC', SAVE21(c, v, [rid]), user(A)); const ws = await waitState('SC', LOCKROW);
  await g.open(); const [rc, rw] = await Promise.all([H, W]); const st = await status21(c, rid);
  ok(!dl(rc) && !dl(rw) && rc.code === 0 && rw.code === 0 && st === 'im_spielstand/1',
     `QS-21a: quest_complete hält Charakter ∥ save_character mit der rid – Speichern wartet (${ws}), gleicht danach die neue Gutschrift ab (${st}), 0 × 40P01`, `${line(rc)} | ${line(rw)}`); });
await scen('QS-21b', async () => { const A = await acc16(1), c = A.chars[0], [k, i] = await ersteQuest(c), rid = `${k}|${i}`, g = await gate(), v = await ver(c);
  const { p: W } = await halten('SC', SAVE21(c, v, [rid]), user(A), g);
  const H = S('QC', QC(c, k, i), user(A)); const ws = await waitState('QC', LOCKROW);
  await g.open(); const [rw, rc] = await Promise.all([W, H]); const st = await status21(c, rid);
  const r2 = await E.as('authenticated', A.id, SAVE21(c, await ver(c), [rid])); const st2 = await status21(c, rid);
  const r3 = await E.as('authenticated', A.id, SAVE21(c, await ver(c), null)); const st3 = await status21(c, rid);
  ok(!dl(rc) && !dl(rw) && rc.code === 0 && rw.code === 0 && /"status": ?"offen"/.test(jline(rc)) && st === 'offen/1' && r2.code === 0 && st2 === 'im_spielstand/1' && r3.code === 0 && st3 === 'offen/1',
     `QS-21b: save_character mit der rid hält Charakter ∥ quest_complete – Abschluss wartet (${ws}) und legt danach offen an (${st}); nächstes Speichern mit rid -> ${st2}, ohne rid -> ${st3}, 0 × 40P01`, `${line(rw)} | ${line(rc)} | ${line(r2)} | ${line(r3)}`); });
await scen('QS-21c', async () => { let n40 = 0, bad = 0, erst = '', falsch = 0;
  for (let i = 0; i < MIX; i++) { const A = await acc16(1), c = A.chars[0], [k, ik] = await ersteQuest(c), rid = `${k}|${ik}`, v = await ver(c);
    const set = `set role authenticated; set search_path = "$user", public; set request.jwt.claims = '${JSON.stringify({ sub: A.id, role: 'authenticated' })}';`;
    const rs = await E.parallel([`${set} ${QC(c, k, ik)}`, `${set} ${QC(c, k, ik)}`, `${set} ${SAVE21(c, v, [rid])}`, `${set} ${SAVE21(c, v, i % 2 ? null : [rid, 'x|y'])}`, `${set} ${QS(A, c)}`], 300);
    const b = rs.filter((r) => r.code && !/version_conflict/.test(r.err)); if (b.length && !erst) erst = line(b[0]);
    n40 += rs.filter(dl).length; bad += b.length;
    // danach ist der Status immer aus dem letzten Speichern ableitbar: ein weiteres Speichern mit bzw. ohne rid stellt ihn eindeutig ein
    const st = await status21(c, rid); if (!/^(offen|im_spielstand)\/1$/.test(st)) falsch++;
    await E.as('authenticated', A.id, SAVE21(c, await ver(c), [rid])); if ((await status21(c, rid)) !== 'im_spielstand/1') falsch++;
    await E.as('authenticated', A.id, SAVE21(c, await ver(c), null)); if ((await status21(c, rid)) !== 'offen/1') falsch++; }
  ok(n40 === 0 && bad === 0 && falsch === 0 && (await leftovers()) === 0,
     `QS-21c: Mischlast (${MIX} Runden: 2 × quest_complete ∥ 2 × save_character mit/ohne rid ∥ quest_state) – 0 × 40P01, nur version_conflict, genau 1 Gutschrift je Quest, Status folgt dem gespeicherten Stand`,
     `40P01=${n40} andere=${bad} falsch=${falsch} ${erst}`); });

// QS-10: Migration Q1 und Rollback Q1 entsprechen schema.sql (Katalogvergleich; altes Schema = schema.sql ohne den Q1-Teil)
const MIG = readFileSync(join(ROOT, 'supabase/migration_q1_quest_grundlage.sql'), 'utf8'), RB = readFileSync(join(ROOT, 'supabase/rollback_q1_quest_grundlage.sql'), 'utf8');
const MIG2 = readFileSync(join(ROOT, 'supabase/migration_q2_quest_bestaetigung.sql'), 'utf8'), RB2 = readFileSync(join(ROOT, 'supabase/rollback_q2_quest_bestaetigung.sql'), 'utf8');
const MIG3 = readFileSync(join(ROOT, 'supabase/migration_q3_quest_abschluss.sql'), 'utf8'), RB3 = readFileSync(join(ROOT, 'supabase/rollback_q3_quest_abschluss.sql'), 'utf8');
const MIG4 = readFileSync(join(ROOT, 'supabase/migration_q4_quest_abgleich.sql'), 'utf8'), RB4 = readFileSync(join(ROOT, 'supabase/rollback_q4_quest_abgleich.sql'), 'utf8');
const MIG5 = readFileSync(join(ROOT, 'supabase/migration_q5_level_kurve.sql'), 'utf8'), RB5 = readFileSync(join(ROOT, 'supabase/rollback_q5_level_kurve.sql'), 'utf8');
const MIGB4 = readFileSync(join(ROOT, 'supabase/migration_b4_speichern_reihenfolge.sql'), 'utf8'), RBB4 = readFileSync(join(ROOT, 'supabase/rollback_b4_speichern_reihenfolge.sql'), 'utf8');
// Q2-Anteile außerhalb des Quest-Blocks in schema.sql (Aufruf in save_character, Rechte, Kommentar): fallen für den Stand vor Q2 weg
// Q3-Anteile außerhalb des Quest-Blocks in schema.sql (Rechte der beiden RPCs): fallen für die Stände vor Q3 weg
const Q3ZEILE = (l) => /^grant execute on function public\.quest_(aktivieren|complete)\(/.test(l);
const Q2ZEILE = (l) => /^\s*perform public\.quest_nach_speichern\(/.test(l) || /^revoke all on function public\.quest_nach_speichern\(/.test(l) || /^-- Quest Paket 3a \(Q2\):/.test(l);
// Stand nach Q3 (vor Q4) aus schema.sql: quest_state wörtlich aus migration_q1, quest_nach_speichern wörtlich aus migration_q2 (unabhängige Quellen,
// nicht aus rollback_q4), Paket-3d-Block (quest_qrid) entfernt. Alle früheren Stände bauen darauf auf.
const fnText = (t, name) => { const k = `create or replace function public.${name}(`, a = t.indexOf(k), b = t.indexOf('\nend $$;\n', a);
  if (a < 0 || b < 0 || t.indexOf(k, a + 1) >= 0) throw new Error(`Funktion ${name} nicht eindeutig`); return t.slice(a, b + '\nend $$;\n'.length); };
// Reine SQL-Funktion (endet mit „$$;“ statt „end $$;“), z. B. quest_level_sekunden
const fnSqlText = (t, name) => { const k = `create or replace function public.${name}(`, a = t.indexOf(k), b = t.indexOf('\n$$;\n', a);
  if (a < 0 || b < 0 || t.indexOf(k, a + 1) >= 0) throw new Error(`Funktion ${name} nicht eindeutig`); return t.slice(a, b + '\n$$;\n'.length); };
// Stand nach Q4 (vor Q5) aus schema.sql: quest_level_sekunden wörtlich aus migration_q2 (unabhängige Quelle, nicht aus rollback_q5).
const q4Schema = () => {
  const s = SCHEMA.replace(fnSqlText(SCHEMA, 'quest_level_sekunden'), () => fnSqlText(MIG2, 'quest_level_sekunden'));
  if (s === SCHEMA || /greatest\(p_level - 7, 0\)/.test(s)) throw new Error('Q5-Reste im Q4-Stand');
  return s; };
const Q4S = q4Schema();
const q3Schema = () => {
  let s = Q4S;
  for (const [name, quelle] of [['quest_state', MIG], ['quest_nach_speichern', MIG2]]) s = s.replace(fnText(s, name), () => fnText(quelle, name));
  const von = '------------------------------------------------------------------------------------------------\n-- Quests – Paket 3d', bis = '------------------------------------------------------------------------------------------------\n-- Rechte: erst alles entziehen';
  const a = s.indexOf(von), b = s.indexOf(bis, a + 1); if (a < 0 || b < 0 || s.indexOf(von, a + 1) >= 0) throw new Error('Q4-Block in schema.sql nicht eindeutig');
  s = s.slice(0, a) + s.slice(b);
  if (/quest_qrid/.test(s.split('\n').filter((l) => !/^\s*--/.test(l)).join('\n'))) throw new Error('Q4-Reste im Q3-Stand');
  return s; };
const BASIS = q3Schema();
const altesSchema = () => {
  const SCHEMA = BASIS;
  const a = SCHEMA.indexOf('------------------------------------------------------------------------------------------------\n-- Quests – Paket 2'), b = SCHEMA.indexOf('------------------------------------------------------------------------------------------------\n-- Rechte: erst alles entziehen');
  const c = SCHEMA.indexOf('-- Quests (Paket 2): Katalog lesbar'), d = SCHEMA.indexOf('grant execute on function public.create_character');
  if ([a, b, c, d].some((x) => x < 0) || !(a < b && b < c && c < d)) throw new Error('Q1-Abschnitte in schema.sql nicht gefunden');
  const OLD = (SCHEMA.slice(0, a) + SCHEMA.slice(b, c) + SCHEMA.slice(d)).split('\n')
    .filter((l) => !Q2ZEILE(l) && !Q3ZEILE(l) && !/^alter table public\.(quest_\w+|npc_\w+|character_confirmed|character_quests) +enable row level security;$/.test(l) && !/^grant execute on function public\.quest_state\(uuid\)/.test(l) && !/^revoke truncate on public\.quest_defs/.test(l) && !/^-- Quests: TRUNCATE umginge/.test(l)).join('\n');
  return OLD; };
// Stand nach Q1 (vor Q2) aus schema.sql: Paket-3a-Teile ausdrücklich entfernt (jede Stelle muss genau einmal vorkommen)
const q1Schema = () => {
  let s = BASIS;
  const weg = (von, bis, mitBis = false) => { const a = s.indexOf(von), b = s.indexOf(bis, a + 1); if (a < 0 || b < 0 || s.indexOf(von, a + 1) >= 0) throw new Error(`Q2-Stelle nicht eindeutig: ${von.slice(0, 50)}`); s = s.slice(0, a) + s.slice(mitBis ? b + bis.length : b); };
  const ers = (x, y) => { if (s.split(x).length !== 2) throw new Error(`Q2-Stelle nicht eindeutig: ${x.slice(0, 50)}`); s = s.replace(x, y); };
  weg('------------------------------------------------------------------------------------------------\n-- Quests – Paket 3a', '------------------------------------------------------------------------------------------------\n-- Rechte: erst alles entziehen');
  weg('-- Paket 3a (E2): Zeitbezug je Schlüssel', '$$;\n', true);
  ers(",\n  zeit            jsonb not null default '{}' check (public.quest_zeit_ok(zeit))\n);", '\n);');
  ers('create index quest_audit_zeit on public.quest_audit (character_id, at);   -- Paket 3a: Drosselung der Rückstandsmeldungen (letzte Stunde je Charakter)\n', '');
  ers("     or exists (select 1 from jsonb_each(old.zeit) o where coalesce((new.zeit ->> o.key)::numeric, -1) < (o.value::text)::numeric)\n", '');
  s = s.split('\n').filter((l) => !Q2ZEILE(l) && !Q3ZEILE(l)).join('\n');
  if (/quest_nach_speichern|quest_raten|quest_zeit_ok|quest_audit_zeit|old\.zeit|quest_aktivieren|quest_complete|quest_belohnung|quest_menge/.test(s.split('\n').filter((l) => !/^\s*--/.test(l)).join('\n'))) throw new Error('Q2-Reste im Q1-Stand');
  return s; };
// Stand nach Q2 (vor Q3) aus schema.sql: Paket-3b-Block und Rechte der beiden RPCs entfernt
const q2Schema = () => {
  let s = BASIS;
  const von = '------------------------------------------------------------------------------------------------\n-- Quests – Paket 3b', bis = '------------------------------------------------------------------------------------------------\n-- Rechte: erst alles entziehen';
  const a = s.indexOf(von), b = s.indexOf(bis, a + 1); if (a < 0 || b < 0 || s.indexOf(von, a + 1) >= 0) throw new Error('Q3-Block in schema.sql nicht eindeutig');
  s = (s.slice(0, a) + s.slice(b)).split('\n').filter((l) => !Q3ZEILE(l)).join('\n');
  if (/quest_aktivieren|quest_complete|quest_belohnung|quest_menge|quest_defs_belohnung/.test(s.split('\n').filter((l) => !/^\s*--/.test(l)).join('\n'))) throw new Error('Q3-Reste im Q2-Stand');
  return s; };
// Katalog-Fingerabdruck des Schemas public (Tabellen, Spalten, Constraints, Indizes, Trigger, Policies, Funktionen, Rechte)
const FP = `select md5(string_agg(x, E'\\n' order by x)) from (
      select 'rel ' || c.relname || ' ' || c.relkind::text || ' rls=' || c.relrowsecurity || ' ' || coalesce((select string_agg(a.attname || ':' || format_type(a.atttypid, a.atttypmod) || ':' || a.attnotnull || ':' || coalesce(pg_get_expr(ad.adbin, ad.adrelid), '') || ':' || a.attgenerated::text, ',' order by a.attnum)
               from pg_attribute a left join pg_attrdef ad on ad.adrelid = a.attrelid and ad.adnum = a.attnum where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped), '')
             || ' acl=' || coalesce((select string_agg(g.grantee::regrole::text || ':' || g.privilege_type, ',' order by 1) from aclexplode(c.relacl) g), '') as x
        from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r','S','i')
      union all select 'con ' || conrelid::regclass || ' ' || conname || ' ' || pg_get_constraintdef(oid) from pg_constraint where connamespace = 'public'::regnamespace
      union all select 'idx ' || indexrelid::regclass || ' ' || pg_get_indexdef(indexrelid) from pg_index where indrelid in (select oid from pg_class where relnamespace = 'public'::regnamespace)
      union all select 'trg ' || pg_get_triggerdef(oid) from pg_trigger where not tgisinternal and tgrelid in (select oid from pg_class where relnamespace = 'public'::regnamespace)
      union all select 'pol ' || tablename || ' ' || policyname || ' ' || cmd || ' ' || array_to_string(roles, ',') || ' ' || coalesce(qual, '') from pg_policies where schemaname = 'public'
      union all select 'fn ' || p.oid::regprocedure || ' ' || md5(concat_ws('|', p.prosecdef, p.provolatile, p.proisstrict, p.prorettype::regtype::text, coalesce(p.proconfig::text, ''), p.prosrc))
             || ' acl=' || coalesce((select string_agg(case when g.grantee = 0 then 'PUBLIC' else g.grantee::regrole::text end || ':' || g.privilege_type, ',' order by 1) from aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) g), '')
        from pg_proc p where p.pronamespace = 'public'::regnamespace) s`;
await scen('QS-10', async () => {
  const OLD = altesSchema(), Q1S = q1Schema(), Q2S = q2Schema(), Q3S = BASIS;
  ok(!/quest_|npc_|character_confirmed/.test(OLD), 'QS-10: altes Schema (ohne Q1/Q2) enthält keine Quest-Objekte mehr', '');
  for (const legacy of [false, true]) {
    // getrennte Cluster: Migrationsweg (altes Schema + Q1 + Q2 + Q3), schema.sql, Q1- und Q2-Stand aus schema.sql (die Attrappe legt globale Rollen an)
    const CA = await startCluster(PORT + (legacy ? 5 : 1)), CN = await startCluster(PORT + (legacy ? 6 : 2)), CQ = await startCluster(PORT + (legacy ? 7 : 3)), CQ2 = await startCluster(PORT + (legacy ? 8 : 4)),
      CQ3 = await startCluster(PORT + (legacy ? 10 : 9)), CQ4 = await startCluster(PORT + (legacy ? 12 : 11));
    const run = async (C, s) => { const x = await C.psql(s); if (x.code) throw new Error(x.err.slice(0, 300)); return x.out; };
    const m = legacy ? 'legacy' : 'neu';
    try {
      for (const C of [CA, CN, CQ, CQ2, CQ3, CQ4]) await run(C, (legacy ? '\\set legacy 1\n' : '') + STUB);
      await run(CN, SCHEMA); await run(CA, OLD); await run(CQ, Q1S); await run(CQ2, Q2S); await run(CQ3, Q3S); await run(CQ4, Q4S);
      const fpOld = await run(CA, FP);
      await run(CA, MIG); const fpQ1 = await run(CA, FP), fpQ1S = await run(CQ, FP);
      ok(fpQ1 === fpQ1S, `QS-10: ${m} – altes Schema + migration_q1 = schema.sql ohne Paket 3a (Tabellen, Spalten, Constraints, Indizes, Trigger, Policies, Funktionen, Rechte)`, `${fpQ1} / ${fpQ1S}`);
      await run(CA, MIGB4);
      ok((await run(CA, FP)) === fpQ1, `QS-14: ${m} – save_character im Q1-Stand ist wörtlich die B4-Fassung (migration_b4 ändert nichts)`, '');
      await run(CA, MIG2); const fpQ2 = await run(CA, FP), fpQ2S = await run(CQ2, FP), fpNew = await run(CN, FP);
      ok(fpQ2 === fpQ2S, `QS-14: ${m} – altes Schema + migration_q1 + migration_q2 = schema.sql ohne Paket 3b`, `${fpQ2} / ${fpQ2S}`);
      await run(CA, MIG3); const fpQ3 = await run(CA, FP), fpQ3S = await run(CQ3, FP);
      ok(fpQ3 === fpQ3S, `QS-20: ${m} – altes Schema + migration_q1 + migration_q2 + migration_q3 = schema.sql ohne Paket 3d`, `${fpQ3} / ${fpQ3S}`);
      ok(fpQ3 !== fpNew, `QS-22: ${m} – der Q3-Stand unterscheidet sich von schema.sql (Paket 3d ändert den Katalog)`, '');
      await run(CA, MIG4); const fpQ4 = await run(CA, FP), fpQ4S = await run(CQ4, FP);
      ok(fpQ4 === fpQ4S, `QS-22: ${m} – altes Schema + migration_q1 + migration_q2 + migration_q3 + migration_q4 = schema.sql ohne Q5`, `${fpQ4} / ${fpQ4S}`);
      ok(fpQ4 !== fpNew, `QS-23: ${m} – der Q4-Stand unterscheidet sich von schema.sql (Q5 ändert den Katalog)`, '');
      await run(CA, MIG5);
      ok((await run(CA, FP)) === fpNew, `QS-23: ${m} – altes Schema + migration_q1 … migration_q4 + migration_q5 = schema.sql`, '');
      await run(CA, RB5);
      ok((await run(CA, FP)) === fpQ4, `QS-23: ${m} – rollback_q5 stellt den Q4-Stand wieder her (quest_level_sekunden wörtlich Q2, Rechte unverändert)`, '');
      await run(CA, MIG5);
      ok((await run(CA, FP)) === fpNew, `QS-23: ${m} – migration_q5 lässt sich nach rollback_q5 erneut einspielen (= schema.sql)`, '');
      await run(CA, RB5); await run(CA, RB4);
      ok((await run(CA, FP)) === fpQ3, `QS-22: ${m} – rollback_q5 + rollback_q4 stellen den Q3-Stand wieder her (quest_state wörtlich Q1, quest_nach_speichern wörtlich Q2, ohne quest_qrid)`, '');
      await run(CA, MIG4);
      ok((await run(CA, FP)) === fpQ4, `QS-22: ${m} – migration_q4 lässt sich nach rollback_q4 erneut einspielen (= Q4-Stand)`, '');
      await run(CA, RB4); await run(CA, RB3);
      ok((await run(CA, FP)) === fpQ2, `QS-20: ${m} – rollback_q4 + rollback_q3 stellen den Q2-Stand wieder her (ohne Tabellenregel und Q3-Funktionen)`, '');
      await run(CA, MIG3);
      ok((await run(CA, FP)) === fpQ3, `QS-20: ${m} – migration_q3 lässt sich nach rollback_q3 erneut einspielen (= Q3-Stand)`, '');
      await run(CA, RB3); await run(CA, RB2);
      ok((await run(CA, FP)) === fpQ1, `QS-14: ${m} – rollback_q2 stellt den Q1-Stand wieder her (save_character in B4-Fassung, ohne zeit/Index/Q2-Funktionen)`, '');
      await run(CA, MIG2);
      ok((await run(CA, FP)) === fpQ2, `QS-14: ${m} – migration_q2 lässt sich nach rollback_q2 erneut einspielen (= Q2-Stand)`, '');
      await run(CA, RB2); await run(CA, RB); const fpBack = await run(CA, FP);
      ok(fpBack === fpOld, `QS-10: ${m} – rollback_q5 + rollback_q4 + rollback_q3 + rollback_q2 + rollback_q1 stellen das alte Schema wieder her`, `${fpBack} / ${fpOld}`);
    } finally { CA.stop(); CN.stop(); CQ.stop(); CQ2.stop(); CQ3.stop(); CQ4.stop(); }
  }
});

// QS-11: lock_timeout der Migration – genau einmal „set local lock_timeout = '5s'“ als erste Anweisung nach begin, bricht hinter einer schreibenden Transaktion
// auf public.characters nach 4,5–6,5 s ab statt zu warten, rollt vollständig zurück und ändert weder Sitzung noch andere Verbindungen.
await scen('QS-11', async () => {
  const kopf = MIG.split('\n').filter((l) => l.trim() && !l.startsWith('--'));
  const m = /^set local lock_timeout = '(\d+)s';$/.exec(kopf[1] || '');
  ok(kopf[0] === 'begin;' && m && +m[1] === 5 && kopf.filter((l) => /lock_timeout/.test(l)).length === 1 && !kopf.some((l) => /^set (session )?lock_timeout/i.test(l)),
     `QS-11: Migration setzt direkt nach begin genau einmal „set local lock_timeout = '5s'“`, kopf.slice(0, 2).join(' | '));
  const C = await startCluster(PORT + 1);
  const run = async (s) => { const x = await C.psql(s); if (x.code) throw new Error(x.err.slice(0, 300)); return x.out; };
  try {
    await run(STUB); await run(altesSchema());
    const block = C.psql(`set application_name = 'QS11_SCHREIBER'; begin; lock table public.characters in row exclusive mode; select pg_sleep(60); commit;`);
    const t0 = Date.now(); while (+(await run(`select count(*) from pg_locks l join pg_stat_activity a using (pid) where a.application_name = 'QS11_SCHREIBER' and l.relation = 'public.characters'::regclass and l.granted`)) === 0) { if (Date.now() - t0 > 10000) throw new Error('Schreibsperre nicht gesetzt'); await sleep(30); }
    const t1 = Date.now(); const r = await C.psql(MIG); const dt = Date.now() - t1;
    const reste = await run(`select count(*) from pg_class where relnamespace = 'public'::regnamespace and relname ~ '^(quest_|npc_|character_confirmed|character_quests)'`)
      + '/' + await run(`select count(*) from pg_proc where pronamespace = 'public'::regnamespace and proname ~ '^(quest_|npc_)'`);
    ok(r.code !== 0 && /lock timeout/.test(r.err) && dt >= 4500 && dt < 6500 && reste === '0/0',
       `QS-11: hinter offener Schreibtransaktion auf characters bricht die Migration nach ${(dt / 1000).toFixed(1)} s ab (lock timeout) und hinterlässt nichts (${reste})`, (r.err || '').slice(0, 160));
    await run(`select pg_terminate_backend(pid) from pg_stat_activity where application_name = 'QS11_SCHREIBER'`); await block;
    const nach = await run(MIG + `\nshow lock_timeout;`);
    const andere = await run(`show lock_timeout`);
    ok(nach.split('\n').pop() === '0' && andere === '0' && (await run(`select count(*) from pg_class where relname = 'quest_rewards'`)) === '1',
       'QS-11: ohne Blocker läuft die Migration durch; danach gilt in derselben Sitzung und in anderen Verbindungen wieder lock_timeout = 0', `${nach.split('\n').pop()} / ${andere}`);
  } finally { C.stop(); }
});

// QS-12: lock_timeout des Rollbacks – wie QS-11: hinter offener Schreibtransaktion auf characters spätestens nach 5 s Abbruch,
// vollständiges Zurückrollen (Katalog und Questdaten unverändert), danach gilt die Einstellung weder in der Sitzung noch anderswo.
await scen('QS-12', async () => {
  const kopf = RB.split('\n').filter((l) => l.trim() && !l.startsWith('--'));
  const m = /^set local lock_timeout = '(\d+)s';$/.exec(kopf[1] || '');
  ok(kopf[0] === 'begin;' && m && +m[1] === 5 && kopf.filter((l) => /lock_timeout/.test(l)).length === 1,
     `QS-12: Rollback setzt direkt nach begin genau einmal „set local lock_timeout = '5s'“`, kopf.slice(0, 2).join(' | '));
  const C = await startCluster(PORT + 1);
  const run = async (s) => { const x = await C.psql(s); if (x.code) throw new Error(x.err.slice(0, 300)); return x.out; };
  try {
    await run(STUB); await run(altesSchema()); await run(MIG);
    await run(`insert into public.quest_defs(quest_key,version,bereich,ziele) values ('st:qs12.1',1,'story','[{"typ":"kills","basis":1}]')`);
    const fpVor = await run(FP);
    const block = C.psql(`set application_name = 'QS12_SCHREIBER'; begin; lock table public.characters in row exclusive mode; select pg_sleep(60); commit;`);
    const t0 = Date.now(); while (+(await run(`select count(*) from pg_locks l join pg_stat_activity a using (pid) where a.application_name = 'QS12_SCHREIBER' and l.relation = 'public.characters'::regclass and l.granted`)) === 0) { if (Date.now() - t0 > 10000) throw new Error('Schreibsperre nicht gesetzt'); await sleep(30); }
    const t1 = Date.now(); const r = await C.psql(RB); const dt = Date.now() - t1;
    const fpNach = await run(FP), daten = await run(`select count(*) from public.quest_defs where quest_key = 'st:qs12.1'`);
    ok(r.code !== 0 && /lock timeout/.test(r.err) && dt >= 4500 && dt < 6500 && fpNach === fpVor && daten === '1',
       `QS-12: hinter offener Schreibtransaktion auf characters bricht das Rollback nach ${(dt / 1000).toFixed(1)} s ab (lock timeout); Katalog unverändert, Questdaten erhalten`, `${(r.err || '').slice(0, 120)} | ${fpNach === fpVor} | ${daten}`);
    await run(`select pg_terminate_backend(pid) from pg_stat_activity where application_name = 'QS12_SCHREIBER'`); await block;
    const nach = await run(RB + `\nshow lock_timeout;`);
    const andere = await run(`show lock_timeout`);
    ok(nach.split('\n').pop() === '0' && andere === '0' && (await run(`select count(*) from pg_class where relnamespace = 'public'::regnamespace and relname ~ '^(quest_|npc_|character_confirmed|character_quests)'`)) === '0',
       'QS-12: ohne Blocker läuft das Rollback durch; danach gilt in derselben Sitzung und in anderen Verbindungen wieder lock_timeout = 0', `${nach.split('\n').pop()} / ${andere}`);
  } finally { C.stop(); }
});

// QS-15 (Paket 3a): Migration und Rollback Q2 – lock_timeout direkt nach begin, Abbruch hinter einem LESER von character_confirmed (ACCESS EXCLUSIVE für
// ALTER/DROP COLUMN) nach 4,5–6,5 s ohne Rückstände; Vorprüfungen vor jeder Änderung: B4-Fassung von save_character, Q1 vorhanden, Q2 nicht doppelt;
// rollback_q1 verweigert, solange Q2 eingespielt ist.
await scen('QS-15', async () => {
  for (const [n, txt] of [['Migration Q2', MIG2], ['Rollback Q2', RB2]]) {
    const kopf = txt.split('\n').filter((l) => l.trim() && !l.startsWith('--'));
    const m = /^set local lock_timeout = '(\d+)s';$/.exec(kopf[1] || '');
    ok(kopf[0] === 'begin;' && m && +m[1] === 5 && kopf.filter((l) => /lock_timeout/.test(l)).length === 1 && !kopf.some((l) => /^set (session )?lock_timeout/i.test(l)),
       `QS-15: ${n} setzt direkt nach begin genau einmal „set local lock_timeout = '5s'“`, kopf.slice(0, 2).join(' | '));
  }
  const iVor = MIG2.indexOf('do $pruef$'), iErst = Math.min(...['create or replace', 'alter table', 'create index', 'revoke', 'grant', 'drop '].map((w) => MIG2.indexOf(w)).filter((x) => x >= 0));
  ok(iVor > 0 && iVor < iErst, 'QS-15: Vorprüfung steht in der Migration vor der ersten Änderung', `${iVor} < ${iErst}`);
  const C = await startCluster(PORT + 1);
  const run = async (sql) => { const x = await C.psql(sql); if (x.code) throw new Error(x.err.slice(0, 300)); return x.out; };
  const blocker = async (name) => { const p = C.psql(`set application_name = '${name}'; begin; lock table public.character_confirmed in access share mode; select pg_sleep(60); commit;`);
    const t0 = Date.now(); while (+(await run(`select count(*) from pg_locks l join pg_stat_activity a using (pid) where a.application_name = '${name}' and l.relation = 'public.character_confirmed'::regclass and l.granted`)) === 0) { if (Date.now() - t0 > 10000) throw new Error('Lesesperre nicht gesetzt'); await sleep(30); }
    return async () => { await run(`select pg_terminate_backend(pid) from pg_stat_activity where application_name = '${name}'`); await p; }; };
  const timed = async (sql) => { const t1 = Date.now(); const r = await C.psql(sql); return { r, dt: Date.now() - t1 }; };
  try {
    await run(STUB); await run(altesSchema()); await run(MIG); const fpQ1 = await run(FP);
    let frei = await blocker('QS15_LESER'); let { r, dt } = await timed(MIG2);
    ok(r.code !== 0 && /lock timeout/.test(r.err) && dt >= 4500 && dt < 6500 && (await run(FP)) === fpQ1,
       `QS-15: hinter einer offenen Lesetransaktion auf character_confirmed bricht migration_q2 nach ${(dt / 1000).toFixed(1)} s ab (lock timeout), Katalog unverändert`, (r.err || '').slice(0, 120));
    await frei();
    const nach = await run(MIG2 + `\nshow lock_timeout;`), fpQ2 = await run(FP);
    ok(nach.split('\n').pop() === '0' && (await run(`show lock_timeout`)) === '0' && (await run(`select count(*) from pg_attribute where attrelid = 'public.character_confirmed'::regclass and attname = 'zeit'`)) === '1',
       'QS-15: ohne Blocker läuft migration_q2 durch; danach gilt in derselben Sitzung und in anderen Verbindungen wieder lock_timeout = 0', nach.split('\n').pop());
    r = await C.psql(MIG2);
    ok(r.code !== 0 && /Q2 ist bereits eingespielt/.test(r.err) && (await run(FP)) === fpQ2, 'QS-15: migration_q2 ein zweites Mal – Vorprüfung bricht ab („bereits eingespielt“), nichts geändert', (r.err || '').slice(0, 120));
    r = await C.psql(RB);
    ok(r.code !== 0 && /zuerst supabase\/rollback_q2/.test(r.err) && (await run(FP)) === fpQ2, 'QS-15: rollback_q1 verweigert, solange Q2 eingespielt ist (sonst riefe save_character eine verwaiste Funktion), nichts geändert', (r.err || '').slice(0, 120));
    await run(`insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values ('a1500000-0000-0000-0000-000000000001','qs15@test.de','{"username":"QS15"}',now());
      insert into public.characters(character_id,account_id,slot_number,character_name,character_data) values ('c1500000-0000-0000-0000-000000000001','a1500000-0000-0000-0000-000000000001',1,'QS15','{}');
      set role authenticated; set request.jwt.claims = '{"sub":"a1500000-0000-0000-0000-000000000001","role":"authenticated"}';
      select public.save_character('c1500000-0000-0000-0000-000000000001', 1, '{"lv":5,"stats":{"kills":7}}');`);
    frei = await blocker('QS15_LESER2'); ({ r, dt } = await timed(RB2));
    ok(r.code !== 0 && /lock timeout/.test(r.err) && dt >= 4500 && dt < 6500 && (await run(FP)) === fpQ2,
       `QS-15: hinter einer offenen Lesetransaktion auf character_confirmed bricht rollback_q2 nach ${(dt / 1000).toFixed(1)} s ab (lock timeout), Katalog unverändert`, (r.err || '').slice(0, 120));
    await frei();
    const nachRb = await run(RB2 + `\nshow lock_timeout;`);
    const daten = await run(`select (zaehler->>'kills') || '/' || level from public.character_confirmed where character_id = 'c1500000-0000-0000-0000-000000000001'`);
    ok(nachRb.split('\n').pop() === '0' && (await run(FP)) === fpQ1 && daten === '7/1', `QS-15: rollback_q2 ohne Blocker = Q1-Stand; bestätigte Werte bleiben erhalten (${daten}), lock_timeout danach 0`, nachRb.split('\n').pop());
    const sp = await C.psql(`set role authenticated; set request.jwt.claims = '{"sub":"a1500000-0000-0000-0000-000000000001","role":"authenticated"}'; select public.save_character('c1500000-0000-0000-0000-000000000001', 2, '{"lv":6}');`);
    ok(sp.code === 0 && sp.out === '3', 'QS-15: nach rollback_q2 speichert save_character (B4-Fassung) wieder ohne Bestätigung', (sp.err || '').slice(0, 120));
    r = await C.psql(RB2);
    ok(r.code !== 0 && /Q2 ist nicht eingespielt/.test(r.err) && (await run(FP)) === fpQ1, 'QS-15: rollback_q2 ohne eingespieltes Q2 bricht ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(RBB4); const fpVorB4 = await run(FP);
    r = await C.psql(MIG2);
    ok(r.code !== 0 && /B4 zuerst einspielen/.test(r.err) && (await run(FP)) === fpVorB4 && (await run(`select count(*) from pg_proc where proname = 'quest_nach_speichern'`)) === '0',
       'QS-15: save_character in der Fassung vor B4 – migration_q2 bricht mit „B4 zuerst einspielen“ ab, nichts geändert', (r.err || '').slice(0, 140));
    await run(MIGB4); await run(RB);
    r = await C.psql(MIG2);
    ok(r.code !== 0 && /Q1 ist nicht eingespielt/.test(r.err) && (await run(`select count(*) from pg_proc where pronamespace = 'public'::regnamespace and proname ~ '^quest_'`)) === '0',
       'QS-15: ohne Q1 bricht migration_q2 mit „Q1 ist nicht eingespielt“ ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(MIG); await run(MIG2);
    ok((await run(FP)) === fpQ2, 'QS-15: B4 -> Q1 -> Q2 in der vorgesehenen Reihenfolge ergibt wieder den Q2-Stand', '');
  } finally { C.stop(); }
});

// QS-20 (Paket 3b): Migration und Rollback Q3 – lock_timeout direkt nach begin, Abbruch hinter einem LESER von quest_defs (ACCESS EXCLUSIVE für die
// Tabellenregel) nach 4,5–6,5 s ohne Rückstände; Vorprüfungen vor jeder Änderung (Q2 vorhanden, Q3 nicht doppelt, Katalog erfüllt die Belohnungsregel);
// rollback_q2 verweigert, solange Q3 eingespielt ist; Rollback Q3 behält Questzeilen und Gutschriften.
await scen('QS-20', async () => {
  for (const [n, txt] of [['Migration Q3', MIG3], ['Rollback Q3', RB3]]) {
    const kopf = txt.split('\n').filter((l) => l.trim() && !l.startsWith('--'));
    const m = /^set local lock_timeout = '(\d+)s';$/.exec(kopf[1] || '');
    ok(kopf[0] === 'begin;' && m && +m[1] === 5 && kopf.filter((l) => /lock_timeout/.test(l)).length === 1 && !kopf.some((l) => /^set (session )?lock_timeout/i.test(l)),
       `QS-20: ${n} setzt direkt nach begin genau einmal „set local lock_timeout = '5s'“`, kopf.slice(0, 2).join(' | '));
  }
  const iVor = MIG3.indexOf('do $pruef$'), iErst = Math.min(...['create or replace', 'alter table', 'lock table', 'create index', 'revoke', 'grant', 'drop '].map((w) => MIG3.indexOf(w)).filter((x) => x >= 0));
  ok(iVor > 0 && iVor < iErst, 'QS-20: Vorprüfung steht in der Migration vor der ersten Änderung', `${iVor} < ${iErst}`);
  const C = await startCluster(PORT + 1);
  const run = async (sql) => { const x = await C.psql(sql); if (x.code) throw new Error(x.err.slice(0, 300)); return x.out; };
  const blocker = async (name) => { const p = C.psql(`set application_name = '${name}'; begin; lock table public.quest_defs in access share mode; select pg_sleep(60); commit;`);
    const t0 = Date.now(); while (+(await run(`select count(*) from pg_locks l join pg_stat_activity a using (pid) where a.application_name = '${name}' and l.relation = 'public.quest_defs'::regclass and l.granted`)) === 0) { if (Date.now() - t0 > 10000) throw new Error('Lesesperre nicht gesetzt'); await sleep(30); }
    return async () => { await run(`select pg_terminate_backend(pid) from pg_stat_activity where application_name = '${name}'`); await p; }; };
  const timed = async (sql) => { const t1 = Date.now(); const r = await C.psql(sql); return { r, dt: Date.now() - t1 }; };
  const U = `set role authenticated; set request.jwt.claims = '{"sub":"a2000000-0000-0000-0000-000000000001","role":"authenticated"}';`;
  try {
    await run(STUB); await run(altesSchema()); await run(MIG); const fpQ1 = await run(FP);
    let r = await C.psql(MIG3);
    ok(r.code !== 0 && /Q2 ist nicht eingespielt/.test(r.err) && (await run(FP)) === fpQ1, 'QS-20: ohne Q2 bricht migration_q3 mit „Q2 ist nicht eingespielt“ ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(MIG2); const fpQ2 = await run(FP);
    await run(`insert into public.quest_defs(quest_key,version,bereich,ziele,belohnung) values ('tg:qs20_teuer',1,'tag','[{"typ":"kills","basis":1}]','{"xp":5000}'),
      ('nb:qs20_item',1,'neben','[{"typ":"kills","basis":1}]','{"items":{"rune1":1}}'), ('tg:qs20_a',1,'tag','[{"typ":"kills","basis":1}]','{"xp":[10,20,30,40,50]}')`);
    r = await C.psql(MIG3);
    ok(r.code !== 0 && /2 Katalogzeile\(n\) verletzen die Belohnungsregel/.test(r.err) && /nb:qs20_item v1, tg:qs20_teuer v1/.test(r.err) && (await run(`select count(*) from pg_proc where proname = 'quest_belohnung_ok'`)) === '0',
       'QS-20: Katalogzeilen mit ungültiger Belohnung – migration_q3 bricht verständlich ab (Anzahl und Zeilen genannt), nichts geändert', (r.err || '').slice(0, 160));
    await run(`delete from public.quest_defs where quest_key in ('tg:qs20_teuer','nb:qs20_item')`);
    const fpQ2d = await run(FP);
    let frei = await blocker('QS20_LESER'); let { r: rr, dt } = await timed(MIG3);
    ok(rr.code !== 0 && /lock timeout/.test(rr.err) && dt >= 4500 && dt < 6500 && (await run(FP)) === fpQ2d,
       `QS-20: hinter einer offenen Lesetransaktion auf quest_defs bricht migration_q3 nach ${(dt / 1000).toFixed(1)} s ab (lock timeout), Katalog unverändert`, (rr.err || '').slice(0, 120));
    await frei();
    const nach = await run(MIG3 + `\nshow lock_timeout;`), fpQ3 = await run(FP);
    ok(nach.split('\n').pop() === '0' && (await run(`show lock_timeout`)) === '0' && (await run(`select count(*) from pg_constraint where conname = 'quest_defs_belohnung'`)) === '1',
       'QS-20: ohne Blocker läuft migration_q3 durch; danach gilt in derselben Sitzung und in anderen Verbindungen wieder lock_timeout = 0', nach.split('\n').pop());
    r = await C.psql(MIG3);
    ok(r.code !== 0 && /Q3 ist bereits eingespielt/.test(r.err) && (await run(FP)) === fpQ3, 'QS-20: migration_q3 ein zweites Mal – Vorprüfung bricht ab („bereits eingespielt“), nichts geändert', (r.err || '').slice(0, 120));
    r = await C.psql(RB2);
    ok(r.code !== 0 && /zuerst supabase\/rollback_q3/.test(r.err) && (await run(FP)) === fpQ3, 'QS-20: rollback_q2 verweigert, solange Q3 eingespielt ist, nichts geändert', (r.err || '').slice(0, 120));
    // Daten: aktivieren und abschließen, dann Rollback Q3 (mit und ohne Blocker); Questzeilen und Gutschriften bleiben erhalten
    await run(`insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values ('a2000000-0000-0000-0000-000000000001','qs20@test.de','{"username":"QS20"}',now());
      insert into public.characters(character_id,account_id,slot_number,character_name,character_data) values ('c2000000-0000-0000-0000-000000000001','a2000000-0000-0000-0000-000000000001',1,'QS20','{}');
      insert into public.character_confirmed(character_id,level,zaehler) values ('c2000000-0000-0000-0000-000000000001',8,'{"kills":3}');
      insert into public.quest_pools(periode_typ,quest_key,version,gewicht) values ('tag','tg:qs20_a',1,1);`);
    const akt = await run(`${U} select public.quest_aktivieren('c2000000-0000-0000-0000-000000000001');`);
    await run(`update public.character_confirmed set zaehler = '{"kills":4}' where character_id = 'c2000000-0000-0000-0000-000000000001'`);
    const inst = await run(`select inst_key from public.character_quests where character_id = 'c2000000-0000-0000-0000-000000000001'`);
    const fertig = await run(`${U} select public.quest_complete('c2000000-0000-0000-0000-000000000001','tg:qs20_a','${inst}');`);
    const DATEN = `select (select string_agg(quest_key || ':' || status || ':' || stufe, ',') from public.character_quests) || '/' || (select string_agg(rid || ':' || belohnung::text, ',') from public.quest_rewards)`;
    const vorher = await run(DATEN);
    ok(/"neu": ?1/.test(akt) && /"belohnung": ?\{"xp": ?20\}/.test(fertig) && /^tg:qs20_a:abgeschlossen:2\//.test(vorher), 'QS-20: nach migration_q3 aktivieren und abschließen (Stufe 2, xp 20)', `${akt} | ${fertig} | ${vorher}`);
    frei = await blocker('QS20_LESER2'); ({ r: rr, dt } = await timed(RB3));
    ok(rr.code !== 0 && /lock timeout/.test(rr.err) && dt >= 4500 && dt < 6500 && (await run(FP)) === fpQ3,
       `QS-20: hinter einer offenen Lesetransaktion auf quest_defs bricht rollback_q3 nach ${(dt / 1000).toFixed(1)} s ab (lock timeout), Katalog unverändert`, (rr.err || '').slice(0, 120));
    await frei();
    const nachRb = await run(RB3 + `\nshow lock_timeout;`);
    ok(nachRb.split('\n').pop() === '0' && (await run(FP)) === fpQ2d && (await run(DATEN)) === vorher,
       `QS-20: rollback_q3 ohne Blocker = Q2-Stand; Questzeilen und Gutschriften bleiben erhalten (${vorher}), lock_timeout danach 0`, nachRb.split('\n').pop());
    r = await C.psql(RB3);
    ok(r.code !== 0 && /Q3 ist nicht eingespielt/.test(r.err) && (await run(FP)) === fpQ2d, 'QS-20: rollback_q3 ohne eingespieltes Q3 bricht ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(RB2);
    ok((await run(FP)) === fpQ1, 'QS-20: nach rollback_q3 ist rollback_q2 wieder möglich (= Q1-Stand)', '');
  } finally { C.stop(); }
});

// QS-22 (Paket 3d): Migration und Rollback Q4 – lock_timeout direkt nach begin; Q4 ändert nur Funktionen und läuft deshalb auch neben offenen Lese- und
// Schreibtransaktionen auf quest_rewards/characters durch; Vorprüfungen vor jeder Änderung (Q3 vorhanden, Q4 nicht doppelt, Ausgangsfassungen);
// rollback_q3 verweigert, solange Q4 eingespielt ist; Rollback Q4 lässt Gutschriften unverändert und hinterlässt nichts von Q4.
await scen('QS-22', async () => {
  for (const [n, txt] of [['Migration Q4', MIG4], ['Rollback Q4', RB4]]) {
    const kopf = txt.split('\n').filter((l) => l.trim() && !l.startsWith('--'));
    const m = /^set local lock_timeout = '(\d+)s';$/.exec(kopf[1] || '');
    ok(kopf[0] === 'begin;' && m && +m[1] === 5 && kopf.filter((l) => /lock_timeout/.test(l)).length === 1 && !kopf.some((l) => /^set (session )?lock_timeout/i.test(l)) && kopf[kopf.length - 1] === 'commit;',
       `QS-22: ${n} setzt direkt nach begin genau einmal „set local lock_timeout = '5s'“ und endet mit commit`, kopf.slice(0, 2).join(' | '));
  }
  const iVor = MIG4.indexOf('do $pruef$'), iErst = Math.min(...['create or replace', 'alter table', 'lock table', 'create index', 'revoke', 'grant', 'drop '].map((w) => MIG4.indexOf(w)).filter((x) => x >= 0));
  ok(iVor > 0 && iVor < iErst, 'QS-22: Vorprüfung steht in der Migration vor der ersten Änderung', `${iVor} < ${iErst}`);
  const C = await startCluster(PORT + 1);
  const run = async (sql) => { const x = await C.psql(sql); if (x.code) throw new Error(x.err.slice(0, 300)); return x.out; };
  const U = `set role authenticated; set request.jwt.claims = '{"sub":"a2200000-0000-0000-0000-000000000001","role":"authenticated"}';`, CH = 'c2200000-0000-0000-0000-000000000001';
  const REST = `select string_agg(rid || '=' || status, ',' order by rid) from public.quest_rewards`;
  try {
    await run(STUB); await run(altesSchema()); await run(MIG); await run(MIG2);
    const fpQ2 = await run(FP);
    let r = await C.psql(MIG4);
    ok(r.code !== 0 && /Q3 ist nicht eingespielt/.test(r.err) && (await run(FP)) === fpQ2, 'QS-22: ohne Q3 bricht migration_q4 mit „Q3 ist nicht eingespielt“ ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(MIG3); const fpQ3 = await run(FP);
    // Ausgangsfassung weicht ab (z. B. von Hand geänderte quest_state): Abbruch, nichts geändert
    await run(`create or replace function public.quest_state(p_character uuid) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$ begin return '{}'; end $$;`);
    const fpAnders = await run(FP); r = await C.psql(MIG4);
    ok(r.code !== 0 && /weicht von der Q1- bzw. Q2-Fassung ab/.test(r.err) && (await run(FP)) === fpAnders && (await run(`select count(*) from pg_proc where proname = 'quest_qrid'`)) === '0',
       'QS-22: quest_state nicht in der Q1-Fassung – migration_q4 bricht ab (Rollback Q4 stellte sonst den falschen Stand her), nichts geändert', (r.err || '').slice(0, 140));
    await run(`create or replace function public.quest_state(p_character uuid) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$${(/as \$\$([\s\S]*?)\$\$;/.exec(fnText(MIG, 'quest_state')) || [])[1]}$$;`);
    ok((await run(FP)) === fpQ3, 'QS-22: (Testaufbau) quest_state wieder in der Q1-Fassung = Q3-Stand', '');
    // (rw-qa) dasselbe für quest_nach_speichern: weicht die Q2-Fassung ab, bricht migration_q4 ab (die md5-Vorprüfung deckt beide Funktionen)
    await run(`create or replace function public.quest_nach_speichern(p_id uuid, p_data jsonb) returns void language plpgsql security definer set search_path = public, pg_temp as $$ begin null; end $$;`);
    const fpAnders2 = await run(FP); r = await C.psql(MIG4);
    ok(r.code !== 0 && /weicht von der Q1- bzw. Q2-Fassung ab/.test(r.err) && (await run(FP)) === fpAnders2 && (await run(`select count(*) from pg_proc where proname = 'quest_qrid'`)) === '0',
       'QS-22: quest_nach_speichern nicht in der Q2-Fassung – migration_q4 bricht ab, nichts geändert', (r.err || '').slice(0, 140));
    await run(fnText(MIG2, 'quest_nach_speichern'));
    ok((await run(FP)) === fpQ3, 'QS-22: (Testaufbau) quest_nach_speichern wieder in der Q2-Fassung = Q3-Stand', '');
    // Testdaten: aktivierte, abgeschlossene Tagesquest mit offener Gutschrift
    await run(`insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values ('a2200000-0000-0000-0000-000000000001','qs22@test.de','{"username":"QS22"}',now());
      insert into public.characters(character_id,account_id,slot_number,character_name,character_data) values ('${CH}','a2200000-0000-0000-0000-000000000001',1,'QS22','{}');
      insert into public.character_confirmed(character_id,level,zaehler) values ('${CH}',8,'{"kills":3}');
      insert into public.quest_defs(quest_key,version,bereich,ziele,belohnung) values ('tg:qs22_a',1,'tag','[{"typ":"kills","basis":1}]','{"xp":[10,20,30,40,50]}');
      insert into public.quest_pools(periode_typ,quest_key,version,gewicht) values ('tag','tg:qs22_a',1,1);`);
    await run(`${U} select public.quest_aktivieren('${CH}');`);
    await run(`update public.character_confirmed set zaehler = '{"kills":4}' where character_id = '${CH}'`);
    const inst = await run(`select inst_key from public.character_quests where character_id = '${CH}'`), rid = `tg:qs22_a|${inst}`;
    await run(`${U} select public.quest_complete('${CH}','tg:qs22_a','${inst}');`);
    const save = (rids) => `${U} select public.save_character('${CH}', (select version from public.characters where character_id = '${CH}'), '${JSON.stringify({ lv: 8, ...(rids ? { qrid: rids } : {}) })}');`;
    await run(save([rid]));
    ok((await run(REST)) === `${rid}=offen`, 'QS-22: vor migration_q4 gleicht Speichern nicht ab (Q3-Stand: Gutschrift bleibt offen trotz rid)', await run(REST));
    // Q4 läuft neben einer offenen Lesetransaktion auf quest_rewards und einer offenen Schreibtransaktion auf der Charakterzeile durch (nur Funktionen)
    const L = C.psql(`set application_name = 'QS22_LESER'; begin; lock table public.quest_rewards in access share mode; select pg_sleep(60); commit;`);
    const Wr = C.psql(`set application_name = 'QS22_SCHREIBER'; begin; select 1 from public.characters where character_id = '${CH}' for update; select pg_sleep(60); commit;`);
    const t0 = Date.now(); while (+(await run(`select count(*) from pg_stat_activity where application_name in ('QS22_LESER','QS22_SCHREIBER') and state = 'active' and wait_event = 'PgSleep'`)) < 2) { if (Date.now() - t0 > 10000) throw new Error('Blocker nicht gesetzt'); await sleep(30); }
    const t1 = Date.now(); const nach = await run(MIG4 + `\nshow lock_timeout;`); const dt = Date.now() - t1;
    await run(`select pg_terminate_backend(pid) from pg_stat_activity where application_name in ('QS22_LESER','QS22_SCHREIBER')`); await Promise.all([L, Wr]);
    const fpQ4 = await run(FP);
    ok(dt < 3000 && nach.split('\n').pop() === '0' && (await run(`show lock_timeout`)) === '0' && (await run(`select count(*) from pg_proc where proname = 'quest_qrid'`)) === '1',
       `QS-22: migration_q4 läuft neben offener Lese- (quest_rewards) und Schreibtransaktion (characters) in ${(dt / 1000).toFixed(1)} s durch; lock_timeout danach 0`, nach.split('\n').pop());
    await run(save([rid]));
    ok((await run(REST)) === `${rid}=im_spielstand`, 'QS-22: nach migration_q4 gleicht Speichern ab (rid im Spielstand -> im_spielstand)', await run(REST));
    r = await C.psql(MIG4);
    ok(r.code !== 0 && /Q4 ist bereits eingespielt/.test(r.err) && (await run(FP)) === fpQ4, 'QS-22: migration_q4 ein zweites Mal – Vorprüfung bricht ab („bereits eingespielt“), nichts geändert', (r.err || '').slice(0, 120));
    r = await C.psql(RB3);
    ok(r.code !== 0 && /zuerst supabase\/rollback_q4/.test(r.err) && (await run(FP)) === fpQ4 && (await run(REST)) === `${rid}=im_spielstand`,
       'QS-22: rollback_q3 verweigert, solange Q4 eingespielt ist, nichts geändert', (r.err || '').slice(0, 120));
    const nachRb = await run(RB4 + `\nshow lock_timeout;`);
    ok(nachRb.split('\n').pop() === '0' && (await run(FP)) === fpQ3 && (await run(REST)) === `${rid}=im_spielstand` && (await run(`select count(*) from pg_proc where proname = 'quest_qrid' or prosrc like '%quest_qrid%'`)) === '0',
       'QS-22: rollback_q4 = Q3-Stand, keine Q4-Reste (Funktion, Aufrufe), Gutschrift behält ihren Status; lock_timeout danach 0', nachRb.split('\n').pop());
    await run(save(null));
    ok((await run(REST)) === `${rid}=im_spielstand`, 'QS-22: nach rollback_q4 gleicht Speichern nicht mehr ab (Status bleibt, Q2-Verhalten)', await run(REST));
    r = await C.psql(RB4);
    ok(r.code !== 0 && /Q4 ist nicht eingespielt/.test(r.err) && (await run(FP)) === fpQ3, 'QS-22: rollback_q4 ohne eingespieltes Q4 bricht ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(RB3);
    ok((await run(FP)) === fpQ2, 'QS-22: nach rollback_q4 ist rollback_q3 wieder möglich (= Q2-Stand)', '');
  } finally { C.stop(); }
});

// QS-23 (Q5, Levelkurve v2): Migration und Rollback Q5 – lock_timeout direkt nach begin, endet mit commit; Q5 ändert nur eine Funktion und läuft neben
// offenen Lese-/Schreibtransaktionen durch; Vorprüfungen vor jeder Änderung (Q4 vorhanden, Q5 nicht doppelt, Ausgangsfassung per md5); Rollback Q5
// prüft die Q5-Fassung per md5; rollback_q4 verweigert, solange Q5 eingespielt ist; bestätigte Level bleiben bei Migration und Rollback erhalten;
// das neue Level-Budget wirkt beim nächsten Speichern (100 s Budget: Q2-Fassung -> Level 4, Q5-Fassung -> Level 5).
await scen('QS-23', async () => {
  for (const [n, txt] of [['Migration Q5', MIG5], ['Rollback Q5', RB5]]) {
    const kopf = txt.split('\n').filter((l) => l.trim() && !l.startsWith('--'));
    const m = /^set local lock_timeout = '(\d+)s';$/.exec(kopf[1] || '');
    ok(kopf[0] === 'begin;' && m && +m[1] === 5 && kopf.filter((l) => /lock_timeout/.test(l)).length === 1 && !kopf.some((l) => /^set (session )?lock_timeout/i.test(l)) && kopf[kopf.length - 1] === 'commit;',
       `QS-23: ${n} setzt direkt nach begin genau einmal „set local lock_timeout = '5s'“ und endet mit commit`, kopf.slice(0, 2).join(' | '));
    const code = txt.split('\n').filter((l) => !/^\s*--/.test(l)).join('\n');   // nur Anweisungen (Kopfkommentar nennt „create or replace“)
    const iVor = code.indexOf('do $pruef$'), iErst = Math.min(...['create or replace', 'alter table', 'lock table', 'create index', 'revoke', 'grant', 'drop '].map((w) => code.indexOf(w)).filter((x) => x >= 0));
    ok(iVor > 0 && iVor < iErst, `QS-23: Vorprüfung steht in ${n} vor der ersten Änderung`, `${iVor} < ${iErst}`);
  }
  ok(fnSqlText(MIG5, 'quest_level_sekunden') === fnSqlText(SCHEMA, 'quest_level_sekunden') && fnSqlText(RB5, 'quest_level_sekunden') === fnSqlText(MIG2, 'quest_level_sekunden'),
     'QS-23: migration_q5 enthält wörtlich die Fassung aus schema.sql, rollback_q5 wörtlich die Q2-Fassung aus migration_q2', '');
  const C = await startCluster(PORT + 1);
  const run = async (sql) => { const x = await C.psql(sql); if (x.code) throw new Error(x.err.slice(0, 300)); return x.out; };
  const A = 'a2300000-0000-0000-0000-00000000005a', U = `set role authenticated; set request.jwt.claims = '{"sub":"${A}","role":"authenticated"}';`;
  const MD5 = `select md5(prosrc) from pg_proc where oid = 'public.quest_level_sekunden(int)'::regprocedure`;
  let nCh = 0;
  // frischer Charakter mit bestätigtem Level 1 und 100 s Level-Budget; Speichern mit lv 50 -> bestätigtes Level nach der aktuellen Fassung
  const probe = async () => { const ch = `c2300000-0000-0000-0000-0000000005${String(++nCh).padStart(2, '0')}`;
    await run(`insert into public.characters(character_id,account_id,slot_number,character_name,character_data) values ('${ch}','${A}',1,'QS23_${nCh}','{}');
      insert into public.character_confirmed(character_id,level,zaehler,zeit) values ('${ch}',1,'{}',jsonb_build_object('level', round(extract(epoch from clock_timestamp())::numeric - 100, 6)));`);
    await run(`${U} select public.save_character('${ch}', (select version from public.characters where character_id = '${ch}'), '{"lv":50}');`);
    const lv = await run(`select level from public.character_confirmed where character_id = '${ch}'`);
    await run(`delete from public.characters where character_id = '${ch}'`); return lv; };
  try {
    await run(STUB); await run(altesSchema()); await run(MIG); await run(MIG2); await run(MIG3);
    await run(`insert into auth.users(id,email,raw_user_meta_data,email_confirmed_at) values ('${A}','qs23@test.de','{"username":"QS23"}',now());`);
    const fpQ3 = await run(FP);
    let r = await C.psql(MIG5);
    ok(r.code !== 0 && /Q4 ist nicht eingespielt/.test(r.err) && (await run(FP)) === fpQ3, 'QS-23: ohne Q4 bricht migration_q5 mit „Q4 ist nicht eingespielt“ ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(MIG4); const fpQ4 = await run(FP);
    ok((await run(MD5)) === 'a55bdf010751c7d5b46cebf9dad34bef', 'QS-23: Q4-Stand – quest_level_sekunden hat die in den Vorprüfungen erwartete Q2-md5', await run(MD5));
    // Ausgangsfassung weicht ab (von Hand geändert): Abbruch, nichts geändert
    await run(`create or replace function public.quest_level_sekunden(p_level int) returns numeric language sql immutable set search_path = public, pg_temp as $$ select 1::numeric $$;`);
    const fpAnders = await run(FP); r = await C.psql(MIG5);
    ok(r.code !== 0 && /weicht von der Q2-Fassung ab/.test(r.err) && (await run(FP)) === fpAnders, 'QS-23: quest_level_sekunden nicht in der Q2-Fassung – migration_q5 bricht ab (Rollback Q5 stellte sonst den falschen Stand her), nichts geändert', (r.err || '').slice(0, 140));
    await run(fnSqlText(MIG2, 'quest_level_sekunden'));
    ok((await run(FP)) === fpQ4, 'QS-23: (Testaufbau) quest_level_sekunden wieder in der Q2-Fassung = Q4-Stand', '');
    ok((await probe()) === '4', 'QS-23: vor migration_q5 bestätigt Speichern nach 100 s Budget Level 4 (alte Kurve 16+32+48 s)', '');
    // bestehendes bestätigtes Level bleibt beim Einspielen unverändert
    await run(`insert into public.characters(character_id,account_id,slot_number,character_name,character_data) values ('c2300000-0000-0000-0000-000000000599','${A}',2,'QS23_alt','{}');
      insert into public.character_confirmed(character_id,level,zaehler,zeit) values ('c2300000-0000-0000-0000-000000000599',30,'{"kills":5}','{"level":1000}');`);
    const DATEN = `select level || '/' || zeit::text || '/' || zaehler::text from public.character_confirmed where character_id = 'c2300000-0000-0000-0000-000000000599'`;
    const datenVor = await run(DATEN);
    // Q5 läuft neben einer offenen Lesetransaktion auf character_confirmed und einer offenen Schreibtransaktion auf characters durch (nur eine Funktion)
    const L = C.psql(`set application_name = 'QS23_LESER'; begin; lock table public.character_confirmed in access share mode; select pg_sleep(60); commit;`);
    const Wr = C.psql(`set application_name = 'QS23_SCHREIBER'; begin; select 1 from public.characters where character_id = 'c2300000-0000-0000-0000-000000000599' for update; select pg_sleep(60); commit;`);
    const t0 = Date.now(); while (+(await run(`select count(*) from pg_stat_activity where application_name in ('QS23_LESER','QS23_SCHREIBER') and state = 'active' and wait_event = 'PgSleep'`)) < 2) { if (Date.now() - t0 > 10000) throw new Error('Blocker nicht gesetzt'); await sleep(30); }
    const t1 = Date.now(); const nach = await run(MIG5 + `\nshow lock_timeout;`); const dt = Date.now() - t1;
    await run(`select pg_terminate_backend(pid) from pg_stat_activity where application_name in ('QS23_LESER','QS23_SCHREIBER')`); await Promise.all([L, Wr]);
    const fpQ5 = await run(FP);
    ok(dt < 3000 && nach.split('\n').pop() === '0' && (await run(`show lock_timeout`)) === '0' && (await run(MD5)) === 'c0fe0f58fe3ebab701f0e04b3f9850cd',
       `QS-23: migration_q5 läuft neben offener Lese- (character_confirmed) und Schreibtransaktion (characters) in ${(dt / 1000).toFixed(1)} s durch; Q5-md5 wie in den Vorprüfungen; lock_timeout danach 0`, nach.split('\n').pop());
    ok((await run(DATEN)) === datenVor, 'QS-23: migration_q5 ändert keine Daten (bestätigtes Level, Zeitbezüge, Zähler unverändert)', await run(DATEN));
    ok((await run(`select has_function_privilege('anon','public.quest_level_sekunden(int)','execute')::text || '/' || has_function_privilege('authenticated','public.quest_level_sekunden(int)','execute')::text`)) === 'false/false',
       'QS-23: nach migration_q5 ist quest_level_sekunden weiter für anon und authenticated nicht ausführbar', '');
    ok((await probe()) === '5', 'QS-23: nach migration_q5 bestätigt Speichern nach 100 s Budget Level 5 (neue Kurve 12+20+28+36 s)', '');
    r = await C.psql(MIG5);
    ok(r.code !== 0 && /Q5 ist bereits eingespielt/.test(r.err) && (await run(FP)) === fpQ5, 'QS-23: migration_q5 ein zweites Mal – Vorprüfung bricht ab („bereits eingespielt“), nichts geändert', (r.err || '').slice(0, 120));
    r = await C.psql(RB4);
    ok(r.code !== 0 && /zuerst supabase\/rollback_q5/.test(r.err) && (await run(FP)) === fpQ5, 'QS-23: rollback_q4 verweigert, solange Q5 eingespielt ist, nichts geändert', (r.err || '').slice(0, 140));
    // Rollback Q5 mit von Hand geänderter Fassung: Abbruch, nichts geändert
    await run(`create or replace function public.quest_level_sekunden(p_level int) returns numeric language sql immutable set search_path = public, pg_temp as $$ select 2::numeric $$;`);
    const fpAnders2 = await run(FP); r = await C.psql(RB5);
    ok(r.code !== 0 && /weicht von der Q5-Fassung ab/.test(r.err) && (await run(FP)) === fpAnders2, 'QS-23: quest_level_sekunden nicht in der Q5-Fassung – rollback_q5 bricht ab, nichts geändert', (r.err || '').slice(0, 140));
    await run(fnSqlText(MIG5, 'quest_level_sekunden'));
    ok((await run(FP)) === fpQ5, 'QS-23: (Testaufbau) quest_level_sekunden wieder in der Q5-Fassung', '');
    const nachRb = await run(RB5 + `\nshow lock_timeout;`);
    ok(nachRb.split('\n').pop() === '0' && (await run(FP)) === fpQ4 && (await run(MD5)) === 'a55bdf010751c7d5b46cebf9dad34bef' && (await run(DATEN)) === datenVor,
       'QS-23: rollback_q5 = Q4-Stand (Q2-md5), Daten unverändert; lock_timeout danach 0', nachRb.split('\n').pop());
    ok((await probe()) === '4', 'QS-23: nach rollback_q5 gilt wieder die alte Kurve (100 s Budget -> Level 4)', '');
    r = await C.psql(RB5);
    ok(r.code !== 0 && /Q5 ist nicht eingespielt/.test(r.err) && (await run(FP)) === fpQ4, 'QS-23: rollback_q5 ohne eingespieltes Q5 bricht ab, nichts geändert', (r.err || '').slice(0, 120));
    await run(RB4);
    ok((await run(FP)) === fpQ3, 'QS-23: nach rollback_q5 ist rollback_q4 wieder möglich (= Q3-Stand)', '');
  } finally { C.stop(); }
});

E.stop(); process.exit(done());
