---
id: 068
titel: Reel – Aus Ast und Stein #1: Holzfälleraxt
kanal: instagram
format: reel
geplant_fuer: Sa 02.01.2027, 17:35 (Reel-Tag Sa, Serie Aus Ast und Stein)
status: autonom
freigegeben_von:
freigegeben_am:
video: marketing/grafiken/entwuerfe/068_reel_ast_und_stein_axt.mp4
video_url:
vorschau_ms: 500
bild: marketing/grafiken/entwuerfe/068_reel_ast_und_stein_axt_vorschau.jpg
veroeffentlicht_am: 2027-01-02 17:38 MEZ (16:38:17 UTC, autonom, instagram-reel:17988230991134907)
link: https://www.instagram.com/reel/Dhs0sQEBXJr/
---

## Ziel
Reichweite bei Nicht-Followern, neue Serie „Aus Ast und Stein“ (#1, Abschnitt 2 in `13_beitragsmix_serien.md`). Zeigt den echten Ablauf Sammeln → Herstellen → Werkzeug benutzen. Nach den Lehren der Wochenauswertung: **10,6 s**, **Auflösung vor Sekunde 2** (Untertitel „Holzfälleraxt hergestellt.“ bei ca. 1,9 s), **Hook 4 Wörter** („Aus Ast wird Axt.“). Kein Kampf. Bewusst ohne Neujahrsbezug, ohne Termine, ohne Zusagen. CTA: Folgen (Schlusskarte) und Frage in der Caption.

## Faktenprüfung
Geprüft am 31.12.2026 gegen `origin/main:index.html`; Aufnahme aus demselben Stand (`RW_REELS_STAND=origin/main node marketing/grafiken/reels_aufnahme.js ast`).
- Fundorte Ast, Kleiner Stein, Ranke auf der Karte, sammeln ohne Werkzeug → `NODES.stock` `n:'Ast'`, `NODES.stein` `n:'Kleiner Stein'`, `NODES.ranke` `n:'Ranke'` (ohne `tool`), Knopf „Einsammeln“ (`collect()`) → live. Im Video Meldungen „+2 Stock“, „+2 Kleiner Stein“, „+2 Ranke“ (`ITEMS.stock.n:'Stock'`).
- Holzfälleraxt aus Ast, Stein und Ranke herstellen → `RECIPES` `{id:'axt',kind:'tool',type:'holz',dur:15,cost:{stock:3,stein:2,ranke:2}}`, `ITEMS.axt.n:'Holzfälleraxt'`, Fenster „Herstellen“, `craft()` → live. In Caption ohne Mengen.
- Mit der Axt fällst du Bäume, ohne Axt nicht → `NODES.baum` `tool:'holz'`, `drop:'holz'`; Kartenkarte ohne Werkzeug „Werkzeug fehlt“, mit Werkzeug „🪓 Holzfälleraxt · Haltbarkeit 15“; im Video „+2 Holz“ → live
- Werkzeug nutzt sich ab und kann zerbrechen → `collect()`: `tool.dur--`, bei 0 „… zerbrochen!“ → live
- Holz braucht man für die Spitzhacke → `RECIPES` `{id:'spitzhacke',…,cost:{holz:2,stein:3,ranke:2}}`, `TOOLNAME.berg:'Spitzhacke'`, `NODES.erz` `tool:'berg'` (Eisenerzvorkommen) → live. Schlusskarte „Aus Holz und Stein wird die Spitzhacke.“ (Ranke vereinfacht weggelassen, wie im Serientitel).
- Quest „Erste Schritte“ (im Video als Spielmeldung sichtbar) → `QUESTS` `id:'q1'`, `t:'Erste Schritte'` → live
- **Kein Spielwert gesetzt (Regel „Nur echte Kämpfe“, Pascal 28.12.2026, sinngemäß für Sammeln/Herstellen):** kein Inventar, keine Energie, kein Leben, kein Zufall (`T.rand` nicht benutzt). Gespielt nur über Spielknöpfe (Einsammeln, Herstellen, Fenster schließen). Vorbereitung nur Testmodus-Spielstand (Wanderer Level 1, leeres Inventar). Ortswechsel zu den Fundorten per `setPos` = dasselbe wie Tippen auf die Karte im Testmodus (`map.on('click')` → `setPos` bei `S.test`). Die Schnitte überspringen nur echte Spielzeit: Vorher wurden ohne Aufnahme weitere Fundorte echt eingesammelt, bis je Material ein Fund fehlte; die Mengen (1–2 je Fund) fielen zufällig. Fundorte mit aggressiver Kreatur im Umkreis von 120 m übersprungen (Ortswahl, kein Spielwert).
- Video: echte Spielgrafik, Testmodus ohne Kartenkacheln (keine echten Orte), Anzeige „Testmodus“ ausgeblendet, Figur Wanderer Level 1 (keine Klasse, keine Pfadstufe, keine verborgene Klasse, keine Entwickler-Vorschau). Hook-Tafel mit echtem Item-Bild `items/axt.png`.
- Einzelbilder 0,0/0,2/0,5/0,8/1,1/1,4/1,7/1,95/3,0/4,2/5,5/7,5 s am 31.12.2026 angesehen: Ast-Karte mit „Einsammeln“ und Tafel ab Bild 1, Meldungen „+2 Stock“, „+2 Kleiner Stein“, „+2 Ranke“, Fenster „Herstellen“ mit aktivem Knopf, Untertitel „Holzfälleraxt hergestellt.“ bei 1,95 s, Baumkarte „Holzfälleraxt · Haltbarkeit 15“, Meldung „+2 Holz“, Schlusskarte „Folge für Teil 2“. Technisch: H.264 1080×1920, 30 fps, stille AAC-Spur, 0,85 MB.
- Ruin Walk insgesamt → in Entwicklung (Schlusskarte „In Entwicklung · echte Spielgrafik“, `config.json` `spiel_oeffentlich: false`)

## Caption Instagram
Aus Ast und Stein, Folge 1: Ohne Axt fällst du keinen Baum. Also baust du dir eine.

Ast, Kleiner Stein und Ranke liegen draußen am Weg. Ein paar Funde reichen, dann wird daraus im Fenster „Herstellen“ eine Holzfälleraxt.

Mit ihr gibt jeder Baum Holz. Sie nutzt sich dabei ab und kann irgendwann zerbrechen. Aus dem Holz entsteht später die Spitzhacke.

Alles im Video ist echte Spielgrafik. Ruin Walk ist noch in Entwicklung.

Was hebst du unterwegs zuerst auf: Ast, Stein oder Ranke?

#ruinwalk #gpsrpg #pixelartgame #indiedevde #gpsgame

## Hashtags
#ruinwalk #gpsrpg #pixelartgame #indiedevde #gpsgame
(Pools GPS/Draußen, RPG, Indie nach `09_hashtags_keywords.md`; 2 Nische + Marke, 2 mittel.)

## Alt-Text
Kurzes Hochformat-Video aus Ruin Walk. Oben eine Tafel mit einer großen Pixel-Art-Axt und dem Text „Aus Ast und Stein #1. Aus Ast wird Axt.“ Darunter eine Figur mit Kapuze auf einer hellen Karte, eine Karte „Ast“ mit dem Knopf „Einsammeln“. Meldungen „+2 Stock“, „+2 Kleiner Stein“, „+2 Ranke“. Dann das Fenster „Herstellen“ mit der Holzfälleraxt und der Untertitel „Holzfälleraxt hergestellt.“ Danach eine Baumkarte mit „Holzfälleraxt · Haltbarkeit 15“ und die Meldung „+2 Holz“. Untertitel „Mit der Axt fällst du Bäume.“ und „Holz brauchst du für die Spitzhacke.“ Zum Schluss das Logo und „Folge für Teil 2“.

## Notizen für Pascal
- Keine Musik (per API nicht wählbar). Szene `ast` in `marketing/grafiken/reels_aufnahme.js` ergänzt.
- Erste Folge der Serie „Aus Ast und Stein“; Teil 2 könnte die Spitzhacke und das Eisenerz zeigen.
