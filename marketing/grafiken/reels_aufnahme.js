/* Reels 010–012 (Reels als Hauptformat, Entscheidung Pascal 23.11.2026) – Aufnahme aus dem echten Spiel + Schnitt.
   Regeln: Bewegung aus dem Spiel ab Bild 1 (Kampf, Treffer, Levelaufstieg) statt Titeltext · 10–20 s · fester Serien-Kicker ·
   am Ende kurzer Folgen-Hinweis (kein Link, keine Aufforderung zum Spielen/Testen) · keine verborgenen Klassen (PATHS[*].st[2]).
   Ablauf:
   1. Exportiert den committeten Stand (git archive HEAD: index.html, Sprites, Bilder, Test-Harness) in ein Temp-Verzeichnis –
      uncommittete Änderungen im Arbeitsbaum fließen so nicht ins Video. HEAD = Stand von main für index.html (geprüft 23.11.2026).
   2. Öffnet das Spiel im Testmodus (Startposition Augsburg, kein echter Standort) mit echtem Leaflet 1.9.4 (npm-Paket, wie im
      Spiel von unpkg), aber OHNE Kartenkacheln und ohne Overpass/Supabase → heller Kartengrund ohne Straßen, keine echten Orte.
      Die Anzeige „🧪 Testmodus“ wird ausgeblendet (nur kosmetisch). Wartezeiten werden herausgeschnitten (Aufnahme pausiert).
   3. Nimmt per Chrome-Screencast (CDP) 1080×1920 auf, Untertitel/Kicker liegen als eigene Ebene über dem Spiel (keine Klicks).
   4. Schneidet mit ffmpeg: 30 fps, H.264, stille AAC-Spur, +faststart, Schlusskarte mit Folgen-Hinweis.
   Aufruf (Repo-Wurzel): node marketing/grafiken/reels_aufnahme.js [boss|saurier|igel|level …]   (ohne Argument: alle)
   Leaflet: LEAFLET_DIR=<ordner mit leaflet.js/leaflet.css>, sonst lädt das Skript leaflet@1.9.4 per „npm pack“ in ein Temp-Verzeichnis.
   Ergebnis: marketing/grafiken/entwuerfe/01x_reel_<name>.mp4 (+ _vorschau.jpg) */
const path = require('path'), fs = require('fs'), os = require('os'), cp = require('child_process');
const REPO = path.resolve(__dirname, '../..');
const TMP = fs.mkdtempSync(path.join(os.tmpdir(), 'rw-reels-'));
const FPS = 30, ENDE = 2.4, UEB = 0.4;

// 1. Committeten Stand exportieren
const ROOT = path.join(TMP, 'spiel'); fs.mkdirSync(ROOT);
// Stand wählbar: RW_REELS_STAND=<ref> (z. B. origin/main = Live-Stand, seit 14.12.2026 weicht der Arbeitszweig bei index.html ab); Standard HEAD
const STAND = process.env.RW_REELS_STAND || 'HEAD';
if (!/^[\w./-]+$/.test(STAND)) throw new Error('ungültiger Stand ' + STAND);
cp.execSync(`git archive ${STAND} index.html pxdom.js sprites.js sprites_chars.js sprites_figs.js sprites_gear.js sprites_items.js sprites_mobs.js sprites_skills.js figs items status assets tests | tar -x -C "${ROOT}"`, { cwd: REPO });
fs.cpSync(path.join(REPO, '.claude/skills/ruinwalk-grafik/fonts'), path.join(ROOT, '_fonts'), { recursive: true });
fs.cpSync(path.join(REPO, 'marketing/grafiken/sprites'), path.join(ROOT, '_sprites'), { recursive: true });   // echte Monster-Sprites (sprites-export.js) für die Hook-Tafel
let LF = process.env.LEAFLET_DIR;
if (!LF) { const d = path.join(TMP, 'leaflet'); fs.mkdirSync(d); cp.execSync('npm pack leaflet@1.9.4 --silent', { cwd: d }); cp.execSync('tar xzf leaflet-1.9.4.tgz', { cwd: d }); LF = path.join(d, 'package/dist'); }
const H = require(path.join(ROOT, 'tests/harness.js')), U = require(path.join(ROOT, 'tests/util.js'));

// Ebene über dem Spiel: Kicker (Serie) + Untertitel. Liegt unter der Spielfigur, ca. 1075–1290 px Höhe (über den Fähigkeiten, frei von Reels-Bedienelementen).
const EBENE = `(() => { if (document.getElementById('rwE')) return;
  const st = document.createElement('style'); st.textContent = "@import url('/_fonts/fonts.css');#gps{visibility:hidden!important}" +
   "#rwE{position:fixed;left:0;right:0;top:404px;z-index:2147483647;pointer-events:none;text-align:center;font-family:'Crimson Text',serif}" +
   "#rwE .k{display:inline-block;font:700 12.5px Cinzel,serif;letter-spacing:.16em;color:#f0c982;text-transform:uppercase;background:#120f0de6;border:1px solid rgba(216,164,93,.6);padding:4px 10px;border-radius:3px}" +
   "#rwE .s{display:block;margin:8px auto 0;max-width:330px;font:600 19px/1.25 'Crimson Text',serif;color:#f3e8d8;background:#120f0de0;border:1px solid rgba(216,164,93,.45);padding:7px 14px;border-radius:5px;transition:opacity .2s}" +
   "#rwE .s:empty{opacity:0}#rwE .k:empty{display:none}" +
   // Hook-Tafel für die erste Sekunde (Regel 13_beitragsmix_serien.md, Abschnitt 2): Motiv groß (echtes Sprite aus marketing/grafiken/sprites/) + Hook-Zeile ≤ 6 Wörter, oben über der Kampfkarte, Spielszene darunter bleibt sichtbar
   "#rwH{position:fixed;left:12px;right:12px;top:8px;z-index:2147483647;pointer-events:none;display:flex;align-items:center;gap:12px;background:#120f0d;border:2px solid rgba(216,164,93,.7);border-radius:8px;padding:10px 14px}" +
   "#rwH[hidden]{display:none}#rwH img{width:128px;height:128px;image-rendering:pixelated;flex:none}" +
   "#rwH .hk{font:700 11.5px Cinzel,serif;letter-spacing:.16em;color:#f0c982;text-transform:uppercase}#rwH .ht{font:700 27px/1.15 Cinzel,serif;color:#f3e8d8;margin-top:6px}";
  document.head.appendChild(st); const d = document.createElement('div'); d.id = 'rwE'; d.innerHTML = '<span class="k"></span><span class="s"></span>'; document.body.appendChild(d);
  const h = document.createElement('div'); h.id = 'rwH'; h.hidden = true; h.innerHTML = '<img alt=""><div><div class="hk"></div><div class="ht"></div></div>'; document.body.appendChild(h); })()`;

async function aufnahme(browser, url, seed, szene) {
  const ctx = await browser.newContext({ viewport: { width: 405, height: 720 }, deviceScaleFactor: 1080 / 405, isMobile: true, hasTouch: true });
  const p = await ctx.newPage(); const fehler = []; p.on('pageerror', e => fehler.push(e.message));
  await p.route('**/unpkg.com/leaflet@1.9.4/dist/leaflet.css', r => r.fulfill({ body: fs.readFileSync(path.join(LF, 'leaflet.css'), 'utf8'), contentType: 'text/css' }));
  await p.route('**/unpkg.com/leaflet@1.9.4/dist/leaflet.js', r => r.fulfill({ body: fs.readFileSync(path.join(LF, 'leaflet.js'), 'utf8') + '\n;(()=>{const o=L.map;L.map=function(){const m=o.apply(this,arguments);window.__rwKarte=m;return m;};})();', contentType: 'application/javascript' }));   // Karteninstanz merken, um wie per Zwei-Finger-Zoom näher heranzugehen
  await p.route(/openstreetmap|overpass|\.supabase\.co|fonts\.googleapis|fonts\.gstatic/, r => r.abort());
  await p.addInitScript(sd => { window.__RW_TEST = true; localStorage.setItem('ruinwalk_v1', JSON.stringify(sd)); localStorage.setItem('ruinwalk_tut', '1'); }, seed);
  await p.goto(url + '/index.html'); await p.waitForFunction(() => window.__RW); await p.waitForTimeout(400);
  await p.evaluate(() => { const b = document.querySelector('[data-a=starttest]'); if (b) b.click(); }); await p.waitForTimeout(700);
  await U.install(p); await p.evaluate(EBENE);
  // alle Spielmeldungen mitschreiben (Meldungen ersetzen einander schnell; Warten auf Ereignisse über diese Liste)
  await p.evaluate(() => { window.__rwMeld = []; new MutationObserver(() => window.__rwMeld.push(document.querySelector('#toast').textContent)).observe(document.querySelector('#toast'), { childList: true, characterData: true, subtree: true }); });
  if (process.env.RW_REELS_DEBUG) { p.on('console', m => console.log('  [spiel] ' + m.text())); await p.evaluate(() => { new MutationObserver(() => console.log('toast: ' + document.querySelector('#toast').textContent)).observe(document.querySelector('#toast'), { childList: true, characterData: true, subtree: true }); }); } await p.evaluate(() => document.fonts.ready);
  // Screencast: Bilder nur während „aktiv“, Pausen werden aus der Zeitachse entfernt
  const cdp = await ctx.newCDPSession(p), bilder = []; let aktiv = false, versatz = 0, pauseAb = 0, nr = 0, abZeit = 0;
  const ordner = fs.mkdtempSync(path.join(TMP, 'f-'));
  cdp.on('Page.screencastFrame', f => { cdp.send('Page.screencastFrameAck', { sessionId: f.sessionId }).catch(() => {});
    if (!aktiv || f.metadata.timestamp < abZeit) return; /* verspätet zugestellte Bilder von vor start() verwerfen (sonst veraltetes erstes Bild ohne Hook) */ const datei = path.join(ordner, `${String(++nr).padStart(5, '0')}.jpg`); fs.writeFileSync(datei, Buffer.from(f.data, 'base64'));
    bilder.push({ t: f.metadata.timestamp - versatz, datei }); });
  await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 92, maxWidth: 1080, maxHeight: 1920, everyNthFrame: 1 });
  const A = {
    p, warte: ms => p.waitForTimeout(ms),
    sag: (k, s) => p.evaluate(([k, s]) => { const e = document.getElementById('rwE'); if (k !== null) e.querySelector('.k').textContent = k; e.querySelector('.s').textContent = s || ''; }, [k, s]),
    hook: (bild, kicker, text) => p.evaluate(([b, k, t]) => { const h = document.getElementById('rwH'); if (!b) { h.hidden = true; return; }
      h.querySelector('img').src = b; h.querySelector('.hk').textContent = k; h.querySelector('.ht').textContent = t; h.hidden = false;
      return h.querySelector('img').decode().catch(() => {}); }, [bild, kicker, text]),
    start: () => { aktiv = true; abZeit = Date.now() / 1000; if (pauseAb) versatz += Date.now() / 1000 - pauseAb; pauseAb = 0; return p.evaluate(() => { document.getElementById('rwE').style.outline = '0px solid transparent'; }); },
    pause: async () => { await p.waitForTimeout(60); A.ende = Date.now() / 1000 - versatz; aktiv = false; pauseAb = Date.now() / 1000; },
    // Zuschlagen, sobald der Knopf frei ist (echter Klick auf den Spielknopf)
    // näher heranzoomen (wie Zwei-Finger-Zoom im Spiel, maxZoom 19) und auf die Spielfigur zentrieren
    zoom: z => p.evaluate(z => { const R = __RW; __rwKarte.setView([R.P.lat, R.P.lon], z, { animate: false }); }, z),
    schlag: () => p.evaluate(() => { const b = document.querySelector('#cAct'); if (b && !b.disabled && b.dataset.a === 'shoot') { b.click(); return true; } return false; }),
  };
  A.kampf = async (ms) => { const bis = Date.now() + ms; while (Date.now() < bis) { await A.schlag(); await p.waitForTimeout(120); } };
  await szene(A);
  if (aktiv) await A.pause();
  await cdp.send('Page.stopScreencast').catch(() => {});
  if (fehler.length) throw new Error('JS-Fehler im Spiel: ' + fehler.join('; '));
  await ctx.close();
  return { bilder, ende: A.ende };
}

