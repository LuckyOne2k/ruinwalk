/* Quest-Grundlage (Paket 1b): Quest-IDs, Belohnungsgleichheit, Ketten, gemeinsame Auswertung
   Paket 3c: Tages-/Wochenquests vom Server (quest_state, quest_aktivieren, quest_complete) gegen die Attrappe tests/fake_supabase.js */
const fake=require('../fake_supabase');
const PW='Gut#Pass1',SID='c0000000-0000-4000-8000-0000000000c1',DAY='2026-12-08',WEEK='2026-12-07';
const RJ='tg:jagd|d:'+DAY,RH='tg:holz|d:'+DAY,RW='wo:wanderung|w:'+WEEK;
const tap=(a,d)=>`(()=>{const b=document.createElement('button');b.dataset.a=${JSON.stringify(a)};Object.assign(b.dataset,${JSON.stringify(d||{})});document.body.appendChild(b);b.click();b.remove();})()`;
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const until=async(f,what,ms=15000)=>{const t=Date.now();let v;while(Date.now()-t<ms){v=await f();if(v)return v;await sleep(100);}throw new Error('Zeit überschritten: '+what);};
const SYT={MIN:1500,FAST:300,GAP:400,BOOT:0,BACK0:700,BACKMAX:2500},QST={BOOT:200,AFTER:400,IVL:600000,OFF:800,MIN:300,STOP:600000};
const CONF=()=>({level:12,zaehler:{kills:3,walk:0,'col.holz':0,'kt.elite':0}});
const qcalls=(st,from=0)=>st.calls.slice(from).filter(c=>/quest_/.test(c.path)).map(c=>c.m+' '+c.path.split('/').pop());
/* Cloud-Charakter (Level 12 → Stufe 2) spielen; o.conf: bestätigte Werte (null = noch keine), o.data: Serverstand, o.st: vorhandene Attrappe (zweites Gerät) */
async function mkq(T,o={}){
  const st=o.st||fake();let u=st.users.find(x=>x.email==='anna@test.de');
  if(!u){u=st.addUser('anna@test.de',PW,'Anna_1');
    st.chars.push({id:SID,account:u.id,slot:1,name:'Wolke',data:Object.assign({lv:12,xp:0,cu:1000,cls:'jaeger',name:'Wolke',inv:{holz:1},stats:{kills:3,walk:0,col:{holz:0},kt:{elite:0}},tools:[],cid:SID},o.data),cls:'jaeger',level:12,version:3});
    if(o.conf!==null)st.qc(SID).conf=o.conf||CONF();}
  if(o.more)o.more(st,u);
  const p=await T.page({lv:7,cls:'krieger',inv:{holz:3},name:'Held'},undefined,undefined,async pg=>{await st.install(pg);if(o.pre)await o.pre(pg);});
  await p.addInitScript(([a,b])=>{window.__RW_SYT=a;window.__RW_QST=b;},[SYT,Object.assign({},QST,o.q)]);
  await p.evaluate(tap('acct'));await p.fill('#ac_email','anna@test.de');await p.fill('#ac_pw',PW);await p.evaluate(tap('aclog'));
  await p.waitForFunction(()=>document.querySelector('#acct').innerText.includes('Spielen')&&!document.querySelector('#acct').innerText.includes('Lade Cloud'));
  await Promise.all([p.waitForNavigation(),p.evaluate(tap('accplay',{id:SID}))]);await p.waitForFunction(()=>window.__RW&&window.__RW.S);
  return {p,st,u};}
