-- =============================================================================================================
-- Freigegeben (Pascal 10.12.2026) und LIVE eingespielt am 11.12.2026 (docs/QUEST_LIVEGANG.md). Nicht erneut einspielen.
-- Questkatalog v1: Tages- und Wochenquests für quest_defs (Version 1) und quest_pools (Rotation).
-- Stand 2026-12-10 · Zweig quest/katalog-entwurf · Beschreibung: docs/QUEST_KATALOG_V1_ENTWURF.md
-- Erzeugt aus einer Katalogliste (rw-welt-ki). Nur lokal gegen ein temporäres Postgres mit supabase/schema.sql geprüft.
--  * Ziele nur aus der Positivliste quest_raten(); Belohnungen innerhalb quest_belohnung_grenzen() (Tabellenregel quest_defs_belohnung).
--  * Versionen sind unveränderlich: on conflict do nothing (eine geänderte Fassung braucht version 2, nie ein Update).
--    Wiederholtes Einspielen ist ohne Wirkung. Steht unter einem Schlüssel schon ein ANDERER Inhalt (quest_defs oder quest_pools),
--    bricht die Nachprüfung ab und die ganze Transaktion wird zurückgenommen.
--  * 15 Tages- und 9 Wochenquests; je Periode zieht quest_rotation_wahl 3 davon (gewichtet, ohne die 3 der Vorperiode).
--  * Rücknahme, solange keine Rotation sie nennt: delete from quest_pools / quest_defs where quest_key in (…) and version = 1.
--    Danach nur noch aktiv = false (quest_defs_guard).
--  * Einspielen nur als Eigentümer (postgres): service_role darf die Prüffunktionen der Tabellenregeln nicht ausführen (Paket 3b §7).
-- =============================================================================================================
begin;
set local lock_timeout = '5s';

-- Sollstand als temporäre Tabelle (verschwindet mit dem Commit)
create temp table _katalog_v1 (quest_key text primary key, bereich text not null, ziele jsonb not null, belohnung jsonb not null,
                               texte jsonb not null, gewicht int not null) on commit drop;