// Schlusskarte (Folgen-Hinweis, kein Link)
async function schluss(browser, s) {
  const ctx = await browser.newContext({ viewport: { width: 1080, height: 1920 } }); const q = await ctx.newPage();
  const f = path.join(TMP, `ende_${s.id}.html`);
  fs.writeFileSync(f, `<!doctype html><html><head><link rel="stylesheet" href="file://${path.join(REPO, '.claude/skills/ruinwalk-grafik/fonts/fonts.css')}"><style>*{margin:0;box-sizing:border-box}body{width:1080px;height:1920px;position:relative;overflow:hidden;background:#120f0d;color:#f3e8d8;text-align:center}</style></head><body>
    <div style="position:absolute;inset:0;background:url(file://${path.join(REPO, 'assets/bg_chars.jpg')}) center/cover"></div>
    <div style="position:absolute;inset:0;background:linear-gradient(180deg,#0a0807ee 0%,#0a080799 40%,#0a0807dd 75%,#0a0807f7 100%)"></div>
    <div style="position:absolute;inset:28px;border:2px solid rgba(216,164,93,.35)"></div>
    <img src="file://${path.join(REPO, 'assets/logo.png')}" style="position:absolute;left:315px;top:330px;width:450px;filter:drop-shadow(0 8px 24px #000)">
    <div style="position:absolute;left:80px;right:80px;top:700px">
      <div style="font:700 34px Cinzel,serif;letter-spacing:.18em;color:#f0c982;text-transform:uppercase">${s.kicker}</div>
      <div style="font:700 104px/1.08 Cinzel,serif;margin-top:34px;text-shadow:0 4px 20px #000">${s.folge}</div>
      <div style="font:400 46px/1.35 'Crimson Text',serif;color:#e6d6c4;margin-top:36px">${s.weiter}</div>
      <div style="display:inline-block;margin-top:56px;font:600 30px Cinzel,serif;letter-spacing:.1em;border:2px solid #ff7a2f;color:#ffd9bf;padding:12px 24px;border-radius:4px;background:#ff7a2f22">In Entwicklung · echte Spielgrafik</div>
    </div></body></html>`);
  await q.goto('file://' + f);
  await q.evaluate(async () => { await document.fonts.ready; await Promise.all([...document.images].map(i => i.complete ? 0 : new Promise(r => { i.onload = i.onerror = r; }))); });
  const png = path.join(TMP, `ende_${s.id}.png`); await q.screenshot({ path: png }); await ctx.close(); return png;
}

function schnitt(r, ende, s) {
  const OUT = path.join(REPO, 'marketing/grafiken/entwuerfe', s.datei);
  const b = r.bilder; if (b.length < 10) throw new Error('zu wenige Bilder aufgenommen: ' + b.length);
  const t0 = b[0].t, lines = [];
  for (let i = 0; i < b.length; i++) { const d = ((i + 1 < b.length ? b[i + 1].t : r.ende) - b[i].t); lines.push(`file '${b[i].datei}'`, `duration ${Math.max(0.001, d).toFixed(4)}`); }
  lines.push(`file '${b[b.length - 1].datei}'`);
  const liste = path.join(TMP, `liste_${s.id}.txt`); fs.writeFileSync(liste, lines.join('\n'));
  const spiel = Math.max(0, r.ende - t0);
  const roh = path.join(TMP, `roh_${s.id}.mp4`);
  cp.execFileSync('ffmpeg', ['-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', liste, '-vf', `scale=1080:1920:flags=lanczos,fps=${FPS},format=yuv420p`, '-t', spiel.toFixed(3), '-c:v', 'libx264', '-crf', '16', '-preset', 'medium', roh]);
  const gesamt = spiel + ENDE - UEB;
  cp.execFileSync('ffmpeg', ['-y', '-v', 'error', '-i', roh, '-loop', '1', '-t', String(ENDE), '-i', ende, '-f', 'lavfi', '-t', '30', '-i', 'anullsrc=channel_layout=stereo:sample_rate=48000',
    '-filter_complex', `[0:v]settb=AVTB,fps=${FPS},format=yuv420p[a];[1:v]scale=1080:1920,fps=${FPS},format=yuv420p,setsar=1[b];[a]setsar=1[a1];[a1][b]xfade=transition=fadeblack:duration=${UEB}:offset=${(spiel - UEB).toFixed(3)}[v]`,
    '-map', '[v]', '-map', '2:a', '-c:v', 'libx264', '-profile:v', 'high', '-preset', 'slow', '-crf', '20', '-pix_fmt', 'yuv420p', '-r', String(FPS),
    '-c:a', 'aac', '-b:a', '128k', '-ar', '48000', '-movflags', '+faststart', '-t', gesamt.toFixed(3), OUT]);
  cp.execFileSync('ffmpeg', ['-y', '-v', 'error', '-ss', String(s.vorschau), '-i', OUT, '-frames:v', '1', '-q:v', '3', OUT.replace(/\.mp4$/, '_vorschau.jpg')]);
  console.log(`Reel ${s.id}: ${path.relative(REPO, OUT)} · ${gesamt.toFixed(1)} s · ${(fs.statSync(OUT).size / 1e6).toFixed(2)} MB · ${b.length} Bilder (${(b.length / spiel).toFixed(0)}/s)`);
}