const qsOk=p=>until(()=>p.evaluate(()=>__RW.QS.st==='ok'&&!__RW.QS.busy&&!!__RW.QS.d),'Quests geladen');
const state=p=>p.evaluate(()=>({cu:__RW.S.cu,xp:__RW.S.xp,lv:__RW.S.lv,trank:__RW.S.inv.trank||0,rune0:__RW.S.inv.rune0||0,qrid:__RW.S.qrid}));
const srv=st=>st.chars.find(c=>c.id===SID);
const sheet=async p=>{await p.evaluate(()=>{__RW.openSheet('quests');});return p.evaluate(()=>document.querySelector('#shB').innerText);};
const toastTxt=p=>p.evaluate(()=>document.querySelector('#toast').textContent);
const open=async(T,seed)=>{const p=await T.page(seed);await p.evaluate(()=>{});return p;};
const ST=(o={})=>({col:{},nodes:{},kills:0,crafted:{},kt:{normal:0,rare:0,elite:0,boss:0,area:0},walk:0,night:0,faints:0,...o});
module.exports={
 'Quest-IDs: unbekannte bleiben erhalten, ungültige und doppelte fallen weg, Obergrenze 1000':async(T,eq)=>{
  const p=await open(T,{lv:3});
  const r=await p.evaluate(()=>{const R=__RW,san=o=>{const x=R.sanitize(Object.assign(R.def(),o));return [x.qdone,x.qready];};
    return {mix:san({qdone:['q1','st1:k2:q1','q1',5,null,'',' q2','Q3','a'.repeat(81),{id:'q2'}],qready:['q2','st1:k2:q1','st1:k2:q2']}),
      kaputt:san({qdone:'q1',qready:{}}),viele:san({qdone:Array.from({length:1200},(_,i)=>'x'+i)})[0].length,
      bisher:(()=>{const x=R.sanitize(Object.assign(R.def(),{qdone:['q1','q2'],qready:['q3']}));return R.syncHash(x)===R.syncHash(R.sanitize(JSON.parse(JSON.stringify(x))));})()};});
  eq(r,{mix:[['q1','st1:k2:q1'],['q2','st1:k2:q2']],kaputt:[[],[]],viele:1000,bisher:true});await p.context().close();},
 'Unbekannte Quest-IDs überstehen Laden und Speichern; Abzeichen zählt nur bekannte, abholbereite Quests':async(T,eq)=>{
  const p=await open(T,{lv:3,qdone:['q1','st9:neu'],qready:['st9:bereit'],stats:ST({col:{stock:3,stein:2,ranke:2},crafted:{axt:1}})});
  const r=await p.evaluate(()=>{const R=__RW;R.save();R.hud();const raw=JSON.parse(localStorage.getItem('ruinwalk_v1'));
    const b1=document.querySelector('#qb').textContent;R.S.qready.push('q2');R.hud();
    return {d:raw.qdone,rd:raw.qready,b1,b2:document.querySelector('#qb').textContent,known:R.readyQuests().map(q=>q.id)};});
  eq(r,{d:['q1','st9:neu'],rd:['st9:bereit'],b1:'0',b2:'1',known:['q2']});eq(p.errors,[]);await p.context().close();},
 'Belohnungen q1–q4: giveReward wirkt exakt wie die bisherigen Funktionen, Texte unverändert':async(T,eq)=>{
  const p=await open(T,{lv:1,xp:35,cu:7,inv:{trank:1}});
  const r=await p.evaluate(()=>{const R=__RW,base=JSON.stringify(R.S);
    const alt={q1:()=>{R.addXP(10);R.earn(30);},q2:()=>{R.add('trank',2);R.earn(50);},q3:()=>{R.addXP(20);R.earn(80);},q4:()=>{R.addXP(30);R.earn(150);}};
    const altTxt={q1:'10 XP · :i_kupfer:30',q2:'2 Heiltränke · :i_kupfer:50',q3:'20 XP · :i_kupfer:80',q4:'30 XP · :i_silber:1 :i_kupfer:50'};
    const snap=()=>{const o=JSON.parse(JSON.stringify(R.S));delete o.last;return JSON.stringify(o);};
    const out={};for(const q of R.QUESTS){R.S=JSON.parse(base);alt[q.id]();const a=snap();R.S=JSON.parse(base);R.giveReward(q.r);const b=snap();
      R.S=JSON.parse(base);const vorher=snap();
      out[q.id]={gleich:a===b,veraendert:a!==vorher,txt:q.rt===altTxt[q.id]&&R.rewardText(q.r)===altTxt[q.id]};}
    // Reihenfolge wie bisher (Erfahrung, Gegenstände, Kupfer): im Zustand nicht unterscheidbar, daher am Code der Funktion geprüft
    const src=R.giveReward.toString(),ix=['addXP(','add(k','earn('].map(x=>src.indexOf(x));out.reihenfolge=ix.every(i=>i>=0)&&ix[0]<ix[1]&&ix[1]<ix[2];
    return out;});
  for(const k of ['q1','q2','q3','q4'])eq(r[k],{gleich:true,veraendert:true,txt:true},k);eq(r.reihenfolge,true,'Reihenfolge addXP → add → earn');await p.context().close();},
 'Abholen über das Questmenü: Belohnung wie bisher, Quest wandert nach qdone':async(T,eq)=>{
  const p=await open(T,{lv:1,xp:0,cu:0,qdone:['q1'],qready:['q2']});
  const r=await p.evaluate(()=>{const R=__RW;R.claimQuest('q2');R.claimQuest('q2');R.claimQuest('st9:unbekannt');return {inv:R.S.inv.trank,cu:R.S.cu,d:R.S.qdone,rd:R.S.qready};});
  eq(r,{inv:2,cu:50,d:['q1','q2'],rd:[]});eq(p.errors,[]);await p.context().close();},
 'Ketten: q1–q4 bleiben der Reihe nach, eine zweite Kette läuft unabhängig':async(T,eq)=>{
  const p=await open(T,{lv:3,stats:ST({nodes:{baum:3},kills:2})});
  const r=await p.evaluate(()=>{const R=__RW;const vor=R.S.qready.slice();
    R.QUESTS.push({id:'tx1',k:'testkette',t:'T1',d:'',z:[['Bäume fällen','nodes.baum',1]],r:{xp:1},rt:''},{id:'tx2',k:'testkette',t:'T2',d:'',z:[['Siege','kills',99]],r:{xp:1},rt:''},{id:'tx3',k:'testkette',t:'T3',d:'',z:[['Siege','kills',1]],r:{xp:1},rt:''});
    R.checkQuests();const a=R.S.qready.slice();
    R.S.qdone.push('q1');R.checkQuests();const b=R.S.qready.slice();
    // Anzeige: je Kette ist genau die erste offene Quest aktiv, spätere sind gesperrt
    R.S.qdone=[];R.S.qready=[];R.openSheet('quests');const box=[...document.querySelectorAll('#shB .q')].map(x=>x.querySelector('b').textContent+(x.classList.contains('act2')?':aktiv':x.textContent.includes('🔒')?':gesperrt':':?'));
    R.QUESTS.splice(4);return {vor,a,b,box};});
  // q2/q3 erfüllt, aber q1 offen -> gesperrt; Testkette: tx1 bereit, tx2 offen sperrt tx3 trotz erfülltem Ziel
  eq(r,{vor:[],a:['tx1'],b:['tx1','q2','q3'],box:['Erste Schritte:aktiv','Holzfäller:gesperrt','Jäger:gesperrt','Bergmann:gesperrt','T1:aktiv','T2:gesperrt','T3:gesperrt']});await p.context().close();},
 'Ziele als Daten: Anzeige und Prüfung nutzen dieselbe Auswertung wie die bisherigen Ziele':async(T,eq)=>{
  const p=await open(T,{lv:3,stats:ST({col:{stock:5,stein:1},nodes:{baum:2,erz:7},kills:9,crafted:{axt:1}})});
  const r=await p.evaluate(()=>{const R=__RW,s=R.S.stats;
    const alt={q1:[['Stöcke sammeln',s.col.stock||0,3],['Kleine Steine sammeln',s.col.stein||0,2],['Ranken sammeln',s.col.ranke||0,2],['Holzfälleraxt herstellen',s.crafted.axt||0,1]],
      q2:[['Bäume fällen',s.nodes.baum||0,3]],q3:[['Monster besiegen',s.kills||0,2]],q4:[['Spitzhacke herstellen',s.crafted.spitzhacke||0,1],['Eisenerz abbauen',s.nodes.erz||0,2]]};
    R.openSheet('quests');const html=document.querySelector('#shB')?document.querySelector('#shB').innerHTML:document.body.innerHTML;
    return {gleich:R.QUESTS.every(q=>JSON.stringify(R.qGoals(q))===JSON.stringify(alt[q.id])),anzeige:html.includes('Stöcke sammeln 3/3')&&html.includes('Kleine Steine sammeln 1/2'),
      unbekannt:[R.qVal('gibtsnicht'),R.qVal('col.nix'),R.qVal('kt.rare')]};});
  eq(r,{gleich:true,anzeige:true,unbekannt:[0,0,0]});eq(p.errors,[]);await p.context().close();},
 /* ---------- Paket 3c ---------- */
 'Server-Quests: Aktivierung nach dem Laden, Anzeige nur aus Serverwerten, Aufrufe nur mit Charakter (und Quest)':async(T,eq)=>{
  const {p,st}=await mkq(T);await qsOk(p);
  eq(qcalls(st),['POST quest_state','POST quest_aktivieren','POST quest_state','GET quest_defs'],'Aufrufe beim Start');
  for(const c of st.calls.filter(c=>/rpc\/quest_/.test(c.path)))eq(Object.keys(c.body),['p_character'],'nur der Charakter');
  const q=await p.evaluate(()=>__RW.QS.d.quests.map(x=>[x.quest_key,x.inst_key,x.stufe,x.menge_soll]));
  eq(q,[['tg:jagd','d:'+DAY,2,{kills:5}],['tg:holz','d:'+DAY,2,{'col.holz':4}],['wo:wanderung','w:'+WEEK,2,{walk:3000,'kt.elite':2}]]);
  // Clientwerte zählen nicht: lokal 999 Siege, bestätigt 3 (Startstand 3) → 0/5, kein Abschluss
  await p.evaluate(()=>{__RW.S.stats.kills=999;__RW.S.stats.col.holz=50;});
  const t=await sheet(p);
  eq([t.includes('Jagdtag'),t.includes('Monster besiegen 0/5'),t.includes('Holz fürs Lager'),t.includes('Holz sammeln 0/4'),t.includes('Lange Wanderung'),t.includes('Abschließen'),t.includes('Belohnung: 70 XP')],[true,true,true,true,true,false,true]);
  eq(await p.evaluate(()=>document.querySelector('#qb').style.display),'none','kein Abzeichen ohne Serverbestätigung');
  eq(p.errors,[]);await p.context().close();},
 'Abschluss: Belohnung exakt wie gutgeschrieben und genau einmal – auch nach erneutem Abschluss und Neuladen':async(T,eq)=>{
  const {p,st}=await mkq(T);await qsOk(p);const s0=await state(p);
  st.qc(SID).conf.zaehler.kills=8;st.qc(SID).conf.zaehler['col.holz']=4;   // Server bestätigt (z. B. nach dem letzten Speichern)
  await p.evaluate(()=>__RW.qsSync(true));await qsOk(p);
  const t=await sheet(p);eq([t.includes('Monster besiegen 5/5'),t.includes('Abschließen: 70 XP')],[true,true]);
  eq(await p.evaluate(()=>document.querySelector('#qb').textContent),'2','Abzeichen zählt die serverseitig abschließbaren Quests');
  const n0=st.calls.length;
  await p.evaluate(()=>document.querySelector('[data-a="qsdone"][data-k="tg:jagd"]').click());
  await until(async()=>(await state(p)).qrid,'Gutschrift verbucht');await qsOk(p);
  eq(qcalls(st,n0)[0],'POST quest_complete');eq(st.calls.slice(n0).find(c=>/quest_complete/.test(c.path)).body,{p_character:SID,p_quest_key:'tg:jagd',p_inst_key:'d:'+DAY});
  let s1=await state(p);eq([s1.cu-s0.cu,s1.xp-s0.xp,s1.lv,s1.qrid],[24,70,12,[RJ]]);
  eq((await toastTxt(p)).includes('Questbelohnung erhalten: 70 XP'),true,'Toast: '+await toastTxt(p));
  // Gegenstände: zweite Quest (Kupfer 120, 2 Heiltränke)
  await p.evaluate(()=>__RW.qsComplete('tg:holz','d:2026-12-08'));await until(async()=>(await state(p)).qrid.length===2,'zweite Gutschrift');
  s1=await state(p);eq([s1.cu-s0.cu,s1.trank-s0.trank],[44,2]);
  // erneuter Abschluss: Server liefert dieselbe Gutschrift, keine zweite Anwendung
  await p.evaluate(()=>__RW.qsComplete('tg:jagd','d:2026-12-08'));await qsOk(p);await p.evaluate(()=>__RW.qsSync(true));await qsOk(p);
  eq(await state(p),s1,'unverändert');eq(st.qc(SID).rewards.length,2);
  await until(()=>(srv(st).data.qrid||[]).length===2&&srv(st).data.cu===s1.cu,'gespeichert mit rid-Liste');
  await p.reload();await p.waitForFunction(()=>window.__RW&&window.__RW.S);await qsOk(p);await sleep(300);
  eq(await state(p),s1,'nach Neuladen keine doppelte Anwendung');
  const t2=await sheet(p);eq([t2.includes('✓ Jagdtag'),t2.includes('✓ Holz fürs Lager')],[true,true]);
  eq(p.errors,[]);await p.context().close();},
 'Zweites Gerät: Gutschrift wird je Spielstand höchstens einmal angewandt; mit Abgleich (3d) gar nicht doppelt angezeigt':async(T,eq)=>{
  for(const abgleich of [false,true]){
   const A=await mkq(T);const st=A.st;st.abgleich=abgleich;await qsOk(A.p);
   const B=await mkq(T,{st});await qsOk(B.p);const b0=await state(B.p);
   st.qc(SID).conf.zaehler.kills=8;
   await A.p.evaluate(()=>__RW.qsSync(true));await qsOk(A.p);await A.p.evaluate(()=>__RW.qsComplete('tg:jagd','d:2026-12-08'));
   await until(()=>(srv(st).data.qrid||[]).includes(RJ),'Gerät A gespeichert');
   eq(srv(st).data.cu,b0.cu+24,'Server: einmal');eq(st.qc(SID).rewards[0].status,abgleich?'im_spielstand':'offen');
   await B.p.evaluate(()=>__RW.qsSync(true));await qsOk(B.p);
   const b1=await state(B.p);
   if(abgleich)eq([b1.cu,b1.qrid],[b0.cu,undefined],'B: im_spielstand ohne eigene rid wird nicht angewandt');
   else{eq([b1.cu-b0.cu,b1.qrid],[24,[RJ]],'B: eigener (älterer) Stand bekommt die Gutschrift einmal');
     await until(()=>B.p.evaluate(()=>__RW.SY.st==='conflict'),'B: Versionskonflikt statt Überschreiben');
     eq(srv(st).data.cu,b0.cu+24,'Server unverändert: einmal');
     st.qc(SID).conf.zaehler['col.holz']=4;await A.p.evaluate(()=>__RW.qsSync(true));await qsOk(A.p);await A.p.evaluate(()=>__RW.qsComplete('tg:holz','d:2026-12-08'));
     await until(()=>(srv(st).data.qrid||[]).includes(RH),'A: zweite Gutschrift gespeichert');
     await B.p.evaluate(()=>__RW.qsSync(true));await qsOk(B.p);eq(await state(B.p),b1,'im Konflikt keine Buchung (neue offene Gutschrift bleibt liegen)');
     eq((await sheet(B.p)).includes('Belohnung wird übernommen, sobald die Cloud synchron ist.'),true,'Hinweis statt Buchung');}
   eq([A.p.errors,B.p.errors],[[],[]]);await A.p.context().close();await B.p.context().close();}},
 'Zurücksetzen auf einen alten Spielstand: Gutschrift wird für diesen Stand genau einmal angewandt (ohne und mit Abgleich)':async(T,eq)=>{
  for(const abgleich of [false,true]){
   const A=await mkq(T);const st=A.st;st.abgleich=abgleich;await qsOk(A.p);
   const alt=JSON.parse(JSON.stringify(srv(st).data));
   st.qc(SID).conf.zaehler.kills=8;await A.p.evaluate(()=>__RW.qsSync(true));await qsOk(A.p);await A.p.evaluate(()=>__RW.qsComplete('tg:jagd','d:2026-12-08'));
   await until(()=>(srv(st).data.qrid||[]).includes(RJ),'gespeichert');await A.p.context().close();
   const c=srv(st);c.data=alt;c.version++;   // Sicherung eingespielt: Stand ohne Belohnung und ohne rid
   const B=await mkq(T,{st});await qsOk(B.p);let b=await state(B.p);
   if(abgleich){eq([b.cu,b.qrid],[alt.cu,undefined],'Server meldet noch im_spielstand: abwarten');
     await B.p.evaluate(()=>{__RW.S.inv.holz=9;});await until(()=>st.qc(SID).rewards[0].status==='offen','Speichern ohne rid: wieder offen');
     await B.p.evaluate(()=>__RW.qsSync(true));await until(async()=>(await state(B.p)).qrid,'angewandt');b=await state(B.p);}
   eq([b.cu-alt.cu,b.qrid],[24,[RJ]],'genau einmal');
   await until(()=>(srv(st).data.qrid||[]).includes(RJ),'gespeichert');
   await B.p.reload();await B.p.waitForFunction(()=>window.__RW&&window.__RW.S);await qsOk(B.p);await sleep(300);
   eq((await state(B.p)).cu,b.cu,'nach Neuladen unverändert');eq(B.p.errors,[]);await B.p.context().close();}},
 'Fristen: verfallene Gutschriften werden nie angewandt, endgültige und verfallene rids fallen aus der Liste, unbekannte bleiben':async(T,eq)=>{
  const X='tg:alt|d:2026-11-01';
  const {p,st}=await mkq(T,{data:{qrid:[RH,X,RJ]},more:st=>{const q=st.qc(SID),past=Date.parse(DAY+'T12:00:00Z')-864e5;
    q.rewards.push({rid:'tg:jagd|d:2026-11-20',belohnung:{xp:50},status:'offen',bis:past},{rid:RH,belohnung:{kupfer:99},status:'im_spielstand',bis:past},
      {rid:RJ,belohnung:{kupfer:77},status:'offen',bis:past+30*864e5},{rid:RW,belohnung:{kupfer:5,items:{gibtsnicht:1}},status:'offen',bis:past+30*864e5});}});
  const s0=await state(p);await qsOk(p);await sleep(300);const s1=await state(p);
  eq([s1.cu,s1.xp,s1.qrid],[s0.cu,s0.xp,[X,RJ]],'verfallen: nicht angewandt; offen und schon im Stand: nicht erneut; unbekannte Form: nicht angewandt; endgültig: aus der Liste');
  eq(p.errors,[]);await p.context().close();},
 'Spielstand: rid-Liste nur gültige, entdoppelt, die neuesten 1000; fehlt sie, bleibt sie weg (alte Stände unverändert)':async(T,eq)=>{
  const p=await open(T,{lv:3});
  const r=await p.evaluate(()=>{const R=__RW,san=o=>R.sanitize(Object.assign(R.def(),o)).qrid;
    return {mix:san({qrid:['tg:a|d:2026-12-08','tg:a|d:2026-12-08',5,null,'',' x','X|y','a'.repeat(161),'wo:b|w:2026-12-07']}),kaputt:san({qrid:'x'}),fehlt:'qrid' in R.sanitize(R.def()),
      viele:(()=>{const a=san({qrid:Array.from({length:1200},(_,i)=>'tg:x|d:'+i)});return [a.length,a[0],a[999]];})(),
      hash:(()=>{const o={lv:3,cid:'abcdefgh12',inv:{holz:2}};const x=R.sanitize(o);return R.syncHash(x)===R.syncHash(R.sanitize(JSON.parse(JSON.stringify(x))))&&!('qrid' in x);})()};});
  eq(r,{mix:['tg:a|d:2026-12-08','wo:b|w:2026-12-07'],kaputt:undefined,fehlt:false,viele:[1000,'tg:x|d:200','tg:x|d:1199'],hash:true});await p.context().close();},
 'Fehlerantworten: quest_not_ready, not_found, verfallen, level_unconfirmed – nichts gebucht, kurze Hinweise, keine Fehler':async(T,eq)=>{
  const {p,st}=await mkq(T);await qsOk(p);const s0=await state(p);
  await p.evaluate(()=>__RW.qsComplete('tg:jagd','d:2026-12-08'));await qsOk(p);
  eq(await toastTxt(p),'Noch nicht bestätigt – dein Fortschritt zählt, sobald er gespeichert ist.');
  await p.evaluate(()=>{document.querySelector('#toast').textContent='';});
  await p.evaluate(()=>__RW.qsComplete('tg:gibtsnicht','d:2026-12-08'));await qsOk(p);eq(await toastTxt(p),'','not_found: still');
  st.qc(SID).conf.zaehler.kills=8;st.qday='2026-12-09';   // nächster Tag: die Quest von gestern ist abgelaufen
  await p.evaluate(()=>__RW.qsComplete('tg:jagd','d:2026-12-08'));await qsOk(p);
  eq(await toastTxt(p),'⌛ Diese Quest ist abgelaufen.');eq(st.qc(SID).rewards.length,0);
  eq(await state(p),s0,'nichts gebucht');eq(st.qc(SID).quests.filter(x=>x.inst==='d:2026-12-09').length,2,'neue Tagesquests aktiviert');
  eq(p.errors,[]);await p.context().close();
  // ohne bestätigtes Level: kein Aktivierungsversuch, Hinweis; nach dem ersten Speichern wird aktiviert
  const B=await mkq(T,{conf:null});await qsOk(B.p);
  eq(qcalls(B.st),['POST quest_state']);eq((await sheet(B.p)).includes('starten, sobald dein Fortschritt in der Cloud gespeichert ist'),true);
  await B.p.evaluate(()=>{__RW.S.inv.holz=4;});await until(()=>B.st.qc(SID).conf,'erstes Speichern');
  await until(()=>B.st.qc(SID).quests.length===3,'nach dem Speichern aktiviert');eq(B.p.errors,[]);await B.p.context().close();
  // Server lehnt die Aktivierung ab (level_unconfirmed): still, Hinweis bleibt, kein Fehler
  const C=await mkq(T,{pre:pg=>pg.route(/rpc\/quest_aktivieren/,r=>r.fulfill({status:409,contentType:'application/json',body:JSON.stringify({code:'PT409',message:'level_unconfirmed'})}))});
  await qsOk(C.p);eq(await C.p.evaluate(()=>[__RW.QS.wait,__RW.QS.d.quests.length]),[true,0]);
  eq((await sheet(C.p)).includes('starten, sobald'),true);eq(C.p.errors,[]);await C.p.context().close();},
 'Offline, Serverfehler und Server ohne Quest-Funktionen: Spiel läuft weiter, keine Meldungsflut':async(T,eq)=>{
  const {p,st}=await mkq(T,{more:st=>{st.qFail='net';}});
  await until(()=>p.evaluate(()=>__RW.QS.st==='off'),'offline erkannt');
  eq((await sheet(p)).includes('Gerade nicht erreichbar. Dein Spiel läuft normal weiter.'),true);
  await p.evaluate(()=>{__RW.S.inv.holz=6;});await until(()=>srv(st).data.inv.holz===6,'Speichern läuft weiter');
  st.qFail=500;await sleep(1200);eq(await p.evaluate(()=>__RW.QS.st),'off','Serverfehler wie offline');
  st.qFail=null;await qsOk(p);eq((await sheet(p)).includes('Jagdtag'),true,'danach normal');
  eq(await toastTxt(p),'','kein Toast');eq(p.errors,[]);await p.context().close();
  const B=await mkq(T,{more:st=>{st.qMissing=true;}});
  await until(()=>B.p.evaluate(()=>__RW.QS.st==='fehlt'),'fehlende Funktion erkannt');await sleep(1500);
  eq(qcalls(B.st),['POST quest_state'],'nur ein Versuch');const t=await sheet(B.p);eq([t.includes('Tagesquests'),t.includes('Erste Schritte')],[false,true]);
  eq(B.p.errors,[]);await B.p.context().close();},
 'Testmodus und lokale Charaktere: keine Quest-Aufrufe, Questmenü wie bisher':async(T,eq)=>{
  const {p,st}=await mkq(T,{data:{test:true}});await sleep(1500);
  eq([await p.evaluate(()=>__RW.S.test),qcalls(st),(await sheet(p)).includes('Tagesquests')],[true,[],false]);
  await p.evaluate(()=>__RW.qsComplete('tg:jagd','d:2026-12-08'));await p.evaluate(()=>__RW.qsSync(true));eq(qcalls(st),[]);
  eq(p.errors,[]);await p.context().close();
  // angemeldet, aber lokaler Charakter
  const st2=fake();st2.addUser('anna@test.de',PW,'Anna_1');
  const L=await T.page({lv:5,name:'Lokal'},undefined,undefined,pg=>st2.install(pg));await L.addInitScript(q=>{window.__RW_QST=q;},QST);
  await L.evaluate(tap('acct'));await L.fill('#ac_email','anna@test.de');await L.fill('#ac_pw',PW);await L.evaluate(tap('aclog'));
  await until(()=>st2.calls.some(c=>/list_characters/.test(c.path)),'angemeldet');await sleep(1500);
  await L.evaluate(()=>__RW.qsSync(true));eq([qcalls(st2),(await sheet(L)).includes('Tagesquests'),await L.evaluate(()=>'qrid' in __RW.S)],[[],false,false]);
  eq(L.errors,[]);await L.context().close();},
 'Kontolöschung: danach keine Quest-Aufrufe, lokaler Zwischenspeicher mit rid-Liste unverändert':async(T,eq)=>{
  const {p,st}=await mkq(T);await qsOk(p);
  st.qc(SID).conf.zaehler.kills=8;await p.evaluate(()=>__RW.qsSync(true));await qsOk(p);await p.evaluate(()=>__RW.qsComplete('tg:jagd','d:2026-12-08'));
  await until(()=>(srv(st).data.qrid||[]).includes(RJ),'gespeichert');
  const cc=await p.evaluate(id=>localStorage.getItem('ruinwalk_cc_'+id),SID);
  await p.evaluate(tap('acct'));await p.evaluate(tap('acdel'));await p.waitForSelector('#ac_dn');
  await p.fill('#ac_dn','Anna_1');await p.fill('#ac_dpw',PW);await p.check('#ac_dck');
  await Promise.all([p.waitForNavigation(),p.evaluate(()=>document.querySelector('#ac_dgo').click())]);await p.waitForFunction(()=>window.__RW&&window.__RW.S);
  const n0=st.calls.length;await sleep(1500);
  eq([st.users.length,st.q[SID],qcalls(st,n0)],[0,undefined,[]]);
  eq(JSON.parse(await p.evaluate(id=>localStorage.getItem('ruinwalk_cc_'+id),SID)).qrid,JSON.parse(cc).qrid);
  eq(p.errors,[]);await p.context().close();},
 /* ---------- Paket 3c, QA (rw-qa): XSS, Drosselung, Belohnungsprüfung ---------- */
 'QA Server-Quests: Katalogtexte werden escaped (Titel, Text, Zieltext, Zählerschlüssel)':async(T,eq)=>{
  const X='<img src=x onerror="window.__xss=1">';
  const {p,st}=await mkq(T,{more:st=>{const d=st.qdefs[0];d.texte={titel:X+'T',text:X+'D'};d.ziele[0].text=X+'Z';}});await qsOk(p);
  const t=await sheet(p);
  eq([await p.evaluate(()=>document.querySelectorAll('#shB img').length),await p.evaluate(()=>window.__xss),t.includes('<img src=x')],[0,undefined,true]);
  eq(p.errors,[]);await p.context().close();},
 'QA Server-Quests: nach Serverfehlern höchstens ein neuer Versuch je Wartezeit (keine Schleife)':async(T,eq)=>{
  const {p,st}=await mkq(T,{q:{OFF:4000},more:st=>{st.qFail=500;}});
  await until(()=>p.evaluate(()=>__RW.QS.st==='off'),'Fehler erkannt');const n0=qcalls(st).length;await sleep(3000);
  eq(qcalls(st).length-n0,0,'kein Versuch vor Ablauf der Wartezeit');
  await sleep(2500);eq(qcalls(st).length-n0,1,'genau ein neuer Versuch');eq(p.errors,[]);await p.context().close();},
 'QA Server-Quests: Gutschrift mit Objekt-Eigenschaftsnamen statt Gegenstand wird nicht angewandt':async(T,eq)=>{
  const {p}=await mkq(T);await qsOk(p);const s0=await state(p);
  const r=await p.evaluate(id=>['constructor','toString','__proto__','hasOwnProperty'].map((k,i)=>__RW.qsBook([JSON.parse('{"rid":"tg:q'+i+'|d:2026-12-08","status":"offen","belohnung":{"items":{"'+k+'":1}}}')],id).length),SID);
  eq(r,[0,0,0,0],'nichts gebucht');eq(await p.evaluate(()=>Object.keys(__RW.S.inv).filter(k=>!(k in __RW.ITEMS)||!Object.prototype.hasOwnProperty.call(__RW.ITEMS,k))),[],'Inventar sauber');
  eq((await state(p)).qrid,s0.qrid);eq(p.errors,[]);await p.context().close();},
 'QA Server-Quests: ohne Quest-Funktionen kein neuer Versuch vor Ablauf der 30-min-Sperre (auch bei kurzem Takt)':async(T,eq)=>{
  const {p,st}=await mkq(T,{q:{IVL:500,OFF:500},more:st=>{st.qMissing=true;}});
  await until(()=>p.evaluate(()=>__RW.QS.st==='fehlt'),'fehlende Funktion erkannt');await sleep(2500);
  eq(qcalls(st),['POST quest_state'],'nur ein Versuch');eq(p.errors,[]);await p.context().close();},
 /* ---------- Korrekturen nach rw-qa / rw-mobile-ux ---------- */
 'Gutschrift: Obergrenzen (xp 1350, kupfer 490, je Gegenstand 12) und nur für den aktiven Charakter':async(T,eq)=>{
  const {p}=await mkq(T);await qsOk(p);const s0=await state(p);
  const r=await p.evaluate(id=>{const B=(i,b)=>__RW.qsBook([{rid:'tg:g'+i+'|d:2026-12-08',status:'offen',belohnung:b}],id).length;
    return [B(1,{xp:1351}),B(2,{kupfer:491}),B(3,{items:{stock:13}}),B(4,{xp:1e8}),
      __RW.qsBook([{rid:'tg:g5|d:2026-12-08',status:'offen',belohnung:{kupfer:7}}],'c0000000-0000-4000-8000-0000000000ff').length,
      B(6,{xp:1350,kupfer:490,items:{stock:12}})];},SID);
  eq(r,[0,0,0,0,0,1],'über der Grenze und fremder Charakter: nichts; genau an der Grenze: gebucht');
  const s1=await state(p);eq([s1.cu-s0.cu,s1.qrid],[490,['tg:g6|d:2026-12-08']]);eq(await p.evaluate(()=>__RW.S.inv.stock||0),12);
  eq(p.errors,[]);await p.context().close();},
 'rid-Liste: erst endgültige entfernen, dann auf die neuesten 1000 kürzen; neue rid bleibt immer erhalten':async(T,eq)=>{
  const {p}=await mkq(T);await qsOk(p);
  const r=await p.evaluate(id=>{const old=Array.from({length:999},(_,i)=>'tg:k|d:'+i);
    __RW.S.qrid=old.concat('tg:fin|d:x');
    __RW.qsBook([{rid:'tg:fin|d:x',status:'endgueltig',belohnung:{}},{rid:'tg:neu|d:1',status:'offen',belohnung:{kupfer:1}}],id);
    const a=__RW.S.qrid.slice();
    __RW.S.qrid=Array.from({length:1000},(_,i)=>'tg:v|d:'+i);
    __RW.qsBook([{rid:'tg:neu|d:2',status:'offen',belohnung:{kupfer:1}}],id);const b=__RW.S.qrid;
    return [a.length,a[0],a.includes('tg:fin|d:x'),a[999],b.length,b[0],b[999]];},SID);
  eq(r,[1000,'tg:k|d:0',false,'tg:neu|d:1',1000,'tg:v|d:1','tg:neu|d:2']);eq(p.errors,[]);await p.context().close();},
 'Hochladen als neuer Cloud-Charakter: rid-Liste wird nicht mitgenommen, lokaler Stand bleibt unverändert':async(T,eq)=>{
  const st=fake();st.addUser('anna@test.de',PW,'Anna_1');
  const p=await T.page({lv:7,name:'Held',inv:{holz:3},qrid:[RJ,RW]},undefined,undefined,pg=>st.install(pg));
  await p.evaluate(tap('acct'));await p.fill('#ac_email','anna@test.de');await p.fill('#ac_pw',PW);await p.evaluate(tap('aclog'));
  await until(()=>p.evaluate(()=>document.querySelector('#acct').innerText.includes('Platz 3')),'Konto geladen');await p.evaluate(()=>__RW.save());
  await p.evaluate(tap('acup',{slot:1}));await until(()=>p.evaluate(()=>document.querySelector('#acct').innerText.includes('in die Cloud kopiert')),'hochgeladen');
  const c=st.calls.find(x=>x.path==='/rest/v1/rpc/create_character');
  eq(['qrid' in c.body.p_data,c.body.p_data.inv,'qrid' in st.chars[0].data],[false,{holz:3},false]);
  eq(await p.evaluate(()=>[__RW.S.qrid,JSON.parse(localStorage.getItem('ruinwalk_v1')).qrid]),[[RJ,RW],[RJ,RW]]);
  eq(p.errors,[]);await p.context().close();},
 'Anzeige: gesperrter Knopf mit Hinweis, Knopftext beim Abschließen, erledigte nach hinten mit erhaltener Belohnung, Restzeit in Tagen':async(T,eq)=>{
  const {p,st}=await mkq(T);await qsOk(p);
  eq((await sheet(p)).includes('noch 5 Tg. 20 Std.'),true,'Woche: Tage ab 48 Std.');
  st.qc(SID).conf.zaehler.kills=8;await p.evaluate(()=>__RW.qsSync(true));await qsOk(p);
  // Konflikt: Knopf gesperrt, Hinweis, kein Abzeichen
  await p.evaluate(()=>{__RW.SY.st='conflict';});let t=await sheet(p);
  eq([await p.evaluate(()=>document.querySelector('[data-a="qsdone"]').disabled),t.includes('Erst möglich, wenn dein Spielstand gespeichert ist.')],[true,true]);
  await p.evaluate(()=>__RW.hud());eq(await p.evaluate(()=>document.querySelector('#qb').style.display),'none');
  // Hintergrund-Aktualisierung (QS.busy ohne Abschluss): Knopf gesperrt, aber kein „Wird abgeschlossen …“ (Praxistest 14.12.2026)
  await p.evaluate(()=>{__RW.SY.st='ok';__RW.QS.busy=true;});t=await sheet(p);
  eq([t.includes('Wird abgeschlossen …'),t.includes('Abschließen: 70 XP'),await p.evaluate(()=>document.querySelector('[data-a="qsdone"]').disabled),t.includes('Erst möglich')],[false,true,true,false]);
  await p.evaluate(()=>{__RW.QS.busy=false;});
  // echter Abschluss: Antwort des Servers zurückhalten – nur die angetippte Quest zeigt „Wird abgeschlossen …“, solange der Aufruf läuft
  let los;const halt=new Promise(r=>{los=r;});
  await p.route('**/rest/v1/rpc/quest_complete',async r=>{await halt;await r.fallback();});
  await sheet(p);await p.evaluate(()=>document.querySelector('#shB [data-a="qsdone"][data-k="tg:jagd"]').dispatchEvent(new MouseEvent('click',{bubbles:true})));
  await until(()=>p.evaluate(()=>__RW.QS.ab==='tg:jagd|d:2026-12-08'),'Abschluss läuft');
  const laeuft=await p.evaluate(()=>[...document.querySelectorAll('#shB [data-a="qsdone"]')].map(b=>[b.dataset.k,b.textContent.includes('Wird abgeschlossen …'),b.disabled]));
  eq(laeuft.filter(x=>x[1]).map(x=>x[0]),['tg:jagd'],'Text nur bei der laufenden Quest');eq(laeuft.every(x=>x[2]),true,'alle Knöpfe gesperrt, solange der Abschluss läuft');
  los();await until(async()=>(await state(p)).qrid,'gebucht');await qsOk(p);
  eq([await p.evaluate(()=>__RW.QS.ab),(await sheet(p)).includes('Wird abgeschlossen …')],['',false],'nach dem Abschluss kein Text mehr');
  await p.unroute('**/rest/v1/rpc/quest_complete');
  t=await sheet(p);const tag=t.slice(t.indexOf('Tagesquests'),t.indexOf('Wochenquests'));
  eq([tag.indexOf('Holz fürs Lager')<tag.indexOf('✓ Jagdtag'),tag.includes('Belohnung erhalten: 70 XP')],[true,true]);
  eq(p.errors,[]);await p.context().close();},
 /* ---------- Paket 3d, QA (rw-qa): begrenzte Antwort von quest_state (Q4, B4) ---------- */
 'QA Paket 3d: begrenzte Antwort – alte Perioden fehlen, Gutschriften > 14 Tage nach Frist fehlen; Buchung, Bereinigung und Anzeige bleiben korrekt':async(T,eq)=>{
  const Y='tg:jagd|d:2026-12-07',ALT='tg:holz|d:2026-11-01',V='tg:holz|d:2026-11-20',now=Date.parse(DAY+'T12:00:00Z');
  const {p,st}=await mkq(T,{data:{qrid:[ALT,V]},more:st=>{const q=st.qc(SID);
    q.quests.push({key:'tg:jagd',inst:'d:2026-12-07',version:1,status:'abgeschlossen',stufe:2,menge:{kills:5},start:{kills:0}},
                  {key:'tg:holz',inst:'d:2026-11-01',version:1,status:'verfallen',stufe:2,menge:{'col.holz':4},start:{'col.holz':0}});
    q.rewards.push({rid:Y,belohnung:{kupfer:55},status:'offen',bis:now+13*864e5},          // gestern abgeschlossen, Frist läuft: wird geliefert und gebucht
                   {rid:ALT,belohnung:{kupfer:66},status:'im_spielstand',bis:now-15*864e5},  // Frist vor 15 Tagen beendet: nicht geliefert (rid bleibt harmlos in der Liste)
                   {rid:V,belohnung:{kupfer:77},status:'offen',bis:now-13*864e5});}});       // Frist vor 13 Tagen beendet: verfallen geliefert, rid fällt aus der Liste
  const s0=await state(p);await qsOk(p);await until(async()=>(await state(p)).qrid.includes(Y),'gestrige Gutschrift gebucht');
  const d=await p.evaluate(()=>__RW.QS.d),s1=await state(p);
  eq(d.quests.map(x=>x.quest_key+'|'+x.inst_key).sort(),[RH,RJ,RW].sort(),'nur laufende Perioden');
  eq(d.gutschriften.map(g=>g.rid+'='+g.status).sort(),[V+'=verfallen',Y+'=offen'],'Gutschriften im 14-Tage-Fenster');
  eq(d.aktivierung,{tag_woche:true,grund:null});
  eq([s1.cu-s0.cu,s1.qrid],[55,[ALT,Y]],'gestrige Gutschrift genau einmal, verfallene rid entfernt, nicht gelieferte bleibt');
  await until(()=>(srv(st).data.qrid||[]).includes(Y),'gespeichert');eq(st.qc(SID).rewards.find(g=>g.rid===Y).status,'im_spielstand','Abgleich');
  const t=await sheet(p);eq([t.includes('Jagdtag'),t.includes('Holz fürs Lager'),t.includes('Lange Wanderung'),(t.match(/Jagdtag/g)||[]).length],[true,true,true,1],'Anzeige nur aktuelle Periode');
  await p.reload();await p.waitForFunction(()=>window.__RW&&window.__RW.S);await qsOk(p);await sleep(300);eq((await state(p)).cu,s1.cu,'nach Neuladen keine doppelte Anwendung');
  eq(p.errors,[]);await p.context().close();},
 /* ---------- Belohnungsgrenzen 10.12.2026 (Freigabe Pascal) ---------- */
 'Servergrenzen 10.12.: jede Gutschrift genau an der Grenze (alle Bereiche, Stufe 5, alle Gegenstände) wird angewandt, eine Einheit darüber nicht':async(T,eq)=>{
  const {p}=await mkq(T);await qsOk(p);
  // Werte aus quest_belohnung_grenzen (supabase/schema.sql, Stand 10.12.2026): höchste Stufe je Bereich, Gegenstände je Höchstmenge
  const G={tag:[250,90],woche:[1350,490],story:[585,300],pruefung:[585,210],event:[585,210],neben:[146,52]};
  const IT={trank:5,rune0:2,stock:12,stein:12,ranke:12,holz:12,kraut:12,eisenerz:5,fell:5,kaefer:5,hauer:5,gift:5,knochen:5,haut:5,geist:5,horn:5,feder:5};
  const r=await p.evaluate(([G,IT,id])=>{let n=0;const B=b=>__RW.qsBook([{rid:'tg:grenze'+(++n)+'|d:2026-12-08',status:'offen',belohnung:b}],id).length;
    const ok=[],no=[];
    for(const k in G){ok.push(B({xp:G[k][0],kupfer:G[k][1]}));}
    for(const i in IT)ok.push(B({items:{[i]:IT[i]}}));
    no.push(B({xp:1351}),B({kupfer:491}),B({items:{stock:13}}),B({xp:1350,kupfer:491}));
    return {ok,no,inv:__RW.S.inv.stock};},[G,IT,SID]);
  eq(r.ok.every(x=>x===1),true,'gültige Gutschriften angewandt: '+JSON.stringify(r.ok));eq(r.no,[0,0,0,0],'über der Grenze: abgelehnt');
  eq(p.errors,[]);await p.context().close();},
 /* ---------- rw-qa 10.12.2026: Abgleich mit der Serverregel selbst (nicht mit abgeschriebenen Zahlen) ---------- */
 'QA Grenzen: Werte direkt aus schema.sql – Client nimmt jedes Servermaximum an (+1 nicht), Attrappe und Startkette liegen innerhalb':async(T,eq)=>{
  const sql=require('fs').readFileSync(require('path').join(__dirname,'../../supabase/schema.sql'),'utf8');
  const m=/function public\.quest_belohnung_grenzen\(\)[\s\S]*?select '([\s\S]*?)'::jsonb/.exec(sql);eq(!!m,true,'quest_belohnung_grenzen in schema.sql gefunden');
  const g=JSON.parse(m[1]),BER=['tag','woche','story','pruefung','event','neben'];
  eq(Object.keys(g).filter(k=>!BER.includes(k)).sort(),['items','items_arten','items_tag']);
  const mx=k=>Math.max(...BER.map(b=>Math.max(...g[b][k]))),MX={xp:mx('xp'),kupfer:mx('kupfer'),item:Math.max(...Object.values(g.items))};
  // Attrappe: jede Katalogbelohnung (jede Stufe; Einzelwert gilt für jede Stufe) innerhalb der Serverregel ihres Bereichs
  const il=(b,i)=>b==='tag'&&g.items_tag[i]!==undefined?g.items_tag[i]:g.items[i],bad=[];
  for(const d of fake().qdefs)for(let s=0;s<5;s++){
    for(const k of ['xp','kupfer'])if(d.belohnung[k]!==undefined){const v=Array.isArray(d.belohnung[k])?d.belohnung[k][s]:d.belohnung[k];if(v>g[d.bereich][k][s])bad.push(d.quest_key+' '+k+' S'+(s+1));}
    for(const i in d.belohnung.items||{})if(!(i in g.items)||d.belohnung.items[i]>il(d.bereich,i))bad.push(d.quest_key+' '+i);}
  eq(bad,[],'Attrappenkatalog innerhalb der Servergrenzen');
  const {p}=await mkq(T);await qsOk(p);
  const r=await p.evaluate(([MX,keys,id])=>{let n=0;const B=b=>__RW.qsBook([{rid:'tg:qa'+(++n)+'|d:2026-12-08',status:'offen',belohnung:b}],id).length;
    return {ok:[B({xp:MX.xp,kupfer:MX.kupfer}),...keys.map(i=>B({items:{[i]:MX.item}}))],no:[B({xp:MX.xp+1}),B({kupfer:MX.kupfer+1}),...keys.map(i=>B({items:{[i]:MX.item+1}}))],
      start:__RW.QUESTS.filter(q=>q.k==='start').map(q=>q.r)};},[MX,Object.keys(g.items),SID]);
  eq(r.ok.every(x=>x===1),true,'Servermaximum (xp '+MX.xp+', kupfer '+MX.kupfer+', je Gegenstand '+MX.item+') angewandt: '+JSON.stringify(r.ok));
  eq(r.no.every(x=>x===0),true,'Servermaximum + 1 abgelehnt: '+JSON.stringify(r.no));
  // Startkette (QUESTS, Einzelwerte) passt in die Story-Grenze der kleinsten Stufe – Grund für story-kupfer 300
  const sMin=k=>Math.min(...g.story[k]),sb=r.start.filter(q=>(q.xp||0)>sMin('xp')||(q.kupfer||0)>sMin('kupfer')||Object.entries(q.items||{}).some(([i,v])=>!(i in g.items)||v>g.items[i]));
  eq([r.start.length,sb],[4,[]],'Startkette innerhalb der Story-Grenzen');
  eq(p.errors,[]);await p.context().close();},
};