insert into _katalog_v1 (quest_key, bereich, ziele, belohnung, texte, gewicht) values
  ('tg:jagd_am_weg', 'tag',
   '[{"typ":"kills","basis":8,"faktor":[1,1,1.1,1.1,1.2],"text":"Monster besiegen"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45],"items":{"trank":1}}',
   '{"titel":"Jagd am Wegrand","text":"Kreaturen streifen nah an deinen Wegen. Halte sie fern."}', 10),
  ('tg:seltene_faehrte', 'tag',
   '[{"typ":"kt.rare","basis":1,"text":"Seltenes Monster besiegen"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45]}',
   '{"titel":"Seltene Fährte","text":"Etwas Seltenes zieht durch die Wildnis. Finde es und stell dich ihm."}', 8),
  ('tg:felle', 'tag',
   '[{"typ":"col.fell","basis":3,"faktor":[1,1,1,1.15,1.15],"text":"Fell erbeuten"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45]}',
   '{"titel":"Warme Felle","text":"Fell wärmt und schützt. Hol es dir von den Kreaturen der Wildnis."}', 6),
  ('tg:streifzug', 'tag',
   '[{"typ":"walk","basis":800,"faktor":[1,1,1.1,1.1,1.2],"text":"Meter gehen"},{"typ":"kills","basis":4,"faktor":[1,1,1.1,1.1,1.2],"text":"Monster besiegen"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45]}',
   '{"titel":"Streifzug","text":"Geh deine Runde und stell dich dem, was dir begegnet."}', 10),
  ('tg:wegesrand', 'tag',
   '[{"typ":"nodes.stock","basis":4,"faktor":[1,1,1.25,1.5,1.5],"text":"Äste sammeln"},{"typ":"nodes.stein","basis":3,"faktor":[1,1,1.25,1.5,1.5],"text":"Kleine Steine sammeln"}]',
   '{"xp":[8,25,45,70,95],"kupfer":[8,10,15,22,34],"items":{"ranke":3}}',
   '{"titel":"Was am Weg liegt","text":"Äste und Steine – aus Kleinem wird Werkzeug."}', 10),
  ('tg:heilkraut', 'tag',
   '[{"typ":"nodes.kraut","basis":3,"faktor":[1,1,1,1.3,1.3],"text":"Heilkraut pflücken"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45]}',
   '{"titel":"Heilkraut","text":"Auf wilden Wiesen wächst Heilung. Pflück, was du findest."}', 6),
  ('tg:holzschlag', 'tag',
   '[{"typ":"nodes.baum","basis":3,"faktor":[1,1,1,1.3,1.3],"text":"Bäume fällen"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45],"items":{"stein":3}}',
   '{"titel":"Holzschlag","text":"Alte Bäume geben gutes Holz. Nimm deine Axt mit."}', 6),
  ('tg:erzader', 'tag',
   '[{"typ":"nodes.erz","basis":3,"faktor":[1,1,1,1.3,1.3],"text":"Eisenerz abbauen"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45],"items":{"holz":3}}',
   '{"titel":"Erzader","text":"Unter Fels und Trümmern liegt Eisen. Schlag es frei."}', 6),
  ('tg:ranken', 'tag',
   '[{"typ":"nodes.ranke","basis":4,"faktor":[1,1,1.25,1.5,1.5],"text":"Ranken sammeln"}]',
   '{"xp":[8,25,45,70,95],"kupfer":[8,10,15,22,34],"items":{"stock":3}}',
   '{"titel":"Ranken","text":"Ranken halten zusammen, was sonst zerfällt. Sammle sie."}', 6),
  ('tg:heiltrank', 'tag',
   '[{"typ":"crafted.trank","basis":1,"faktor":[1,1,2,2,2],"text":"Heiltrank herstellen"}]',
   '{"xp":[8,25,45,70,95],"kupfer":[8,10,15,22,34],"items":{"kraut":3}}',
   '{"titel":"Trank für unterwegs","text":"Braue einen Heiltrank, bevor du ihn brauchst."}', 8),
  ('tg:schmiederune', 'tag',
   '[{"typ":"crafted.rune0","basis":1,"text":"Schmiederune herstellen"}]',
   '{"xp":[8,25,45,70,95],"kupfer":[8,10,15,22,34]}',
   '{"titel":"Runenarbeit","text":"Fertige eine Schmiederune. Sie stützt deine nächste Verbesserung."}', 8),
  ('tg:kraeutersud', 'tag',
   '[{"typ":"nodes.kraut","basis":2,"text":"Heilkraut pflücken"},{"typ":"crafted.trank","basis":1,"text":"Heiltrank herstellen"}]',
   '{"xp":[8,25,45,70,95],"kupfer":[8,10,15,22,34]}',
   '{"titel":"Kräutersud","text":"Pflück Heilkraut und koch daraus einen Trank."}', 6),
  ('tg:ruhiger_gang', 'tag',
   '[{"typ":"walk","basis":1500,"faktor":[1,1,1.1,1.1,1.2],"text":"Meter gehen"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45]}',
   '{"titel":"Ruhiger Gang","text":"Geh deinen Weg in Ruhe. Schau auf die Straße, nicht nur auf die Karte."}', 8),
  ('tg:pfadfinder', 'tag',
   '[{"typ":"walk","basis":1000,"faktor":[1,1,1.1,1.1,1.2],"text":"Meter gehen"},{"typ":"nodes.ranke","basis":2,"text":"Ranken sammeln"},{"typ":"nodes.stock","basis":2,"text":"Äste sammeln"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45]}',
   '{"titel":"Pfadfinder","text":"Folge deinen Wegen und nimm mit, was am Rand wächst."}', 8),
  ('tg:jaeger_sammler', 'tag',
   '[{"typ":"kills","basis":5,"faktor":[1,1,1.1,1.1,1.2],"text":"Monster besiegen"},{"typ":"nodes.stein","basis":3,"faktor":[1,1,1.25,1.5,1.5],"text":"Kleine Steine sammeln"}]',
   '{"xp":[10,35,60,90,125],"kupfer":[10,12,20,30,45]}',
   '{"titel":"Jäger und Sammler","text":"Halte die Wildnis in Schach und sammle unterwegs Steine."}', 10),
  ('wo:grosse_jagd', 'woche',
   '[{"typ":"kills","basis":30,"faktor":[1,1,1.1,1.1,1.2],"text":"Monster besiegen"}]',
   '{"xp":[55,190,325,485,675],"kupfer":[55,65,110,160,245],"items":{"trank":3}}',
   '{"titel":"Die große Jagd","text":"Eine Woche, viele Kreaturen. Zeig der Wildnis, wer hier wandert."}', 10),
  ('wo:seltene_beute', 'woche',
   '[{"typ":"kt.rare","basis":3,"faktor":[1,1,1,1.3,1.3],"text":"Seltene Monster besiegen"}]',
   '{"xp":[55,190,325,485,675],"kupfer":[55,65,110,160,245],"items":{"rune0":1}}',
   '{"titel":"Seltene Beute","text":"Seltene Kreaturen verbergen sich gut. Spür sie auf und besiege sie."}', 8),
  ('wo:weite_wege', 'woche',
   '[{"typ":"walk","basis":6000,"faktor":[1,1,1.1,1.2,1.25],"text":"Meter gehen"}]',
   '{"xp":[40,140,240,360,500],"kupfer":[40,48,80,120,180],"items":{"trank":2}}',
   '{"titel":"Weite Wege","text":"Viele kurze Wege ergeben einen langen. Geh sicher und bei Tageslicht."}', 8),
  ('wo:kraeuterkunde', 'woche',
   '[{"typ":"nodes.kraut","basis":6,"faktor":[1,1,1.2,1.2,1.4],"text":"Heilkraut pflücken"},{"typ":"crafted.trank","basis":3,"faktor":[1,1,1,1.3,1.3],"text":"Heiltränke herstellen"}]',
   '{"xp":[40,140,240,360,500],"kupfer":[40,48,80,120,180],"items":{"kraut":6}}',
   '{"titel":"Kräuterkunde","text":"Sammle Heilkraut und braue Tränke für schwere Kämpfe."}', 6),
  ('wo:holz_und_eisen', 'woche',
   '[{"typ":"nodes.baum","basis":5,"faktor":[1,1,1.2,1.2,1.4],"text":"Bäume fällen"},{"typ":"nodes.erz","basis":5,"faktor":[1,1,1.2,1.2,1.4],"text":"Eisenerz abbauen"}]',
   '{"xp":[40,140,240,360,500],"kupfer":[40,48,80,120,180],"items":{"rune0":1}}',
   '{"titel":"Holz und Eisen","text":"Axt und Spitzhacke wollen Arbeit. Fäll Bäume, brich Erz."}', 6),
  ('wo:werkstatt', 'woche',
   '[{"typ":"crafted.rune0","basis":2,"text":"Schmiederunen herstellen"},{"typ":"crafted.axt","basis":1,"text":"Holzfälleraxt herstellen"},{"typ":"crafted.spitzhacke","basis":1,"text":"Spitzhacke herstellen"}]',
   '{"xp":[30,105,180,270,375],"kupfer":[30,35,60,90,135],"items":{"ranke":8,"stein":8}}',
   '{"titel":"Die Werkstatt","text":"Werkzeug bricht, Runen helfen. Stell her, was du brauchst."}', 8),
  ('wo:trophaeen', 'woche',
   '[{"typ":"col.fell","basis":6,"faktor":[1,1,1,1.15,1.15],"text":"Fell erbeuten"},{"typ":"col.feder","basis":2,"text":"Federn erbeuten"}]',
   '{"xp":[40,140,240,360,500],"kupfer":[40,48,80,120,180]}',
   '{"titel":"Trophäen der Wildnis","text":"Fell und Feder erzählen von deinen Kämpfen. Aaskrähen ziehen überall umher."}', 6),
  ('wo:fremde_pfade', 'woche',
   '[{"typ":"col.gift","basis":1,"text":"Giftdrüse erbeuten"},{"typ":"col.knochen","basis":1,"text":"Knochensplitter erbeuten"},{"typ":"col.haut","basis":1,"text":"Schuppenhaut erbeuten"}]',
   '{"xp":[40,140,240,360,500],"kupfer":[40,48,80,120,180],"items":{"trank":2}}',
   '{"titel":"Fremde Pfade","text":"Jede Wildnis gibt anderes. Verlass die bekannten Wege – bei Tag."}', 5),
  ('wo:volle_taschen', 'woche',
   '[{"typ":"nodes.stock","basis":12,"faktor":[1,1,1.2,1.2,1.4],"text":"Äste sammeln"},{"typ":"nodes.stein","basis":12,"faktor":[1,1,1.2,1.2,1.4],"text":"Kleine Steine sammeln"}]',
   '{"xp":[40,140,240,360,500],"kupfer":[40,48,80,120,180],"items":{"kraut":6}}',
   '{"titel":"Volle Taschen","text":"Wer viel geht, findet viel. Füll deine Taschen mit dem, was der Weg gibt."}', 10);