// ---------- Szenen (Fakten: siehe Entwürfe 010–013, Abschnitt Faktenprüfung) ----------
const SZENEN = {
  // 010 Gebietsboss #1: Bergtroll (MOBS.bergtroll, BFX.bergtroll: Felsbrocken = Wucht → Abwehr; Phase 2: harte Haut)
  boss: { id: '010', datei: '010_reel_gebietsboss_bergtroll.mp4', vorschau: 0.8, kicker: 'Gebietsboss #1', folge: 'Folge für<br>Teil 2', weiter: 'Nächster Gebietsboss,<br>neue Mechanik.',
    seed: { lv: 45, cls: 'krieger', path: 'ritter', tier: 2, xp: 0, cu: 300, test: true, hp: 9999, en: 100, inv: { trank: 3 } },
    async lauf(A) {
      const id = await A.p.evaluate(() => { const R = __RW; const a = T.area(); const e = a.find(x => x.type === 'bergtroll'); if (!e) return null;
        R.setPos(e.lat - 0.00013, e.lon + 0.00006, 5); R.refreshWorld(); R.S.hp = R.maxHP(); R.S.en = 100; R.S.mh[e.id] = 7520; R.select(e.id); return e.id; });
      if (!id) throw new Error('kein Bergtroll gefunden');
      await A.zoom(19);
      // Vorlauf (nicht im Video): angreifen, bis der Troll herangekommen ist
      await A.p.evaluate(() => { const b = document.querySelector('#cAct'); if (b && !b.disabled) b.click(); });
      await A.p.waitForFunction(() => /· (1[01]|\d) m entfernt/.test(document.querySelector('#cSub').textContent), null, { timeout: 15000, polling: 50 });
      await A.zoom(19); await A.p.evaluate(() => { __RW.S.hp = __RW.maxHP(); });
      await A.sag('Gebietsboss #1 · Bergtroll', 'Der Bergtroll. Gebietsboss aus Fels und Berg.');
      await A.start(); await A.kampf(2600);
      await A.p.waitForFunction(() => __rwMeld.some(t => /Haut des Trolls/.test(t)), null, { timeout: 6000, polling: 50 }).catch(() => {});
      await A.sag(null, 'Seine Haut wird hart. Nur kritische Treffer brechen sie.'); await A.kampf(2600);
      await A.pause();
      // Wartezeit bis zum ersten Spezialangriff herausschneiden (BFX: erster Angriff 9 s nach Kampfbeginn)
      await A.p.waitForFunction(() => /Felsbrocken/.test(document.querySelector('#tele').textContent || ''), null, { timeout: 20000, polling: 50 });
      await A.p.evaluate(() => { __RW.S.hp = Math.max(__RW.S.hp, Math.round(__RW.maxHP() * .8)); });   // statt Trank-Pause im Schnitt
      await A.sag(null, 'Er hebt einen Felsbrocken. Jetzt: Abwehr!'); await A.start(); await A.warte(1200);
      await A.p.evaluate(() => document.querySelector('#react [data-a=guard]').click());
      await A.p.waitForFunction(() => __rwMeld.some(t => /Abgewehrt/.test(t)), null, { timeout: 8000, polling: 30 });
      await A.sag(null, 'Abgewehrt. Doch der Kampf geht weiter.'); await A.kampf(1800);
      await A.sag(null, 'Fünf Gebietsbosse, jeder mit eigener Mechanik.'); await A.kampf(2400);
    } },
  // 038 Gebietsboss #2: Sumpfsaurier (MOBS.sumpfsaurier tier 'area', hab 's'; BFX.sumpfsaurier: Giftwolke = Zauber → Unterbrechen, Säurestrahl = Wucht → Abwehr)
  saurier: { id: '038', datei: '038_reel_gebietsboss_sumpfsaurier.mp4', vorschau: 0.5, kicker: 'Gebietsboss #2', folge: 'Folge für<br>Teil 3', weiter: 'Nächster Gebietsboss,<br>neue Mechanik.',
    seed: { lv: 45, cls: 'krieger', path: 'ritter', tier: 2, xp: 0, cu: 300, test: true, hp: 9999, en: 100, inv: { trank: 3 } },
    async lauf(A) {
      const id = await A.p.evaluate(() => { const R = __RW; let a = T.area(), e = a.find(x => x.type === 'sumpfsaurier');
        // weitere Gebiete absuchen, falls im ersten kein Sumpfsaurier steht
        for (let k = 1; !e && k < 40; k++) { R.setPos(R.P.lat + 0.02 * k, R.P.lon, 5); a = R.areaEnts(); e = a.find(x => x.type === 'sumpfsaurier'); }
        if (!e) return null;
        R.setPos(e.lat - 0.00013, e.lon + 0.00006, 5); R.refreshWorld(); R.S.hp = R.maxHP(); R.S.en = 100; R.S.mh[e.id] = 9200; R.select(e.id); return e.id; });
      if (!id) throw new Error('kein Sumpfsaurier gefunden');
      await A.zoom(19);
      // Vorlauf (nicht im Video): angreifen, bis der Saurier herangekommen ist und die Giftwolke angekündigt wird (BFX: erster Angriff 9 s nach Kampfbeginn)
      await A.p.evaluate(() => { const b = document.querySelector('#cAct'); if (b && !b.disabled) b.click(); });
      await A.p.waitForFunction(() => /Giftwolke/.test(document.querySelector('#tele').textContent || ''), null, { timeout: 25000, polling: 30 });
      await A.zoom(19); await A.p.evaluate(() => { __RW.S.hp = __RW.maxHP(); __RW.S.en = 100; });
      // Hook ab Bild 1: Sumpfsaurier groß (Sprite m_sumpfsaurier) + Spieltext „Eine Giftwolke zieht auf.“ (4 Wörter, BFX.sumpfsaurier.a[0].h), Angriff läuft sofort
      await A.sag('', ''); await A.hook('/_sprites/m_sumpfsaurier.png', 'Gebietsboss #2', 'Eine Giftwolke zieht auf.'); await A.warte(400);   // Tafel erst sichtbar, dann aufnehmen (sonst erstes Bild ohne Hook)
      await A.start(); await A.kampf(900);
      await A.hook(null); await A.sag('Gebietsboss #2 · Sumpfsaurier', 'Ein Zauber. Jetzt: Unterbrechen!'); await A.warte(500);
      // Störschlag: Erfolgschance im Spiel 70 % für diese Figur (reactDo); Zufall fest auf ein mögliches Ergebnis (Erfolg)
      await A.p.evaluate(() => { T.rand([], .3); document.querySelector('#react [data-a=intr]').click(); });
      await A.p.waitForFunction(() => __rwMeld.some(t => /Unterbrochen/.test(t)), null, { timeout: 6000, polling: 30 });
      await A.sag(null, 'Unterbrochen. Die Giftwolke misslingt.'); await A.kampf(1800);
      await A.pause();
      // Wartezeit bis zum zweiten Spezialangriff herausschneiden
      // währenddessen Lebenspunkte hochhalten (statt Trank-Pause im Schnitt), damit nach dem Schnitt kein Sprung in der Anzeige zu sehen ist
      await A.p.waitForFunction(() => { __RW.S.hp = Math.max(__RW.S.hp, Math.round(__RW.maxHP() * .8)); __RW.S.en = 100; return /Säurestrahl/.test(document.querySelector('#tele').textContent || ''); }, null, { timeout: 25000, polling: 30 });
      await A.p.evaluate(() => { __RW.S.hp = Math.max(__RW.S.hp, Math.round(__RW.maxHP() * .8)); }); await A.schlag();   // Schlag aktualisiert die Anzeige
      await A.sag(null, 'Säurestrahl ist Wucht. Jetzt: Abwehr!'); await A.warte(300); await A.start(); await A.warte(900);
      await A.p.evaluate(() => document.querySelector('#react [data-a=guard]').click());
      await A.p.waitForFunction(() => __rwMeld.some(t => /Abgewehrt/.test(t)), null, { timeout: 8000, polling: 30 });
      await A.sag(null, 'Abgewehrt. Der Kampf geht weiter.'); await A.kampf(1800);
      await A.sag(null, 'Fünf Gebietsbosse, jeder mit eigener Mechanik.'); await A.kampf(2300);
    } },
  // 046 Gebietsboss #3: Aschedrache (MOBS.aschedrache tier 'area', hab 'r'; BFX.aschedrache: Feuerodem = Zauber → Unterbrechen, Schwanzschlag = Wucht → Abwehr;
  // bossTick: Phase 1 → „Der Drache steigt auf! Nur Fernkämpfer treffen ihn“). Figur: Bogenschütze, Pfad Scharfschütze Stufe 2 (sichtbar, Reichweite 90 ≥ 45)
  drache: { id: '046', datei: '046_reel_gebietsboss_aschedrache.mp4', vorschau: 0.5, kicker: 'Gebietsboss #3', folge: 'Folge für<br>Teil 4', weiter: 'Nächster Gebietsboss,<br>neue Mechanik.',
    seed: { lv: 45, cls: 'bogen', path: 'scharf', tier: 2, xp: 0, cu: 300, test: true, hp: 9999, en: 100, inv: { trank: 3 } },
    async lauf(A) {
      const id = await A.p.evaluate(() => { const R = __RW; let a = T.area(), e = a.find(x => x.type === 'aschedrache');
        for (let k = 1; !e && k < 40; k++) { R.setPos(R.P.lat + 0.02 * k, R.P.lon, 5); a = R.areaEnts(); e = a.find(x => x.type === 'aschedrache'); }
        if (!e) return null;
        R.setPos(e.lat - 0.00013, e.lon + 0.00006, 5); R.refreshWorld(); R.S.hp = R.maxHP(); R.S.en = 100; R.S.mh[e.id] = 11500; R.select(e.id); return e.id; });
      if (!id) throw new Error('kein Aschedrache gefunden');
      await A.zoom(19);
      // Vorlauf (nicht im Video): angreifen, bis der Feuerodem angekündigt wird (BFX: erster Angriff 9 s nach Kampfbeginn); Leben des Drachen über 75 % halten (noch keine Flugphase)
      await A.p.evaluate(() => { const b = document.querySelector('#cAct'); if (b && !b.disabled) b.click(); });
      await A.p.waitForFunction(id => { __RW.S.mh[id] = Math.max(__RW.S.mh[id] ?? 11500, 11000); __RW.S.hp = Math.max(__RW.S.hp, Math.round(__RW.maxHP() * .8)); __RW.S.en = 100; return /Feuerodem/.test(document.querySelector('#tele').textContent || ''); }, id, { timeout: 25000, polling: 30 });
      await A.zoom(19); await A.p.evaluate(() => { __RW.S.hp = __RW.maxHP(); __RW.S.en = 100; });
      // Hook ab Bild 1: Aschedrache groß (Sprite m_aschedrache) + Spieltext „Der Drache holt tief Luft.“ (5 Wörter, BFX.aschedrache.a[0].h), Angriff läuft sofort
      await A.sag('', ''); await A.hook('/_sprites/m_aschedrache.png', 'Gebietsboss #3', 'Der Drache holt tief Luft.'); await A.warte(400);
      await A.start(); await A.kampf(900);
      await A.hook(null); await A.sag('Gebietsboss #3 · Aschedrache', 'Feuerodem ist ein Zauber. Jetzt: Unterbrechen!'); await A.warte(500);
      // Störschlag: Erfolgschance im Spiel 70 % für diese Figur (reactDo); Zufall fest auf ein mögliches Ergebnis (Erfolg)
      await A.p.evaluate(() => { T.rand([], .3); document.querySelector('#react [data-a=intr]').click(); });
      await A.p.waitForFunction(() => __rwMeld.some(t => /Unterbrochen/.test(t)), null, { timeout: 6000, polling: 30 });
      await A.sag(null, 'Unterbrochen. Kein Feuer diesmal.'); await A.kampf(1600);
      await A.pause();
      // Schnitt: Leben des Drachen knapp über 75 % setzen und weiter schießen, bis Phase 1 die Flugphase auslöst
      await A.p.evaluate(id => { __RW.S.mh[id] = 9030; __RW.S.hp = Math.max(__RW.S.hp, Math.round(__RW.maxHP() * .8)); __RW.S.en = 100; }, id);
      await A.schlag(); await A.sag(null, 'Er wird schwächer …'); await A.start();
      const bis = Date.now() + 6000; while (Date.now() < bis && !await A.p.evaluate(() => __rwMeld.some(t => /steigt auf/.test(t)))) { await A.schlag(); await A.warte(120); }
      if (!await A.p.evaluate(() => __rwMeld.some(t => /steigt auf/.test(t)))) throw new Error('keine Flugphase');
      await A.sag(null, 'Er steigt auf. Nur Fernkampf trifft ihn jetzt.'); await A.kampf(2400);
      await A.pause();
      // Wartezeit bis zum Schwanzschlag herausschneiden, Leben hochhalten
      await A.p.waitForFunction(() => { __RW.S.hp = Math.max(__RW.S.hp, Math.round(__RW.maxHP() * .8)); __RW.S.en = 100; return /Schwanzschlag/.test(document.querySelector('#tele').textContent || ''); }, null, { timeout: 25000, polling: 30 });
      await A.schlag();
      await A.sag(null, 'Schwanzschlag ist Wucht. Jetzt: Abwehr!'); await A.warte(300); await A.start(); await A.warte(900);
      await A.p.evaluate(() => document.querySelector('#react [data-a=guard]').click());
      await A.p.waitForFunction(() => __rwMeld.some(t => /Abgewehrt/.test(t)), null, { timeout: 8000, polling: 30 });
      await A.sag(null, 'Abgewehrt. Der Kampf geht weiter.'); await A.kampf(1600);
      await A.sag(null, 'Fünf Gebietsbosse, jeder mit eigener Mechanik.'); await A.kampf(2200);
    } },
  // 058 Gebietsboss #4: Urmammut (MOBS.urmammut tier 'area', hab 'g', ab 'bruell'; BFX.urmammut: Ansturm und zweiter Angriff, beide Wucht → Abwehr;
  // bossTick: Phase ↑ → „Das Urmammut wird wütender“, cfg.iv[ph] kürzer = greift öfter an). Kurzfassung nach Wochenauswertung 21.12.2026:
  // 10–12 s, Auflösung (Abgewehrt) vor Sekunde 2, Hook ≤ 6 Wörter. Aufnahme aus dem Live-Stand: RW_REELS_STAND=origin/main.
  // Neuaufnahme 28.12.2026 (Vorgabe Hauptsitzung, Wahrheitsregel): KEIN Spielwert wird gesetzt oder verändert – kein Leben/Restleben des Mammuts,
  // keine Lebenspunkte/Energie der Figur, kein Zufall. Nur echte Spielaktionen über die Knöpfe des Spiels (Zuschlagen, Abwehr, Bollwerk,
  // Heilige Hand, Heiltrank). Schnitte überspringen nur echte Spielzeit; der Kampf läuft ununterbrochen weiter, die Anzeigen nach dem Schnitt
  // zeigen die tatsächlich erspielten Werte. Einzige Vorbereitung: Testmodus-Spielstand (seed) und Startposition neben dem Mammut (Testmodus).
  mammut: { id: '058', datei: '058_reel_gebietsboss_urmammut.mp4', vorschau: 0.5, kicker: 'Gebietsboss #4', folge: 'Folge für<br>Teil 5', weiter: 'Ein Gebietsboss<br>fehlt noch.',
    seed: { lv: 45, cls: 'krieger', path: 'ritter', tier: 2, xp: 0, cu: 300, test: true, hp: 9999, en: 100, inv: { trank: 3 } },
    async lauf(A) {
      const id = await A.p.evaluate(() => { const R = __RW; let a = T.area(), e = a.find(x => x.type === 'urmammut');
        for (let k = 1; !e && k < 40; k++) { R.setPos(R.P.lat + 0.02 * k, R.P.lon, 5); a = R.areaEnts(); e = a.find(x => x.type === 'urmammut'); }
        if (!e) return null;
        R.setPos(e.lat - 0.00013, e.lon + 0.00006, 5); R.refreshWorld(); R.select(e.id); return e.id; });
      if (!id) throw new Error('kein Urmammut gefunden');
      await A.zoom(19);
      // Spielzug wie ein Spieler: nur Klicks auf Spielknöpfe. Bollwerk sobald frei, Heilige Hand < 45 % Leben, Heiltrank < 55 %, Abwehr bei Wucht-Ankündigung (wenn abwehr=true), sonst zuschlagen.
      const zug = abwehr => A.p.evaluate(([id, abwehr]) => { const R = __RW, mx = R.maxHP(), q = s => document.querySelector(s);
        // Fähigkeit nur klicken, wenn sie im Spiel bereit ist (Abklingzeit S.scd, Energie) – sonst kämen Spielmeldungen „Abklingzeit“ ins Bild
        const sk = n => { const C = R.effClass(), i = (C.sk || []).findIndex(x => x.id === n), x = (C.sk || [])[i]; if (i < 0 || Date.now() < (R.S.scd[n] || 0) || R.S.en < R.enc(x.en)) return null;
          return [...document.querySelectorAll('[data-a=skill][data-i="' + i + '"]')].find(b => b.offsetParent) || document.querySelector('[data-a=skill][data-i="' + i + '"]'); };
        const klick = b => { if (b && !b.disabled) { b.click(); return true; } return false; };
        const trank = () => [...document.querySelectorAll('[data-a=potion]')].find(b => b.offsetParent && !b.classList.contains('off')) || null;
        const tele = q('#tele').textContent || '', o = R.ents.get(id), m = o ? R.mobOf(o.e) : null;
        if (abwehr && /Wucht/.test(tele) && !window.__rwAbw) { window.__rwAbw = 1; q('#react [data-a=guard]').click(); }
        if (!/Wucht/.test(tele)) window.__rwAbw = 0;
        if (R.S.hp < mx * .45 && klick(sk('heilhand'))) {}
        else if (R.S.hp < mx * .55) klick(trank());
        if (!(R.S.shield > 0)) klick(sk('bollwerk'));
        const b = q('#cAct'); if (b && !b.disabled && b.dataset.a === 'shoot') b.click();
        return { mh: R.S.mh[id] ?? (m && m.hp), max: m && m.hp, hp: Math.round(R.S.hp), mx, tele, ohn: R.S.hp <= 0 || !o }; }, [id, abwehr]);
      const log = z => { if (process.env.RW_REELS_DEBUG) console.log('  [058]', JSON.stringify(z)); };
      // Vorlauf (nicht im Video): Kampf beginnen, bis die erste Ankündigung „Ansturm“ erscheint (BFX: erster Angriff 9 s nach Kampfbeginn)
      let z, bis = Date.now() + 30000;
      do { z = await zug(false); log(z); if (/Ansturm/.test(z.tele)) break; await A.warte(120); } while (Date.now() < bis);
      if (!/Ansturm/.test(z.tele)) throw new Error('keine Ankündigung Ansturm');
      // Hook ab Bild 1: Mammut groß (Sprite m_urmammut) + Spieltext „Das Urmammut senkt die Stoßzähne.“ (5 Wörter, BFX.urmammut.a[0].h); Aufnahme kurz vor dem Einschlag (Ankündigung 3,4 s)
      await A.sag('', ''); await A.hook('/_sprites/m_urmammut.png', 'Gebietsboss #4', 'Das Urmammut senkt die Stoßzähne.');
      bis = Date.now() + 1850; while (Date.now() < bis) { await zug(false); await A.warte(120); }
      await A.start(); bis = Date.now() + 500; while (Date.now() < bis) { await zug(false); await A.warte(120); }
      await A.hook(null); await A.sag('Gebietsboss #4 · Urmammut', 'Wucht. Jetzt: Abwehr!');
      await A.p.evaluate(() => { window.__rwAbw = 1; document.querySelector('#react [data-a=guard]').click(); });
      for (bis = Date.now() + 6000; Date.now() < bis && !await A.p.evaluate(() => __rwMeld.some(t => /Abgewehrt/.test(t)));) { await zug(false); await A.warte(60); }
      if (!await A.p.evaluate(() => __rwMeld.some(t => /Abgewehrt/.test(t)))) throw new Error('nicht abgewehrt');
      await A.sag(null, 'Abgewehrt. Nur ein Bruchteil des Schadens.'); await A.warte(700); bis = Date.now() + 800;   // Spielmeldung „Abgewehrt“ lesbar lassen (kurz nicht zuschlagen)
      while (Date.now() < bis) { await zug(true); await A.warte(120); }
      await A.pause();
      // Schnitt: nur echte Spielzeit wird übersprungen – weiterkämpfen (ohne Aufnahme), bis das Mammut knapp über 75 % Leben hat (Phase 1 bei 75 %)
      bis = Date.now() + 60000;
      do { z = await zug(true); log(z); if (z.ohn) throw new Error('Kampf vorbei (Figur ohnmächtig oder Mammut weg)'); if (z.mh / z.max <= .762) break; await A.warte(120); } while (Date.now() < bis);
      if (!(z.mh / z.max <= .762)) throw new Error('Mammut nicht angeschlagen genug');
      await A.sag(null, 'Es wird schwächer …'); await A.start();
      for (bis = Date.now() + 9000; Date.now() < bis && !await A.p.evaluate(() => __rwMeld.some(t => /wütender/.test(t)));) { z = await zug(true); if (z.ohn) break; await A.warte(120); }
      if (!await A.p.evaluate(() => __rwMeld.some(t => /wütender/.test(t)))) throw new Error('keine Wut-Phase');
      // Spielmeldung „wird wütender“ lesbar lassen: Figur schlägt 1,2 s nicht zu (echte Spielerentscheidung, kein Wert verändert; Treffer des Mammuts laufen weiter)
      await A.sag(null, 'Angeschlagen wird es wütender. Es greift öfter an.'); await A.warte(1200); bis = Date.now() + 900; while (Date.now() < bis) { await zug(true); await A.warte(120); }
      await A.sag(null, 'Fünf Gebietsbosse, jeder mit eigener Mechanik.'); bis = Date.now() + 1700; while (Date.now() < bis) { await zug(true); await A.warte(120); }
      log(await zug(true));
    } },
  // 072 Gebietsboss #5: Uralter Baumriese (MOBS.baumriese tier 'area', hab 'w', ab 'heil'; BFX.baumriese: „🌿 Wurzeln“, Zauber → ⚡ Unterbrechen,
  // sonst hängst du fest (bossResolve: myStun 3,5 s); bossTick: Phase 1 bei 75 % Leben → „🌱 Sprösslinge wachsen!“, bf.adds=3 heilen den Riesen, jeder
  // Treffer besiegt einen Spross (strike: bf0.adds--)). Aufnahme aus dem Live-Stand: RW_REELS_STAND=origin/main. Aufbau wie 058.
  // Nur echte Kämpfe (Pascal, 28.12.2026): KEIN Spielwert wird gesetzt oder verändert – kein Leben/Restleben des Riesen, keine Lebenspunkte/Energie
  // der Figur, kein Zufall (auch der Störschlag würfelt echt; daneben → erneut klicken wie ein Spieler). Nur Klicks auf Spielknöpfe. Schnitte
  // überspringen nur echte Spielzeit. Einzige Vorbereitung: Testmodus-Spielstand (seed wie 058) und Startposition neben dem Riesen (Testmodus).
  riese: { id: '072', datei: '072_reel_gebietsboss_baumriese.mp4', vorschau: 0.5, kicker: 'Gebietsboss #5', folge: 'Folge für<br>mehr', weiter: 'Fünf Gebietsbosse.<br>Alle gezeigt.',
    seed: { lv: 45, cls: 'krieger', path: 'ritter', tier: 2, xp: 0, cu: 300, test: true, hp: 9999, en: 100, inv: { trank: 3 } },
    async lauf(A) {
      const id = await A.p.evaluate(() => { const R = __RW; let a = T.area(), e = a.find(x => x.type === 'baumriese');
        for (let k = 1; !e && k < 60; k++) { R.setPos(R.P.lat + 0.02 * k, R.P.lon, 5); a = R.areaEnts(); e = a.find(x => x.type === 'baumriese'); }
        if (!e) return null;
        R.setPos(e.lat - 0.00013, e.lon + 0.00006, 5); R.refreshWorld(); R.select(e.id); return e.id; });
      if (!id) throw new Error('kein Uralter Baumriese gefunden');
      await A.zoom(19);
      // Spielzug wie 058; dazu bei Ankündigung „Wurzeln“ (Zauber) ⚡ Unterbrechen klicken, solange nicht ✅ (höchstens alle 450 ms, damit die Spielmeldung lesbar bleibt)
      const zug = intr => A.p.evaluate(([id, intr]) => { const R = __RW, mx = R.maxHP(), q = s => document.querySelector(s);
        const sk = n => { const C = R.effClass(), i = (C.sk || []).findIndex(x => x.id === n), x = (C.sk || [])[i]; if (i < 0 || Date.now() < (R.S.scd[n] || 0) || R.S.en < R.enc(x.en)) return null;
          return [...document.querySelectorAll('[data-a=skill][data-i="' + i + '"]')].find(b => b.offsetParent) || document.querySelector('[data-a=skill][data-i="' + i + '"]'); };
        const klick = b => { if (b && !b.disabled) { b.click(); return true; } return false; };
        const trank = () => [...document.querySelectorAll('[data-a=potion]')].find(b => b.offsetParent && !b.classList.contains('off')) || null;
        const tele = q('#tele').textContent || '', o = R.ents.get(id), m = o ? R.mobOf(o.e) : null;
        // ✅ im Telegraphen ist ein Bild-Emoji (nicht im Text) – Erfolg daher an der Spielmeldung erkennen, sonst käme „Du hast schon reagiert“ ins Bild
        if (!/Wurzeln/.test(tele)) window.__rwIntrOk = 0;
        else if (intr && !window.__rwIntrOk && Date.now() - (window.__rwIntrT || 0) > 450) { window.__rwIntrT = Date.now(); q('#react [data-a=intr]').click();
          if (/sitzt|schon reagiert/.test(q('#toast').textContent || '')) window.__rwIntrOk = 1; }
        if (R.S.hp < mx * .45 && klick(sk('heilhand'))) {}
        else if (R.S.hp < mx * .55) klick(trank());
        if (!(R.S.shield > 0)) klick(sk('bollwerk'));
        const b = q('#cAct'); if (b && !b.disabled && b.dataset.a === 'shoot') b.click();
        return { mh: R.S.mh[id] ?? (m && m.hp), max: m && m.hp, hp: Math.round(R.S.hp), mx, tele, ohn: R.S.hp <= 0 || !o }; }, [id, intr]);
      const log = z => { if (process.env.RW_REELS_DEBUG) console.log('  [072]', JSON.stringify(z)); };
      // Vorlauf (nicht im Video): Kampf beginnen, bis die erste Ankündigung „Wurzeln“ erscheint (erster Spezialangriff 9 s nach Kampfbeginn)
      let z, bis = Date.now() + 30000;
      do { z = await zug(false); log(z); if (/Wurzeln/.test(z.tele)) break; await A.warte(120); } while (Date.now() < bis);
      if (!/Wurzeln/.test(z.tele)) throw new Error('keine Ankündigung Wurzeln');
      // Hook ab Bild 1: Riese groß (Sprite m_baumriese) + Spieltext „Wurzeln brechen aus dem Boden.“ (5 Wörter, BFX.baumriese.a[0].h)
      await A.sag('', ''); await A.hook('/_sprites/m_baumriese.png', 'Gebietsboss #5', 'Wurzeln brechen aus dem Boden.');
      bis = Date.now() + 1500; while (Date.now() < bis) { await zug(false); await A.warte(120); }
      await A.start(); bis = Date.now() + 500; while (Date.now() < bis) { await zug(false); await A.warte(120); }
      await A.hook(null); await A.sag('Gebietsboss #5 · Uralter Baumriese', 'Zauber. Jetzt: Unterbrechen!');
      for (bis = Date.now() + 6000; Date.now() < bis && !await A.p.evaluate(() => __rwMeld.some(t => /Unterbrochen!|festhängst|hängst in den Wurzeln/.test(t)));) { await zug(true); await A.warte(60); }
      if (!await A.p.evaluate(() => __rwMeld.some(t => /Unterbrochen!/.test(t)))) throw new Error('nicht unterbrochen – neu aufnehmen');
      await A.sag(null, 'Unterbrochen. Die Wurzeln bleiben im Boden.'); await A.warte(700); bis = Date.now() + 800;   // Spielmeldung lesbar lassen
      while (Date.now() < bis) { await zug(true); await A.warte(120); }
      await A.pause();
      // Schnitt: nur echte Spielzeit wird übersprungen – weiterkämpfen (ohne Aufnahme), bis der Riese knapp über 75 % Leben hat (Phase 1 bei 75 %)
      bis = Date.now() + 90000;
      do { z = await zug(true); log(z); if (z.ohn) throw new Error('Kampf vorbei (Figur ohnmächtig oder Riese weg)'); if (z.mh / z.max <= .762) break; await A.warte(120); } while (Date.now() < bis);
      if (!(z.mh / z.max <= .762)) throw new Error('Riese nicht angeschlagen genug');
      await A.sag(null, 'Er wird schwächer …'); await A.start();
      for (bis = Date.now() + 9000; Date.now() < bis && !await A.p.evaluate(() => __rwMeld.some(t => /Sprösslinge wachsen/.test(t)));) { z = await zug(true); if (z.ohn) break; await A.warte(120); }
      if (!await A.p.evaluate(() => __rwMeld.some(t => /Sprösslinge wachsen/.test(t)))) throw new Error('keine Sprösslinge');
      // Spielmeldung lesbar lassen: Figur schlägt 1,2 s nicht zu (echte Spielerentscheidung, kein Wert verändert)
      await A.sag(null, 'Sprösslinge heilen ihn. Erst sie besiegen!'); await A.warte(1200);
      for (bis = Date.now() + 3500; Date.now() < bis && !await A.p.evaluate(() => __rwMeld.some(t => /Spross besiegt \(0/.test(t)));) { await zug(true); await A.warte(120); }
      await A.sag(null, 'Fünf Gebietsbosse, jeder mit eigener Mechanik.'); bis = Date.now() + 1700; while (Date.now() < bis) { await zug(true); await A.warte(120); }
      log(await zug(true));
    } },
  // 011 Kreatur der Woche #1: Waldigel (MOBS.igel: friedlich, ab 'dorn', hab 'wg', Beute Fell 40 %)
  igel: { id: '011', datei: '011_reel_kreatur_waldigel.mp4', vorschau: 1.2, kicker: 'Kreatur der Woche #1', folge: 'Folge für<br>Kreatur #2', weiter: 'Jede Woche eine neue<br>Kreatur aus Ruin Walk.',
    seed: { lv: 2, cls: 'wanderer', xp: 0, cu: 40, test: true, hp: 60, en: 100, inv: {} },
    async lauf(A) {
      const ok = await A.p.evaluate(() => { const R = __RW; const id = T.place('igel'); if (!id) return false; const e = R.sel; R.setPos(e.lat - 0.00012, e.lon + 0.00004, 5); R.refreshWorld(); R.S.hp = R.maxHP(); R.select(id);
        T.rand([], .3); return true; });   // Zufall fest: kein kritischer Treffer, Fell fällt (40 %-Chance, echtes mögliches Ergebnis)
      if (!ok) throw new Error('kein Waldigel gefunden');
      // Hook ab Bild 1 (9.12.2026): Waldigel groß (Sprite m_igel) + „Der Waldigel sticht zurück.“ (4 Wörter), dazu sofort der erste Schuss
      await A.zoom(19); await A.sag('', ''); await A.hook('/_sprites/m_igel.png', 'Kreatur der Woche #1', 'Der Waldigel sticht zurück.'); await A.warte(500);
      await A.start(); await A.schlag(); await A.warte(1700);
      await A.hook(null); await A.sag('Kreatur der Woche #1', 'Klein, friedlich, stachelig.'); await A.warte(900);
      await A.p.evaluate(() => document.querySelector('#card [data-a=info]').click());   // Details im Kampf einblenden (ⓘ)
      await A.sag(null, 'Dornen: Jeder Treffer sticht zurück.'); await A.warte(2900);
      await A.sag(null, 'Lebt im Wald und auf Wiese und Feld.'); await A.warte(2500);
      await A.schlag(); await A.sag(null, 'Beute: mit etwas Glück ein Fell.'); await A.warte(2100);
    } },
  // 040 Kreatur der Woche #2: Goblin (MOBS.goblin: aggressiv, ab 'dieb', hab 'fr', Beute Fell 67 %, Eisenerz 20 %; monsterHit: Diebstahl 35 %, ca. 6 % der Münzen, dann Flucht)
  goblin: { id: '040', datei: '040_reel_kreatur_goblin.mp4', vorschau: 0.5, kicker: 'Kreatur der Woche #2', folge: 'Folge für<br>Kreatur #3', weiter: 'Jede Woche eine neue<br>Kreatur aus Ruin Walk.',
    seed: { lv: 3, cls: 'wanderer', xp: 0, cu: 2500, test: true, hp: 80, en: 100, inv: {} },
    async lauf(A) {
      const ok = await A.p.evaluate(() => { const R = __RW; const id = T.place('goblin'); if (!id) return false; const e = R.sel; R.setPos(e.lat - 0.00010, e.lon + 0.00004, 5); R.refreshWorld(); R.S.hp = R.maxHP(); R.select(id);
        T.rand([], .99); return true; });   // erst kein Diebstahl, kein kritischer Treffer (echtes mögliches Ergebnis)
      if (!ok) throw new Error('kein Goblin gefunden');
      // Hook ab Bild 1: Goblin groß (Sprite m_goblin) + „Der Goblin klaut deine Münzen.“ (5 Wörter), dazu sofort der erste Schuss
      await A.zoom(19); await A.sag('', ''); await A.hook('/_sprites/m_goblin.png', 'Kreatur der Woche #2', 'Der Goblin klaut deine Münzen.'); await A.warte(500);
      await A.start(); await A.schlag(); await A.warte(900); await A.schlag(); await A.warte(500);
      await A.hook(null); await A.sag('Kreatur der Woche #2', 'Klein, grün und auf Münzen aus.'); await A.warte(1200);
      await A.p.evaluate(() => document.querySelector('#card [data-a=info]').click());   // Details im Kampf einblenden (ⓘ)
      await A.sag(null, 'Lebt zwischen Fels und Ruinen.'); await A.warte(2300);
      await A.sag(null, 'Beute: Fell, mit Glück Eisenerz.'); await A.warte(2000);
      // Diebstahl (35 % je Treffer im Spiel): Zufall fest auf ein mögliches Ergebnis (Diebstahl)
      await A.p.evaluate(() => { window.__rwMeld.length = 0; T.rand([], .3); });
      await A.sag(null, 'Diebstahl: Er schnappt zu und flieht.');
      await A.p.waitForFunction(() => __rwMeld.some(t => /stiehlt dir/.test(t)), null, { timeout: 8000, polling: 30 });
      await A.warte(1300); await A.sag(null, 'Weg ist er. Deine Münzen auch.'); await A.warte(2000);
    } },
  // 061 Kreatur der Woche #3: Riesenkäfer (MOBS.kaefer: aggressiv, ab 'panzer', hab 'wg', Beute Käferpanzer 67 %; strike: panzer → Schaden ×0,65)
  // Aufnahme aus dem Live-Stand: RW_REELS_STAND=origin/main. Auflösung vor Sekunde 2 (Untertitel „Panzer …“ bei ca. 1 s), Hook 4 Wörter, Länge ca. 10–12 s.
  // Neuaufnahme 29.12.2026 nach der Regel „Nur echte Kämpfe“ (Pascal, 28.12.2026, 13_beitragsmix_serien.md Abschnitt 2): KEIN Spielwert wird gesetzt
  // oder verändert – kein Leben/Restleben des Käfers, keine Lebenspunkte/Energie der Figur, kein festgelegter Zufall (kein T.rand). Nur Klicks auf
  // Spielknöpfe (Zuschlagen, ⓘ). Einzige Vorbereitung: Testmodus-Spielstand (seed) und Startposition neben einem vorhandenen Käfer (T.place).
  // Der Schnitt überspringt nur echte Spielzeit (Kampf läuft ohne Aufnahme weiter). Fällt kein Käferpanzer oder endet der Kampf anders → Fehler, neu aufnehmen.
  kaefer: { id: '061', datei: '061_reel_kreatur_riesenkaefer.mp4', vorschau: 0.5, kicker: 'Kreatur der Woche #3', folge: 'Folge für<br>Kreatur #4', weiter: 'Jede Woche eine neue<br>Kreatur aus Ruin Walk.',
    seed: { lv: 3, cls: 'wanderer', xp: 0, cu: 40, test: true, hp: 80, en: 100, inv: {} },
    async lauf(A) {
      const id = await A.p.evaluate(() => { const R = __RW; const id = T.place('kaefer'); if (!id) return null; const e = R.sel; R.setPos(e.lat - 0.00010, e.lon + 0.00004, 5); R.refreshWorld(); R.select(id); return id; });
      if (!id) throw new Error('kein Riesenkäfer gefunden');
      const lage = () => A.p.evaluate(id => { const R = __RW, o = R.ents.get(id), m = o ? R.mobOf(o.e) : null;
        return { mh: R.S.mh[id] ?? (m && m.hp), max: m && m.hp, hp: Math.round(R.S.hp), mx: R.maxHP(), weg: !!R.S.cd[id] || !o, ohn: R.S.hp <= 0 }; }, id);
      const log = z => { if (process.env.RW_REELS_DEBUG) console.log('  [061]', JSON.stringify(z)); };
      log(await lage());
      // Hook ab Bild 1: Käfer groß (Sprite m_kaefer) + „Der Käfer trägt Panzer.“ (4 Wörter), dazu sofort der erste Schuss
      await A.zoom(19); await A.sag('', ''); await A.hook('/_sprites/m_kaefer.png', 'Kreatur der Woche #3', 'Der Käfer trägt Panzer.'); await A.warte(500);
      await A.start(); await A.schlag(); await A.warte(900);
      await A.hook(null); await A.sag('Kreatur der Woche #3', 'Panzer: Er nimmt weniger Schaden.'); await A.kampf(1700);
      await A.p.evaluate(() => document.querySelector('#card [data-a=info]').click());   // Details im Kampf einblenden (ⓘ)
      await A.sag(null, 'Lebt im Wald und auf Wiese und Feld.'); await A.kampf(2900);
      await A.pause();
      // Schnitt: nur echte Spielzeit wird übersprungen – weiterkämpfen (ohne Aufnahme), bis der Käfer höchstens noch ein Drittel Leben hat
      let z = await lage(), bis = Date.now() + 60000; log(z);
      while (Date.now() < bis && !z.weg && !z.ohn && z.mh / z.max > .34) { await A.schlag(); await A.warte(120); z = await lage(); }
      log(z);
      if (z.weg || z.ohn || !(z.mh / z.max <= .34)) throw new Error('Schnittpunkt nicht sauber erreicht: ' + JSON.stringify(z));
      await A.p.evaluate(() => { window.__rwMeld.length = 0; });   // nur die Mitschrift leeren (Spiel unverändert)
      await A.sag(null, 'Beute: oft ein Käferpanzer.'); await A.start();
      bis = Date.now() + 8000; while (Date.now() < bis && !(await lage()).weg) { await A.schlag(); await A.warte(120); }
      z = await lage(); log(z);
      if (!z.weg || z.ohn) throw new Error('Riesenkäfer nicht besiegt');
      const meld = await A.p.evaluate(() => __rwMeld.slice()); log(meld);
      if (!meld.some(t => /Riesenkäfer besiegt/.test(t) && /Käferpanzer/.test(t))) throw new Error('kein Käferpanzer gefallen – neu aufnehmen');
      await A.warte(2600);
    } },
  // 076 Kreatur der Woche #4: Blutegel (MOBS.blutegel: aggressiv, ab 'saug', hab 's', Beute Schuppenhaut 40 %; monsterHit: saug → heilt sich um die Hälfte des Treffers, Meldung „🩸 saugt N“)
  // Aufnahme aus dem Live-Stand: RW_REELS_STAND=origin/main. Regel „Nur echte Kämpfe“ (Pascal, 28.12.2026): KEIN Spielwert wird gesetzt oder verändert –
  // kein Leben des Egels, keine Lebenspunkte/Energie der Figur, kein festgelegter Zufall (kein T.rand). Nur Klicks auf Spielknöpfe (Zuschlagen, ⓘ) und Warten.
  // Einzige Vorbereitung: Testmodus-Spielstand (seed) und Startposition neben einem vorhandenen Blutegel (T.place). Schnitte überspringen nur echte Spielzeit.
  // Kein Aussaugen zu sehen, kein Sieg oder keine Schuppenhaut → Fehler, neu aufnehmen.
  egel: { id: '076', datei: '076_reel_kreatur_blutegel.mp4', vorschau: 0.5, kicker: 'Kreatur der Woche #4', folge: 'Folge für<br>Kreatur #5', weiter: 'Jede Woche eine neue<br>Kreatur aus Ruin Walk.',
    seed: { lv: 3, cls: 'wanderer', xp: 0, cu: 40, test: true, hp: 80, en: 100, inv: {} },
    async lauf(A) {
      const id = await A.p.evaluate(() => { const R = __RW; const id = T.place('blutegel'); if (!id) return null; const e = R.sel; R.setPos(e.lat - 0.00010, e.lon + 0.00004, 5); R.refreshWorld(); R.select(id); return id; });
      if (!id) throw new Error('kein Blutegel gefunden');
      const lage = () => A.p.evaluate(id => { const R = __RW, o = R.ents.get(id), m = o ? R.mobOf(o.e) : null;
        return { mh: R.S.mh[id] ?? (m && m.hp), max: m && m.hp, hp: Math.round(R.S.hp), weg: !!R.S.cd[id] || !o, ohn: R.S.hp <= 0 }; }, id);
      const log = z => { if (process.env.RW_REELS_DEBUG) console.log('  [076]', JSON.stringify(z)); };
      const saugt = () => A.p.evaluate(() => __rwMeld.some(t => /Blutegel trifft dich/.test(t) && /saugt/.test(t)));
      log(await lage());
      await A.p.evaluate(() => { window.__rwMeld.length = 0; });   // nur die Mitschrift leeren (Spiel unverändert)
      // Hook ab Bild 1: Blutegel groß (Sprite m_blutegel) + „Der Blutegel trinkt dein Blut.“ (5 Wörter), dazu sofort der erste Schuss
      await A.zoom(19); await A.sag('', ''); await A.hook('/_sprites/m_blutegel.png', 'Kreatur der Woche #4', 'Der Blutegel trinkt dein Blut.'); await A.warte(500);
      await A.start(); await A.schlag(); await A.warte(900);
      await A.hook(null); await A.sag('Kreatur der Woche #4', 'Aussaugen: Er heilt sich an dir.');
      // Warten (ohne Zuschlagen), bis der Egel trifft und saugt; dauert es länger, wird nur echte Wartezeit herausgeschnitten
      let bis = Date.now() + 2500; while (Date.now() < bis && !(await saugt())) await A.warte(40);
      if (!(await saugt())) { await A.pause(); bis = Date.now() + 20000; while (Date.now() < bis && !(await saugt())) await A.warte(30); await A.start(); }
      if (!(await saugt())) throw new Error('Blutegel hat nicht gesaugt – neu aufnehmen');
      log(await lage()); await A.warte(1900);
      await A.p.evaluate(() => document.querySelector('#card [data-a=info]').click());   // Details im Kampf einblenden (ⓘ)
      await A.sag(null, 'Lebt in Sumpf und Wasser.'); await A.warte(2300);   // nicht zuschlagen: der Egel hat nach zwei Treffern kaum noch Leben
      await A.p.evaluate(() => { window.__rwMeld.length = 0; });
      await A.sag(null, 'Beute: mit Glück Schuppenhaut.');
      bis = Date.now() + 9000; while (Date.now() < bis && !(await lage()).weg) { await A.schlag(); await A.warte(120); }
      const z = await lage(); log(z);
      if (!z.weg || z.ohn) throw new Error('Blutegel nicht besiegt');
      const meld = await A.p.evaluate(() => __rwMeld.slice()); log(meld);
      if (!meld.some(t => /Blutegel besiegt/.test(t) && /Schuppenhaut/.test(t))) throw new Error('keine Schuppenhaut gefallen – neu aufnehmen');
      await A.warte(2600);
    } },
  // 068 Aus Ast und Stein #1: Ast, Kleiner Stein, Ranke sammeln → Holzfälleraxt herstellen (RECIPES axt: stock 3, stein 2, ranke 2) → Baum fällen (NODES.baum tool 'holz', drop holz).
  // Regel „Nur echte Kämpfe/Spielaktionen“ (Pascal, 28.12.2026): KEIN Spielwert wird gesetzt – kein Inventar, keine Energie, kein Zufall (kein T.rand).
  // Nur Klicks auf Spielknöpfe (Einsammeln, Herstellen). Ortswechsel zwischen Fundorten per setPos = dasselbe wie Tippen auf die Karte im Testmodus
  // (index.html: map.on('click') → setPos bei S.test). Schnitte überspringen nur echte Spielzeit (weitere Sammelvorgänge ohne Aufnahme).
  // Spielstand: frischer Wanderer Level 1, leeres Inventar. Auflösung (Axt hergestellt) vor Sekunde 2, Hook 4 Wörter. Stand: RW_REELS_STAND=origin/main.
  ast: { id: '068', datei: '068_reel_ast_und_stein_axt.mp4', vorschau: 0.5, kicker: 'Aus Ast und Stein #1', folge: 'Folge für<br>Teil 2', weiter: 'Aus Holz und Stein<br>wird die Spitzhacke.',
    seed: { lv: 1, cls: 'wanderer', xp: 0, cu: 40, test: true, hp: 60, en: 100, inv: {} },
    async lauf(A) {
      // nächsten noch nicht gesammelten Fundort des Typs suchen und daneben stellen (wie Kartentippen im Testmodus)
      // nur Fundorte ohne aggressive Kreatur im Umkreis von 120 m (sonst unterbricht ein Angriff die Szene; Spiel unverändert)
      const geh = typ => A.p.evaluate(typ => { const R = __RW;
        const ruhig = n => { for (let ex = -1; ex <= 1; ex++) for (let ey = -1; ey <= 1; ey++) for (const o of R.cellEnts(Math.floor(n.lon / R.DLON) + ex, Math.floor(n.lat / R.DLAT) + ey)) {
          if (o.kind !== 'mob') continue; const m = R.mobOf(o); if (!m || !m.ag) continue;
          if (Math.hypot((o.lat - n.lat) * 111320, (o.lon - n.lon) * 111320 * Math.cos(n.lat * Math.PI / 180)) < 120) return false; } return true; };
        const cx0 = Math.floor(10.8978 / R.DLON), cy0 = Math.floor(48.3705 / R.DLAT);
        for (let r = 0; r < 60; r++) for (let dx = -r; dx <= r; dx++) for (let dy = -r; dy <= r; dy++) { if (Math.max(Math.abs(dx), Math.abs(dy)) !== r) continue;
          for (const e of R.cellEnts(cx0 + dx, cy0 + dy)) if (e.kind === 'node' && e.type === typ && !R.S.cd[e.id] && ruhig(e)) { R.setPos(e.lat - 0.00010, e.lon + 0.00004, 5); R.refreshWorld(); R.select(e.id); return e.id; } }
        return null; }, typ);
      const ein = () => A.p.evaluate(() => { const b = document.querySelector('#cAct'); if (b && !b.disabled && b.dataset.a === 'collect') { b.click(); return true; } return false; });
      const inv = k => A.p.evaluate(k => __RW.S.inv[k] || 0, k);
      const log = z => { if (process.env.RW_REELS_DEBUG) console.log('  [068]', JSON.stringify(z)); };
      const sammle = async (typ, soll) => { while (await inv(typ) < soll - 1) { if (!await geh(typ)) throw new Error('kein Fundort ' + typ); await A.zoom(19); await A.warte(150); if (!await ein()) throw new Error('Einsammeln nicht möglich: ' + typ); await A.warte(150); } };
      // Vorlauf (nicht im Video): echtes Sammeln, bis je Material genau ein Fund fehlt
      await sammle('stock', 3); await sammle('stein', 2); await sammle('ranke', 2); log({ stock: await inv('stock'), stein: await inv('stein'), ranke: await inv('ranke') });
      // Hook ab Bild 1: Holzfälleraxt groß (items/axt.png) + „Aus Ast wird Axt.“ (4 Wörter), sofort der erste Fund
      // alte Meldung aus dem Vorlauf ausblenden lassen (Spiel blendet nach 2,6 s aus), damit Bild 1 keine fremde Meldung zeigt
      await A.p.waitForFunction(() => !document.querySelector('#toast').classList.contains('show'), null, { timeout: 5000, polling: 50 }); await A.warte(300);
      if (!await geh('stock')) throw new Error('kein Ast'); await A.zoom(19);
      // Tafel etwas tiefer, damit die Spielmeldungen oben („+2 Stock“) sichtbar bleiben
      await A.sag('', ''); await A.hook('/items/axt.png', 'Aus Ast und Stein #1', 'Aus Ast wird Axt.'); await A.p.evaluate(() => { document.getElementById('rwH').style.top = '112px'; }); await A.warte(400);
      await A.start(); await A.warte(300); if (!await ein()) throw new Error('Ast nicht gesammelt'); await A.warte(320); await A.pause();
      if (!await geh('stein')) throw new Error('kein Stein'); await A.zoom(19); await A.warte(200);
      await A.start(); await A.warte(230); if (!await ein()) throw new Error('Stein nicht gesammelt'); await A.warte(270); await A.pause();
      if (!await geh('ranke')) throw new Error('keine Ranke'); await A.zoom(19); await A.warte(200);
      await A.start(); await A.warte(230); if (!await ein()) throw new Error('Ranke nicht gesammelt'); await A.warte(270); await A.pause();
      log({ stock: await inv('stock'), stein: await inv('stein'), ranke: await inv('ranke') });
      if (await inv('stock') < 3 || await inv('stein') < 2 || await inv('ranke') < 2) throw new Error('Material reicht nicht – neu aufnehmen');
      // Herstellen-Fenster, Rezept Holzfälleraxt, echter Klick auf „Herstellen“
      await A.hook(null); await A.sag('', '');
      await A.p.evaluate(() => { document.querySelector('#nav [data-s=craft]').click(); }); await A.warte(500);
      await A.p.evaluate(() => document.querySelector('[data-a=craft][data-id=axt]').closest('.rec').scrollIntoView({ block: 'center' })); await A.warte(300);
      await A.p.evaluate(() => { window.__rwMeld.length = 0; }); await A.start(); await A.warte(150);
      await A.p.evaluate(() => { const b = document.querySelector('[data-a=craft][data-id=axt]'); if (!b || b.disabled) throw new Error('Herstellen gesperrt'); b.click(); });
      await A.p.waitForFunction(() => (__RW.S.tools || []).some(t => t.id === 'axt'), null, { timeout: 3000, polling: 30 });   // Meldung „hergestellt“ wird sofort von „Quest geschafft“ abgelöst → echten Werkzeugbestand prüfen
      await A.sag('Aus Ast und Stein #1', 'Holzfälleraxt hergestellt.');
      await A.warte(1700); await A.pause();
      // Baum fällen mit der neuen Axt
      await A.p.evaluate(() => { const x = document.querySelector('#sheet [data-a=shx]'); if (x) x.click(); }); await A.warte(300);
      if (!await geh('baum')) throw new Error('kein Baum'); await A.zoom(19); await A.warte(300);
      await A.p.evaluate(() => { window.__rwMeld.length = 0; });
      await A.sag('Aus Ast und Stein #1', 'Mit der Axt fällst du Bäume.'); await A.start(); await A.warte(800);
      if (!await ein()) throw new Error('Baum nicht gefällt');
      await A.p.waitForFunction(() => __rwMeld.some(t => /Holz/.test(t)), null, { timeout: 3000, polling: 30 });
      await A.warte(1500);
      await A.sag(null, 'Holz brauchst du für die Spitzhacke.'); await A.warte(2500);
    } },
  // 042 Levelaufstieg #2: Bogenschütze erreicht Level 15 und wählt den Pfad Jäger (UP_LV[0]=15, UPQ[0] „Prüfung der Wege“, PATHS.jaeger.st[0] Jäger, Fähigkeit „Wolf, fass!“).
  // Aufnahme aus dem Live-Stand: RW_REELS_STAND=origin/main. Keine Erfahrungszahlen im Bild (XP-Kurve nicht öffentlich), keine dritte Stufe (nur „❓“ aus der Pfadliste).
  pfad: { id: '042', datei: '042_reel_levelaufstieg_pfad.mp4', vorschau: 0.5, kicker: 'Levelaufstieg #2', folge: 'Folge für<br>Teil 3', weiter: 'Level 30:<br>die zweite Pfadstufe.',
    seed: { lv: 14, cls: 'bogen', tier: 0, xp: 0, cu: 300, test: true, hp: 999, en: 100, inv: {} },
    async lauf(A) {
      const ok = await A.p.evaluate(() => { const R = __RW; const id = T.place('rohling'); if (!id) return false; const e = R.sel; R.setPos(e.lat - 0.00012, e.lon - 0.00004, 5); R.refreshWorld();
        // Prüfung der Wege (UPQ[0]) als erledigt vorbelegt (Spielstand, wie Level im Seed); ein Sieg fehlt bis Level 15
        const st = R.S.stats; st.kills = Math.max(st.kills || 0, 60); st.kt.rare = Math.max(st.kt.rare || 0, 4); st.walk = Math.max(st.walk || 0, 2600);
        R.S.qb = { kills: st.kills - 45, rare: st.kt.rare - 3, elite: st.kt.elite || 0, boss: (st.kt.boss || 0) + (st.kt.area || 0), walk: st.walk - 2100 };
        R.S.xp = R.xpNeed(R.S.lv) - 1; R.S.hp = R.maxHP(); R.S.en = 100; R.select(id); T.rand([], .5); return true; });
      if (!ok) throw new Error('kein Rohling gefunden');
      await A.zoom(19); await A.sag('', ''); await A.hook('/figs/bogen.png', 'Levelaufstieg #2', 'Level 15: der erste Pfad.'); await A.warte(500);
      await A.start(); await A.kampf(1200);
      const bis = Date.now() + 8000; while (Date.now() < bis && await A.p.evaluate(() => __RW.S.lv < 15)) { await A.schlag(); await A.warte(120); }
      await A.hook(null); await A.sag('Levelaufstieg #2', 'Level 15: Zeit für einen Pfad.'); await A.warte(1800);
      // Charakter und Klassenentwicklung im selben Schritt öffnen: der Charakter-Bildschirm (mit Erfahrungsanzeige) wird nicht gezeigt.
      // Im Fenster keine Untertitel über den Pfad-Karten (sonst verdeckt).
      await A.sag('', ''); await A.p.evaluate(() => { document.querySelector('#nav [data-s=char]').click(); document.querySelector('[data-a=open][data-s=up]').click(); });
      await A.warte(1600);
      await A.p.evaluate(() => document.querySelector('[data-a=uppath][data-id=scharf]').closest('.rec').scrollIntoView({ block: 'start' })); await A.warte(1700);
      await A.p.evaluate(() => document.querySelector('[data-a=uppath][data-id=jaeger]').click()); await A.warte(100);
      await A.warte(1500);   // gewählte Karte „Jäger“ hervorgehoben, ohne Untertitel (das Fenster lässt sich nicht weiter scrollen, Text würde sie verdecken)
      await A.p.evaluate(() => document.querySelector('[data-a=upok]').scrollIntoView({ block: 'center' })); await A.warte(600);
      await A.p.evaluate(() => document.querySelector('[data-a=upok]').click()); await A.warte(300);
      await A.sag('Levelaufstieg #2', 'Jäger. Neue Fähigkeit: Wolf, fass!'); await A.warte(1700);
      // Kampfkarte öffnen: die neue Fähigkeit steht im Fächer (kein Einsatz – Gegner der Gebietsstufe 1 fallen sofort)
      const id2 = await A.p.evaluate(() => { const R = __RW; const id = T.place('keiler'); if (!id) return null; const e = R.sel; R.setPos(e.lat - 0.00012, e.lon - 0.00004, 5); R.refreshWorld(); R.S.en = 100; R.select(id); return id; });
      if (!id2) throw new Error('kein Wildkeiler gefunden');
      await A.zoom(19); await A.sag(null, 'Ab jetzt im Kampf: Wolf, fass!'); await A.warte(2000);
    } },
  // 052 Levelaufstieg #3: Jäger erreicht Level 30 und steigt zum Bestienmeister auf (UP_LV[1]=30, UPQ[1] „Prüfung der Meister“, PATHS.jaeger.st[1] Bestienmeister, Fähigkeit „Rudelangriff“ 4 Treffer).
  // Kurzfassung nach Wochenauswertung 21.12.2026: 10–12 s, Auflösung (Levelaufstieg) vor Sekunde 2, Hook ≤ 4 Wörter. Aufnahme aus dem Live-Stand: RW_REELS_STAND=origin/main.
  // Keine Erfahrungszahlen im Bild, keine dritte Stufe (Fenster „Klassenentwicklung“ zeigt bei Stufe 1 nur die nächste Stufe).
  meister: { id: '052', datei: '052_reel_levelaufstieg_meister.mp4', vorschau: 0.5, kicker: 'Levelaufstieg #3', folge: 'Folge für<br>Teil 4', weiter: 'Nächster Pfad,<br>neuer Aufstieg.',
    seed: { lv: 29, cls: 'bogen', path: 'jaeger', tier: 1, xp: 0, cu: 300, test: true, hp: 999, en: 100, inv: {} },
    async lauf(A) {
      const ok = await A.p.evaluate(() => { const R = __RW; const id = T.place('rohling'); if (!id) return false; const e = R.sel; R.setPos(e.lat - 0.00012, e.lon - 0.00004, 5); R.refreshWorld();
        // Prüfung der Meister (UPQ[1]) als erledigt vorbelegt (Spielstand, wie Level im Seed); ein Sieg fehlt bis Level 30
        const st = R.S.stats; st.kills = Math.max(st.kills || 0, 220); st.kt.elite = Math.max(st.kt.elite || 0, 5); st.walk = Math.max(st.walk || 0, 9000);
        R.S.qb = { kills: st.kills - 120, rare: st.kt.rare || 0, elite: st.kt.elite - 4, boss: (st.kt.boss || 0) + (st.kt.area || 0), walk: st.walk - 5600 };
        R.S.xp = R.xpNeed(R.S.lv) - 1; R.S.hp = R.maxHP(); R.S.en = 100; R.select(id); T.rand([], .5); return true; });
      if (!ok) throw new Error('kein Rohling gefunden');
      await A.zoom(19); await A.sag('', ''); await A.hook('/figs/bestienmeister.png', 'Levelaufstieg #3', 'Level 30: Bestienmeister.'); await A.p.evaluate(() => { document.querySelector('#rwH .ht').style.fontSize = '24px'; }); await A.warte(500);   // langes Wort: etwas kleiner, sonst stößt es an den Rahmen
      await A.start(); await A.schlag(); await A.warte(150);
      const bis = Date.now() + 6000; while (Date.now() < bis && await A.p.evaluate(() => __RW.S.lv < 30)) { await A.schlag(); await A.warte(100); }
      if (await A.p.evaluate(() => __RW.S.lv < 30)) throw new Error('Level 30 nicht erreicht');
      await A.warte(700); await A.hook(null); await A.sag('Levelaufstieg #3', 'Level 30: die zweite Pfadstufe.'); await A.warte(900);
      await A.sag('', ''); await A.p.evaluate(() => { document.querySelector('#nav [data-s=char]').click(); document.querySelector('[data-a=open][data-s=up]').click(); });
      await A.warte(1500);
      await A.p.evaluate(() => document.querySelector('[data-a=upok]').scrollIntoView({ block: 'center' })); await A.warte(500);
      await A.p.evaluate(() => { window.__rwMeld.length = 0; document.querySelector('[data-a=upok]').click(); });
      await A.p.waitForFunction(() => __rwMeld.some(t => /Bestienmeister/.test(t)), null, { timeout: 4000, polling: 30 });
      await A.sag('Levelaufstieg #3', 'Bestienmeister. Neu: Rudelangriff.'); await A.warte(1700);
      // Rudelangriff einsetzen; Gegner mit echtem hohem Leben (Boss Waldtyrann, MOBS.waldtyrann), Leben nicht verändert, damit er den Angriff übersteht
      const ok2 = await A.p.evaluate(() => { const R = __RW; const id = T.place('waldtyrann'); if (!id) return false; const e = R.sel; R.setPos(e.lat - 0.00012, e.lon - 0.00004, 5); R.refreshWorld(); R.S.en = 100; R.S.hp = R.maxHP(); R.select(id); return true; });
      if (!ok2) throw new Error('kein Waldtyrann gefunden');
      await A.zoom(19); await A.sag(null, 'Rudelangriff: Dein Rudel greift mit an.'); await A.warte(300);
      await A.p.evaluate(() => { const i = __RW.effClass().sk.findIndex(x => x.id === 'rudel'); const b = document.querySelector('#card .skrow .sk[data-i="' + i + '"]'); if (!b) throw new Error('Rudelangriff-Knopf fehlt'); b.click(); });
      await A.warte(2600);
    } },
  // 012 Levelaufstieg #1: Wanderer erreicht Level 5 und wählt eine Klasse (CLASS_LV = 5, PICK, CLASSES.bogen)
  level: { id: '012', datei: '012_reel_levelaufstieg_klasse.mp4', vorschau: 6.5, kicker: 'Levelaufstieg #1', folge: 'Folge für<br>Teil 2', weiter: 'Level 15:<br>die erste Pfadstufe.',
    seed: { lv: 4, cls: 'wanderer', xp: 155, cu: 60, test: true, hp: 90, en: 100, inv: {} },
    async lauf(A) {
      const ok = await A.p.evaluate(() => { const R = __RW; const id = T.place('rohling'); if (!id) return false; const e = R.sel; R.setPos(e.lat - 0.00012, e.lon - 0.00004, 5); R.refreshWorld(); R.S.hp = R.maxHP(); R.select(id); T.rand([], .5); return true; });
      if (!ok) throw new Error('kein Rohling gefunden');
      // Hook ab Bild 1 (10.12.2026): Wanderer groß (figs/wanderer.png) + „Ein Sieg bis zur Klassenwahl.“ (5 Wörter; Rohling xp:8 > fehlende 5), dazu sofort Schüsse
      await A.zoom(19); await A.sag('', ''); await A.hook('/figs/wanderer.png', 'Levelaufstieg #1', 'Ein Sieg bis zur Klassenwahl.'); await A.warte(500);
      await A.start(); await A.kampf(1500);
      const bis = Date.now() + 8000; while (Date.now() < bis && await A.p.evaluate(() => __RW.S.lv < 5)) { await A.schlag(); await A.warte(120); }
      await A.hook(null); await A.sag('Levelaufstieg #1', 'Level 5: Zeit für eine Klasse.'); await A.warte(2000);
      await A.p.evaluate(() => document.querySelector('#nav [data-s=char]').click()); await A.sag(null, 'Vier Grundklassen stehen zur Wahl.'); await A.warte(1300);
      // Fenster öffnen und sofort (gleicher Auswertungsschritt) den Hinweis „… Klassenwechsel kommen später“ (index.html, openSheet class) aus dem Bild scrollen – keine Ankündigung im Reel
      await A.p.evaluate(() => { document.querySelector('[data-a=open][data-s=class]').click();
        const p = [...document.querySelectorAll('p')].find(x => /kommen später/.test(x.textContent)); if (!p) return;
        let s = p.parentElement; while (s && !(s.scrollHeight > s.clientHeight && /(auto|scroll)/.test(getComputedStyle(s).overflowY))) s = s.parentElement;
        if (s) s.scrollTop += p.getBoundingClientRect().bottom - s.getBoundingClientRect().top + 4; });
      await A.warte(1500);
      await A.p.evaluate(() => [...document.querySelectorAll('[data-a=clspick]')].find(x => x.dataset.id === 'bogen').click()); await A.sag('', ''); await A.warte(500);   // Ebene aus, damit der Knopf „Als Bogenschütze entscheiden“ frei bleibt
      await A.p.evaluate(() => { const b = document.querySelector('[data-a=clsok]'); b.scrollIntoView({ block: 'center' }); }); await A.warte(900);
      await A.p.evaluate(() => document.querySelector('[data-a=clsok]').click()); await A.warte(500);
      await A.sag('Levelaufstieg #1', 'Bogenschütze. Neue Waffe, neuer Weg.'); await A.warte(2400);
    } },
};

(async () => {
  const wahl = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(SZENEN);
  const { srv, url } = await H.serve(); const browser = await H.launch();
  try {
    for (const k of wahl) { const s = SZENEN[k]; if (!s) throw new Error('unbekannte Szene ' + k);
      const r = await aufnahme(browser, url, s.seed, A => s.lauf(A)); const ende = await schluss(browser, s); schnitt(r, ende, s); }
  } finally { await browser.close(); srv.close(); }
  if (!process.env.RW_REELS_BEHALTEN) fs.rmSync(TMP, { recursive: true, force: true }); else console.log('Zwischendateien: ' + TMP);
})().catch(e => { console.error(e); process.exit(1); });
