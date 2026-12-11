/* Attrappe der Supabase-Schnittstellen (Auth + die genutzten Datenbankfunktionen) für die Authentifizierungstests.
   Bildet das Verhalten des echten Projekts nach (Fehlercodes wie GoTrue/PostgREST), ohne Netzwerk. */
const KEY='sb_publishable_jmyPWZWX99qemJRyGh7Beg_lVDaNj4t';
const SYM='!@#$%^&*()_+-=[]{};\':"\\|<>?,./`~';
module.exports=function fake(){
  const st={users:[],tokens:{},refresh:{},chars:[],calls:[],mails:[],n:0,offline:false,failCreate:0,failList:false,failGet:false,saveFail:null,dropResponse:false,saves:[],moves:[],tamper:null,afterList:null,keyOk:true};
  const uid=()=>'00000000-0000-4000-8000-'+String(++st.n).padStart(12,'0');
  /* Quests (Paket 2/3a/3b, nachgebildet nach supabase/schema.sql: quest_state, quest_aktivieren, quest_complete, quest_nach_speichern).
     Katalog und Rotation sind TESTWERTE der Attrappe (keine Spielinhalte), genau an den Servergrenzen vom 10.12.2026 (quest_belohnung_grenzen). Serverzeit: qday 12:00 UTC + qoff (ms). */
  st.qdefs=[
    {quest_key:'tg:jagd',version:1,bereich:'tag',ziele:[{typ:'kills',basis:5,faktor:[1,1,1.5,2,2],text:'Monster besiegen'}],belohnung:{xp:[20,70,120,180,250],kupfer:[20,24,40,60,90]},texte:{titel:'Jagdtag',text:'Besiege ein paar Monster.'}},
    {quest_key:'tg:holz',version:1,bereich:'tag',ziele:[{typ:'col.holz',basis:4}],belohnung:{kupfer:20,items:{trank:2}},texte:{titel:'Holz fürs Lager'}},
    {quest_key:'wo:wanderung',version:1,bereich:'woche',ziele:[{typ:'walk',basis:3000},{typ:'kt.elite',basis:2}],belohnung:{xp:[110,380,650,970,1350],kupfer:[110,130,220,320,490],items:{rune0:1}},texte:{titel:'Lange Wanderung'}}];
  st.rot={tag:[{quest_key:'tg:jagd',version:1},{quest_key:'tg:holz',version:1}],woche:[{quest_key:'wo:wanderung',version:1}]};
  st.qday='2026-12-08';st.qweek='2026-12-07';st.qoff=0;st.q={};st.abgleich=true;st.qMissing=false;st.qFail=null;
  const QK=['kills','kt.normal','kt.rare','kt.elite','kt.boss','kt.area','walk'];
  const qt=()=>Date.parse(st.qday+'T12:00:00Z')+st.qoff,iso=ms=>new Date(ms).toISOString();
  const pstart=d=>Date.parse(d+'T08:00:00Z'),addD=(d,n)=>new Date(Date.parse(d+'T00:00:00Z')+n*864e5).toISOString().slice(0,10);
  st.qc=id=>st.q[id]||(st.q[id]={conf:null,quests:[],rewards:[]});
  const stufe=lv=>lv>=38?5:lv>=26?4:lv>=16?3:lv>=8?2:1;
  const rstat=g=>qt()>g.bis?(g.status==='im_spielstand'?'endgueltig':g.status==='offen'?'verfallen':g.status):g.status;
  const qexpire=q=>{for(const x of q.quests)if((x.status==='aktiv'||x.status==='abschlussbereit')&&qt()>=pstart(addD(x.inst.slice(2),x.key.startsWith('tg:')?1:7)))x.status='verfallen';};
  /* quest_nach_speichern (vereinfacht: ohne Ratenbegrenzung) + Gutschriftfristen + Abgleich offen <-> im_spielstand über p_data.qrid wie schema.sql (Paket 3d, Q4):
     nur Strings bis 160 Byte aus den letzten 1000 Einträgen, auch im Testmodus, nur bei mindestens 1 s Restfrist; endgueltig/verfallen nie zurück.
     st.abgleich=false bildet den Stand vor Q4 nach (Q3 + 3c ohne 3d). Standard: an. */
  const qsave=(c,d)=>{const q=st.qc(c.id);
    if(d.test!==true){const s0=d.stats||{},z=Object.assign({},q.conf?q.conf.zaehler:{});
      const val=k=>{const [a,b]=k.split('.');const v=b?((s0[a]||{})[b]):s0[a];return Number.isFinite(v)&&v>=0?Math.floor(v):null;};
      const keys=new Set(QK);for(const a of ['col','nodes','crafted'])for(const b in (s0[a]||{}))keys.add(a+'.'+b);
      for(const k of keys){const v=val(k);if(v!==null&&v>(z[k]||0))z[k]=v;}
      q.conf={level:Math.max(q.conf?q.conf.level:1,Math.min(50,Math.max(1,Math.floor(+d.lv||1)))),zaehler:z};}
    const ql=Array.isArray(d.qrid)?d.qrid.slice(-1000).filter(x=>typeof x==='string'&&Buffer.byteLength(x)<=160):[];
    for(const g of q.rewards){
      if(st.abgleich&&(g.status==='offen'||g.status==='im_spielstand')&&g.bis>qt()+1000)g.status=ql.includes(g.rid)?'im_spielstand':'offen';
      g.status=rstat(g);}};
  const J=(route,status,body)=>route.fulfill({status,contentType:'application/json',body:JSON.stringify(body)});
  const user=u=>({id:u.id,email:u.email,email_confirmed_at:u.confirmed?'2026-11-13T10:00:00Z':null,user_metadata:{username:u.username}});
  const b64=o=>Buffer.from(JSON.stringify(o)).toString('base64url');
  const issue=u=>{const n=++st.n,at='at-'+b64({alg:'HS256',typ:'JWT'})+'.'+b64({sub:u.id,role:'authenticated',session_id:'s'+n,amr:[{method:st.amrMethod||'password',timestamp:Math.floor(Date.now()/1000)}]})+'.sig'+n,rt='rt-'+n;st.tokens[at]=u.id;st.refresh[rt]=u.id;return {access_token:at,refresh_token:rt,expires_in:3600,token_type:'bearer',user:user(u)};};
  const who=h=>{const m=/^Bearer (.+)$/.exec(h.authorization||'');return m&&st.tokens[m[1]]?st.users.find(u=>u.id===st.tokens[m[1]]):null;};
  const strong=p=>p.length>=8&&/[a-z]/.test(p)&&/[A-Z]/.test(p)&&/[0-9]/.test(p)&&[...p].some(c=>SYM.includes(c));
  const rows=u=>st.chars.filter(c=>c.account===u.id).sort((a,b)=>a.slot-b.slot).map(c=>({character_id:c.id,slot_number:c.slot,character_name:c.name,character_class:c.cls||'wanderer',level:c.level||1,version:c.version,last_played:null,locked:!!c.locked}));
  st.install=async page=>page.route(/\.supabase\.co/,async route=>{
    const req=route.request(),url=new URL(req.url()),h=req.headers(),path=url.pathname,m=req.method();
    let body={};try{body=JSON.parse(req.postData()||'{}');}catch(e){}
    st.calls.push({m,path,q:url.search,h,body});
    if(st.offline)return route.abort();
    if(h.apikey!==KEY)return J(route,401,{message:'Invalid API key'});
    if(path==='/auth/v1/signup'){
      if(!/^[A-Za-z0-9_]{3,20}$/.test((body.data||{}).username||''))return J(route,500,{error_code:'unexpected_failure',msg:'Database error saving new user'});
      if(!strong(body.password||''))return J(route,422,{error_code:'weak_password',msg:'Password should be stronger'});
      let u=st.users.find(x=>x.email===body.email);
      if(!u){u={id:uid(),email:body.email,password:body.password,username:body.data.username,confirmed:false};st.users.push(u);st.mails.push({type:'signup',email:u.email});}
      return J(route,200,user(u));            // existierende Adresse: gleiche Antwort (keine Preisgabe)
    }
    if(path==='/auth/v1/resend'){st.mails.push({type:'resend',email:body.email});return J(route,200,{});}
    if(path==='/auth/v1/recover'){st.mails.push({type:'recover',email:body.email});return J(route,200,{});}
    if(path==='/auth/v1/token'&&url.searchParams.get('grant_type')==='password'){
      const u=st.users.find(x=>x.email===body.email&&x.password===body.password);
      if(!u)return J(route,400,{error_code:'invalid_credentials',msg:'Invalid login credentials'});
      if(!u.confirmed)return J(route,400,{error_code:'email_not_confirmed',msg:'Email not confirmed'});
      return J(route,200,issue(u));}
    if(path==='/auth/v1/token'&&url.searchParams.get('grant_type')==='refresh_token'){
      if(st.failRefresh==='net')return route.abort();if(st.failRefresh)return J(route,st.failRefresh,{});
      const id=st.refresh[body.refresh_token];if(!id)return J(route,400,{error_code:'refresh_token_not_found',msg:'Invalid Refresh Token'});
      delete st.refresh[body.refresh_token];return J(route,200,issue(st.users.find(u=>u.id===id)));}
    if(path==='/auth/v1/logout'){const m2=/^Bearer (.+)$/.exec(h.authorization||'');if(m2)delete st.tokens[m2[1]];return route.fulfill({status:204});}
    if(path==='/auth/v1/user'&&m==='GET'){const u=who(h);if(u)return J(route,200,user(u));const tk=/^Bearer (.+)$/.exec(h.authorization||'');return tk&&st.tokens[tk[1]]?J(route,403,{error_code:'user_not_found',msg:'User from sub claim in JWT does not exist'}):J(route,401,{error_code:'bad_jwt',msg:'invalid JWT'});}
    if(path==='/auth/v1/user'&&m==='PUT'){const u=who(h);if(!u)return J(route,401,{error_code:'bad_jwt',msg:'invalid JWT'});
      if(!strong(body.password||''))return J(route,422,{error_code:'weak_password',msg:'weak'});
      if(body.password===u.password)return J(route,422,{error_code:'same_password',msg:'same'});
      u.password=body.password;return J(route,200,user(u));}
    if(path==='/rest/v1/rpc/username_available')return J(route,200,/^[A-Za-z0-9_]{3,20}$/.test(body.p_name)&&!st.users.some(u=>u.username.toLowerCase()===String(body.p_name).toLowerCase()));
    const u=who(h);
    if(path==='/rest/v1/rpc/delete_account'){st.delCalls=(st.delCalls||0)+1;
      if(!u)return J(route,401,{code:'PGRST301',message:'JWT expired'});
      const o=st.del||{};if(o.mode==='net_before')return route.abort();
      if(o.mode==='reauth')return J(route,403,{code:'PT403',message:'reauth_required'});
      if(o.mode==='500')return J(route,500,{message:'boom'});
      if(String(body.p_confirm).toLowerCase()!==u.username.toLowerCase())return J(route,400,{code:'22023',message:'confirm_mismatch'});
      st.users=st.users.filter(x=>x.id!==u.id);for(const c of st.chars)if(c.account===u.id)delete st.q[c.id];st.chars=st.chars.filter(c=>c.account!==u.id);
      if(o.mode==='net_after')return route.abort();
      return route.fulfill({status:204});}
    if(path.startsWith('/rest/v1/')&&!u)return J(route,401,{code:'PGRST301',message:'JWT expired'});
    if(path==='/rest/v1/rpc/touch_login')return route.fulfill({status:204});
    if(path==='/rest/v1/profiles')return J(route,200,[{account_id:u.id,username:u.username,created_at:'2026-11-13T10:00:00Z'}]);
    if(path==='/rest/v1/account_entitlements')return J(route,200,[]);
    if(path==='/rest/v1/rpc/list_characters'){
      if(st.failList)return J(route,500,{message:'boom'});
      const out=rows(u);if(st.afterList){const f=st.afterList;st.afterList=null;f(u);}return J(route,200,out);}
    if(path==='/rest/v1/characters'&&m==='GET'){
      if(st.failGet)return J(route,500,{message:'boom'});
      const id=(/^eq\.(.+)$/.exec(url.searchParams.get('character_id')||'')||[])[1];
      if(!id&&!url.searchParams.get('character_id'))return J(route,200,st.chars.filter(c=>c.account===u.id&&!c.locked).map(c=>({character_id:c.id,slot_number:c.slot,character_name:c.name,level:c.level,character_data:c.data,version:c.version})));
      let out=st.chars.filter(c=>c.id===id&&c.account===u.id&&!c.locked).map(c=>({character_id:c.id,account_id:c.account,slot_number:c.slot,character_name:c.name,version:c.version,character_data:c.data}));
      if(st.tamper)out=st.tamper(out);return J(route,200,out);}
    if(path==='/rest/v1/rpc/save_character'){
      st.saves.push({t:Date.now(),body});
      if(st.saveFail){const sf=st.saveFail;if(sf==='net')return route.abort();return J(route,sf,{message:'boom'});}
      const c=st.chars.find(x=>x.id===body.p_id&&x.account===u.id);
      if(!c)return J(route,409,{code:'PT409',message:'version_conflict'});
      if(c.slot===3&&c.locked)return J(route,403,{code:'PT403',message:'character_locked'});
      if(!body.p_data||typeof body.p_data!=='object'||!Object.keys(body.p_data).length)return J(route,400,{code:'22023',message:'invalid_data'});
      if(c.version!==body.p_expected_version)return J(route,409,{code:'PT409',message:'version_conflict'});
      c.data=Object.assign({},body.p_data,{cid:c.id});c.version++;c.level=body.p_data.lv;qsave(c,c.data);
      if(st.dropResponse){st.dropResponse=false;return route.abort();}
      return J(route,200,c.version);}
    if(path==='/rest/v1/rpc/move_character'){
      st.moves.push(body);
      const c=st.chars.find(x=>x.id===body.p_id&&x.account===u.id);
      if(!c)return J(route,404,{code:'PT404',message:'not_found'});
      if(![1,2].includes(body.p_target))return J(route,400,{code:'22023',message:'invalid_slot'});
      if(c.slot!==3)return J(route,400,{code:'22023',message:'move_not_allowed'});
      if(st.chars.some(x=>x.account===u.id&&x.slot===body.p_target))return J(route,409,{code:'PT409',message:'slot_occupied'});
      c.slot=body.p_target;c.version++;c.locked=false;return J(route,200,c.version);}
    if(/^\/rest\/v1\/rpc\/quest_(state|aktivieren|complete)$/.test(path)||path==='/rest/v1/quest_defs'){
      st.qcalls=(st.qcalls||0)+1;
      if(st.qMissing)return J(route,404,{code:'PGRST202',message:'Could not find the function '+path.split('/').pop()+' in the schema cache'});
      if(st.qFail==='net')return route.abort();if(st.qFail)return J(route,st.qFail,{message:'boom'});
      if(path==='/rest/v1/quest_defs')return J(route,200,st.qdefs.filter(d=>/in\.\(tag,woche\)/.test(url.searchParams.get('bereich')||'')?['tag','woche'].includes(d.bereich):true));
      const fn=path.split('_').pop(),c=st.chars.find(x=>x.id===body.p_character&&x.account===u.id);
      const NF=()=>J(route,404,{code:'PT404',message:'not_found',details:null,hint:null});
      if(!c)return NF();
      if(fn==='state'&&c.slot===3&&c.locked)return J(route,403,{code:'PT403',message:'character_locked'});
      if(fn!=='state'&&((c.slot===3&&c.locked)||(c.data&&c.data.test===true)))return NF();
      const q=st.qc(c.id),t=qt(),per={tag:{datum:st.qday,start:iso(pstart(st.qday)),ende:iso(pstart(addD(st.qday,1)))},woche:{datum:st.qweek,start:iso(pstart(st.qweek)),ende:iso(pstart(addD(st.qweek,7)))}};
      const row=x=>({quest_key:x.key,inst_key:x.inst,version:x.version,status:x.status,periode_datum:x.inst.slice(2),stufe:x.stufe,menge_soll:x.menge,start_stand:x.start,npc_ref:null,aktiviert_am:iso(t),abgeschlossen_am:null});
      const grow=g=>({rid:g.rid,belohnung:g.belohnung,status:rstat(g),gueltig_bis:iso(g.bis)});
      /* quest_state wie schema.sql nach Q4 (Paket 3d, B4): quests nur der laufenden Tages-/Wochenperiode, gutschriften nur mit gueltig_bis > Serverzeit − 14 Tage,
         aktivierung = {tag_woche, grund} (Testmodus: testmodus, ohne bestätigtes Level: level_unconfirmed). st.abgleich=false bildet den Stand vor Q4 nach. */
      const tm=!!(c.data&&(c.data.test===true||c.data.test==='true')),q4=st.abgleich;
      if(fn==='state')return J(route,200,{server_zeit:iso(t),perioden:per,rotation:st.rot,
        aktivierung:q4?{tag_woche:!tm&&!!q.conf,grund:tm?'testmodus':!q.conf?'level_unconfirmed':null}:{tag_woche:false,grund:'gesperrt_bis_paket_3'},stufe:q.conf?stufe(q.conf.level):null,
        bestaetigt:q.conf?{level:q.conf.level,zaehler:q.conf.zaehler,story_done:[]}:null,events:[],
        quests:q.quests.filter(x=>!q4||x.inst===(x.key.startsWith('tg:')?'d:'+st.qday:'w:'+st.qweek)).map(row),
        gutschriften:q.rewards.filter(g=>!q4||g.bis>t-14*864e5).map(grow)});
      if(fn==='aktivieren'){
        if(!q.conf||q.conf.level==null)return J(route,409,{code:'PT409',message:'level_unconfirmed'});
        qexpire(q);const s=stufe(q.conf.level);let n=0;
        for(const [typ,dat,pre] of [['tag',st.qday,'d:'],['woche',st.qweek,'w:']])for(const r of st.rot[typ]){
          const inst=pre+dat;if(q.quests.some(x=>x.key===r.quest_key&&x.inst===inst))continue;
          const d=st.qdefs.find(x=>x.quest_key===r.quest_key&&x.version===r.version),menge={},start={};
          for(const z of d.ziele){const m=z.faktor?Math.max(1,Math.ceil(z.basis*z.faktor[s-1])):z.basis;menge[z.typ]=Math.max(menge[z.typ]||0,m);start[z.typ]=q.conf.zaehler[z.typ]||0;}
          q.quests.push({key:r.quest_key,inst,version:r.version,status:'aktiv',stufe:s,menge,start});n++;}
        return J(route,200,{server_zeit:iso(t),stufe:s,neu:n,tag:st.qday,woche:st.qweek});}
      qexpire(q);
      const x=q.quests.find(y=>y.key===body.p_quest_key&&y.inst===body.p_inst_key);
      if(!x||!/^(tg|wo):/.test(x.key))return NF();
      const rid=x.key+'|'+x.inst;
      if(x.status==='verfallen')return J(route,200,{quest_status:'verfallen',rid});
      if(x.status!=='abgeschlossen'){
        const z=q.conf?q.conf.zaehler:null;
        if(!z||Object.keys(x.menge).some(k=>(z[k]||0)-(x.start[k]||0)<x.menge[k]))return J(route,409,{code:'PT409',message:'quest_not_ready'});
        x.status='abgeschlossen';}
      if(!q.rewards.some(g=>g.rid===rid)){const d=st.qdefs.find(y=>y.quest_key===x.key&&y.version===x.version).belohnung,o={};
        for(const k of ['xp','kupfer'])if(d[k]!==undefined)o[k]=Array.isArray(d[k])?d[k][x.stufe-1]:d[k];if(d.items)o.items=d.items;
        q.rewards.push({rid,belohnung:o,status:'offen',bis:t+14*864e5});}
      const g=q.rewards.find(y=>y.rid===rid);
      return J(route,200,{quest_status:'abgeschlossen',rid,belohnung:g.belohnung,status:g.status,gueltig_bis:iso(g.bis)});}
    if(path==='/rest/v1/rpc/create_character'){
      if(st.failCreate)return J(route,st.failCreate,{message:'boom'});
      if(!u.confirmed)return J(route,403,{code:'PT403',message:'email_not_verified'});
      if(st.chars.some(c=>c.account===u.id&&c.slot===body.p_slot))return J(route,409,{code:'23505',message:'duplicate key value violates unique constraint'});
      const c={id:uid(),account:u.id,slot:body.p_slot,name:body.p_name,data:body.p_data,cls:body.p_data.cls,level:body.p_data.lv,version:1};
      st.chars.push(c);return J(route,200,[{character_id:c.id,version:1}]);}
    return J(route,404,{message:'unbekannt '+path});
  });
  st.confirm=email=>{st.users.find(u=>u.email===email).confirmed=true;};
  st.addUser=(email,password,username,confirmed=true)=>{const u={id:uid(),email,password,username,confirmed};st.users.push(u);return u;};
  st.expireAccess=()=>{st.tokens={};};
  st.KEY=KEY;
  return st;
};