-- Vorprüfung: nur Zielschlüssel aus der Positivliste (sonst wäre die Quest nie abschließbar; die Tabellenregel prüft das nicht)
do $$ declare n text; begin
  select string_agg(s.quest_key || ':' || (z->>'typ'), ', ') into n from _katalog_v1 s, jsonb_array_elements(s.ziele) z where not (public.quest_raten() ? (z->>'typ'));
  if n is not null then raise exception 'katalog_v1: Ziele außerhalb quest_raten: %', n; end if;
end $$;

-- Katalog (Version 1). Belohnungen prüft die Tabellenregel quest_defs_belohnung, Ziele quest_ziele_ok.
insert into public.quest_defs (quest_key, version, bereich, ziele, belohnung, texte, aktiv)
select quest_key, 1, bereich, ziele, belohnung, texte, true from _katalog_v1 order by quest_key
on conflict (quest_key, version) do nothing;

-- Rotation: Pooleintrag je Vorlage mit Gewicht
insert into public.quest_pools (periode_typ, quest_key, version, gewicht, aktiv)
select bereich, quest_key, 1, gewicht, true from _katalog_v1 order by quest_key
on conflict (periode_typ, quest_key) do nothing;

-- Nachprüfung: Gab es Schlüssel/Version oder Pooleintrag schon mit anderem Inhalt, bricht alles ab (nichts eingespielt).
do $$ declare n text; begin
  select string_agg(s.quest_key, ', ') into n from _katalog_v1 s
    left join public.quest_defs d on d.quest_key = s.quest_key and d.version = 1
   where d.quest_key is null or d.bereich <> s.bereich or d.ziele <> s.ziele or d.belohnung <> s.belohnung or d.texte <> s.texte;
  if n is not null then raise exception 'katalog_v1: quest_defs weicht ab: %', n; end if;
  select string_agg(s.quest_key, ', ') into n from _katalog_v1 s
    left join public.quest_pools p on p.periode_typ = s.bereich and p.quest_key = s.quest_key
   where p.quest_key is null or p.version <> 1 or p.gewicht <> s.gewicht;
  if n is not null then raise exception 'katalog_v1: quest_pools weicht ab: %', n; end if;
end $$;

commit;
