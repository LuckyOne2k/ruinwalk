const U=require('../util');
const P=async(T,s)=>{const p=await T.page({lv:10,cls:'krieger',hp:500,en:100,...s});await U.install(p);return p;};
module.exports={
 'Sieg zählt in kb nach effektiver Gebietsstufe e.b, nicht in cnt()':async(T,eq)=>{
  const p=await P(T);
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling'),e=R.sel;const vor=R.S.stats.kb;R.S.mh[id]=1;T.rand([],.99);R.nextAtk=0;R.shoot();
    const kb=R.S.stats.kb.slice();R.kbInc(4);R.kbInc(99);R.kbInc('x');
    return {vor,b:e.b,kb,nach:R.S.stats.kb,cnt:'kb' in R.cnt()};});
  const soll=[0,0,0,0,0];soll[r.b-1]=1;const nach=soll.slice();nach[3]++;nach[4]++;nach[0]++;
  eq(r,{vor:undefined,b:r.b,kb:soll,nach,cnt:false});await p.context().close();},
 'Sieg in einer Region mit Gebietsstufe >= 4 zählt in kb[e.b-1]':async(T,eq)=>{
  const p=await P(T,{lv:40,hp:5000});
  const r=await p.evaluate(()=>{const R=__RW;T.area();R.refreshWorld();let e=null;for(const [,o] of R.ents)if(o.e.kind==='mob'&&o.e.b>=4&&!/^g/.test(o.e.id)){e=o.e;break;}
    if(!e)return {none:true};R.setPos(e.lat,e.lon,5);R.refreshWorld();R.select(e.id);R.S.mh[e.id]=1;T.rand([],.99);R.nextAtk=0;R.shoot();return {b:e.b,kb:R.S.stats.kb};});
  const soll=[0,0,0,0,0];soll[r.b-1]=1;eq(r.b>=4,true,JSON.stringify(r));eq(r.kb,soll);await p.context().close();},
 'Schaden = (Angriff + Zufall) x Klassenfaktor, Monster-Leben sinkt entsprechend':async(T,eq)=>{
  const p=await P(T);
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling');T.rand([],.99);R.S.mh[id]=5000;const atk=R.atk(),mult=R.effClass().dmg;
    R.nextAtk=0;R.shoot();return [R.S.mh[id],5000-Math.round((atk+8)*mult)];});
  eq(r[0],r[1]);await p.context().close();},
 'Kritischer Treffer verdoppelt den Schaden':async(T,eq)=>{
  const p=await P(T);
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling');R.S.mh[id]=5000;const atk=R.atk(),mult=R.effClass().dmg;
    T.rand([.99,0]);R.nextAtk=0;R.shoot();return [R.S.mh[id],5000-Math.round((atk+8)*mult)*2];});
  eq(r[0],r[1]);await p.context().close();},
 'Angriff kostet Energie; ohne Energie kein Schaden und kein Kampfeintritt':async(T,eq)=>{
  const p=await P(T,{en:1});
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling');R.S.en=1;R.eng.delete(id);R.nextAtk=0;R.shoot();return [R.S.mh[id]===undefined,R.S.en,R.eng.has(id)];});
  eq(r,[true,1,false]);await p.context().close();},
 'Außer Reichweite oder erschöpft: kein Angriff':async(T,eq)=>{
  const p=await P(T);
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling');const e=R.sel;R.S.mh[id]=5000;R.setPos(e.lat+.0003,e.lon,5);R.nextAtk=0;R.shoot();const a=R.S.mh[id]===5000;
    R.setPos(e.lat,e.lon,5);R.S.exh=Date.now()+60000;R.shoot();return [a,R.S.mh[id]===5000];});
  eq(r,[true,true]);await p.context().close();},
 'Besiegtes Monster: Belohnung, Statistik, Respawn-Sperre, kein Rest-Leben':async(T,eq)=>{
  const p=await P(T);
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling'),m=R.mobOf(R.sel);R.S.mh[id]=1;T.rand([],.99);const cu=R.S.cu,xp=R.S.xp,k=R.S.stats.kills;R.nextAtk=0;R.shoot();
    return {mh:R.S.mh[id],cd:!!R.S.cd[id],kills:R.S.stats.kills-k,xp:R.S.xp-xp>0&&R.S.xp-xp<=m.xp,coins:R.S.cu-cu>=R.COIN.normal[0]&&R.S.cu-cu<=R.COIN.normal[1],sel:R.sel};});
  eq(r,{kills:1,xp:true,coins:true,cd:true,sel:null});await p.context().close();},
 'Erfahrung: Mehrfach-Levelaufstieg, Rest bleibt, Obergrenze Stufe 50':async(T,eq)=>{
  // Kurve V2 (14.12.2026): Einstieg L1=30, L2=50. Startwert 29 statt 39 (39 ≥ 30 würde schon beim Laden aufsteigen); 100 XP ab L1 = 30+50 → Level 3, Rest 20 (vorher 40 → Level 2, Rest 60)
  const p=await P(T,{lv:1,xp:29});
  const r=await p.evaluate(()=>{const R=__RW;const s=[R.S.lv,R.S.xp];R.addXP(1);const a=[R.S.lv,R.S.xp];R.S.lv=1;R.S.xp=0;R.addXP(100);const b=[R.S.lv,R.S.xp];
    R.S.lv=R.LV_CAP;R.S.xp=5;R.addXP(1e6);return [s,a,b,[R.S.lv,R.S.xp]];});
  eq(r,[[1,29],[2,0],[3,20],[50,0]]);await p.context().close();},
 'XP-Kurve V2: Stichwerte, Summe bis Level 50, Aufstieg genau am Bedarf, Charakterbogen zeigt neuen Bedarf':async(T,eq)=>{
  const p=await P(T);
  const r=await p.evaluate(()=>{const R=__RW,n=R.xpNeed;let sum=0;for(let L=1;L<R.LV_CAP;L++)sum+=n(L);
    R.S.lv=8;R.S.xp=351;R.addXP(0);const a=[R.S.lv,R.S.xp];R.addXP(1);const b=[R.S.lv,R.S.xp];
    R.S.lv=30;R.S.xp=12;R.openSheet('char');const bogen=document.body.innerHTML.includes('Erfahrung 12 / 3960');
    return {w:[1,2,3,4,5,6,7,8,30,49].map(n),sum,a,b,bogen};});
  eq(r,{w:[30,50,70,90,200,240,280,352,3960,10192],sum:176464,a:[8,351],b:[9,0],bogen:true});await p.context().close();},
 'XP-Kurve V2: Ohnmacht-Verlust bleibt bei 5 % / 10 % von 40·Level (alte Basis)':async(T,eq)=>{
  const p=await P(T,{lv:30,xp:3000,hp:500});
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling'),m=R.MOBS[R.sel.type],out=[];
    R.S.xp=3000;R.faint(Object.assign({},m,{tier:'normal'}),R.sel);out.push(3000-R.S.xp);
    R.S.xp=3000;R.S.exh=0;R.faint(Object.assign({},m,{tier:'elite'}),{id:'x'});out.push(3000-R.S.xp);
    R.S.xp=7;R.faint(Object.assign({},m,{tier:'boss'}),{id:'y'});out.push(R.S.xp);return out;});
  eq(r,[60,120,0]);await p.context().close();},
 'XP-Kurve V2: alter Spielstand Lv 30 / 1.100 XP lädt ohne Levelsprung':async(T,eq)=>{
  const p=await P(T,{lv:30,xp:1100,hp:50});
  const r=await p.evaluate(()=>{const R=__RW;R.save();const raw=JSON.parse(localStorage.getItem('ruinwalk_v1'));
    return [R.S.lv,R.S.xp,raw.lv,raw.xp,document.querySelector('#toast').textContent.includes('Erfahrungskurve')];});
  eq(r,[30,1100,30,1100,false]);await p.context().close();},
 'XP-Kurve V2: alter Lv-3-Spielstand mit XP ≥ neuem Bedarf steigt beim Laden einmal korrekt auf':async(T,eq)=>{
  const p=await P(T,{lv:3,xp:100,hp:10,cls:'krieger'});   // alt: 100 < 120 (3·40); neu: 100 ≥ 70 → Level 4, Rest 30 (< 90)
  const r=await p.evaluate(()=>{const R=__RW;R.save();const raw=JSON.parse(localStorage.getItem('ruinwalk_v1'));
    return [R.S.lv,R.S.xp,raw.lv,raw.xp,R.S.hp===R.maxHP(),document.querySelector('#toast').textContent];});
  eq(r.slice(0,5),[4,30,4,30,true]);eq(r[5].includes('Erfahrungskurve wurde angepasst – Level 4 erreicht'),true,r[5]);await p.context().close();
  // Wanderer Lv 4 / 159 XP (alt < 160): 90 → Level 5 (Rest 69 < 200), Hinweis auf Klassenwahl; nach Neuladen kein zweiter Aufstieg
  const q=await P(T,{lv:4,xp:159,cls:'wanderer'});
  const a=await q.evaluate(()=>[__RW.S.lv,__RW.S.xp,document.querySelector('#toast').textContent.includes('Klasse wählen')]);
  await q.evaluate(()=>{__RW.save();location.reload();});await q.waitForFunction(()=>window.__RW&&document.readyState==='complete');
  const b=await q.evaluate(()=>[__RW.S.lv,__RW.S.xp]);
  eq([a,b],[[5,69,true],[5,69]]);await q.context().close();},
 'Monsterangriff: Rüstung senkt höchstens 75 %, Mindestschaden 1':async(T,eq)=>{
  const p=await P(T,{hp:500});
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling'),m=R.MOBS[R.sel.type];R.S.def=1000;T.rand([],.99);const h0=R.S.hp;R.monsterHit(m,R.sel);return [h0-R.S.hp,Math.max(1,Math.ceil(m.max*.25))];});
  eq(r[0],r[1]);await p.context().close();},
 'Schild reduziert den Schaden und wird verbraucht':async(T,eq)=>{
  const p=await P(T,{shield:2,hp:500});
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling'),m=R.MOBS[R.sel.type];T.rand([],.99);R.S.def=0;const h0=R.S.hp;R.monsterHit(m,R.sel);
    const raw=m.max,h=Math.max(1,Math.ceil(raw*.25),raw-R.defense());return [h0-R.S.hp,Math.max(1,Math.round(h*.3)),R.S.shield];});
  eq(r,[r[1]===r[0]?r[0]:-1,r[1],1]);await p.context().close();},
 'Ohnmacht: Leben 30 %, Erfahrung nie negativ, Erschöpfung, Monster erholt sich':async(T,eq)=>{
  const p=await P(T,{xp:7,hp:1});
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling'),m=R.MOBS[R.sel.type];R.S.mh[id]=3;R.faint(m,R.sel);
    return [R.S.hp===Math.round(R.maxHP()*.3),R.S.xp>=0,R.S.exh>Date.now(),R.S.mh[id]===undefined,R.S.shield];});
  eq(r,[true,true,true,true,0]);await p.context().close();},
 'Tödlicher Treffer löst genau eine Ohnmacht aus, Leben bleibt positiv':async(T,eq)=>{
  const p=await P(T,{hp:1});
  const r=await p.evaluate(()=>{const R=__RW,id=T.place('rohling'),m=R.MOBS[R.sel.type];T.rand([],.99);R.S.hp=1;R.S.def=0;const f=R.S.stats.faints||0;R.monsterHit(m,R.sel);return [R.S.hp>0,R.S.stats.faints-f];});
  eq(r,[true,1]);await p.context().close();},
 'Heiltrank: Abklingzeit gilt auch im Inventar, bei vollem Leben nicht verbraucht':async(T,eq)=>{
  const p=await P(T,{hp:10,inv:{trank:3}});
  const r=await p.evaluate(()=>{const R=__RW;R.usePotion();const a=[R.S.inv.trank,R.S.hp>10];R.S.hp=10;R.useItem('trank');const b=R.S.inv.trank;
    R.S.hp=R.maxHP();const c=R.have('trank');return [a,b,c];});
  eq(r,[[2,true],2,2]);await p.context().close();},
 'Klassen und Pfade: alle Wertekombinationen endlich, Fähigkeiten gültig':async(T,eq)=>{
  const p=await T.page({lv:50});
  const bad=await p.evaluate(()=>{const R=__RW,o=[];
    for(const cls of ['krieger','bogen','magier','heiler'])for(const path of ['',...Object.keys(R.PATHS).filter(k=>R.PATHS[k].b===cls)])for(let tier=0;tier<=(path?3:0);tier++){
      Object.assign(R.S,{cls,path,tier});const id=cls+path+tier,C=R.effClass();
      for(const f of [R.maxHP(),R.atk(),R.defense(),R.critCh(),C.dmg,C.range,C.cd,C.en])if(!isFinite(f)||f<0)o.push('wert '+id);
      if(R.critCh()>.75)o.push('krit '+id);const seen=new Set();
      for(const s of C.sk||[]){if(seen.has(s.id))o.push('skill doppelt '+id+s.id);seen.add(s.id);if(!(s.lv>0&&s.en>0&&s.cd>0&&s.n&&s.i))o.push('skill '+id+s.id);}}
    return o;});
  eq(bad,[]);await p.context().close();},
 'Gebietsbosse: Spezialangriffe konsistent':async(T,eq)=>{
  const p=await T.page({lv:1});
  const bad=await p.evaluate(()=>{const R=__RW,o=[];const areas=Object.keys(R.MOBS).filter(k=>R.MOBS[k].tier==='area');if(!areas.length)o.push('keine Gebietsbosse');
    for(const k of areas){const m=R.MOBS[k];if(!(m.hp>0&&m.max>=m.min))o.push('werte '+k);}return o;});
  eq(bad,[]);await p.context().close();}
};
