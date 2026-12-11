/* Selbsttest der Netzsperre (tests/harness.js, NET_ARGS): Testbrowser dürfen keinen echten Server erreichen – auch nicht mit Anfragen,
   die Playwright-Routen nicht mehr abfangen (keepalive beim Schließen einer Seite). Prüft nur lokale Namen, keine externe Adresse. */
const H=require('../harness');
module.exports={
 'Netzsperre: Browser ohne Proxy, kein Hostname außer 127.0.0.1/localhost wird aufgelöst':async(T,eq)=>{
  eq(H.NET_ARGS.includes('--no-proxy-server'),true,'kein Proxy (sonst löst der Proxy die Namen auf und die Sperre greift nicht)');
  eq(H.NET_ARGS.some(a=>/^--host-resolver-rules=MAP \* ~NOTFOUND(,|$)/.test(a)),true,'alle Namen gesperrt');
  const ctx=await T.browser.newContext();const p=await ctx.newPage();   // bewusst ohne Routen
  await p.goto(T.url+'/tests/leaflet-stub.js');const port=new URL(T.url).port;
  const r=await p.evaluate(async port=>{const f=u=>fetch(u,{mode:'no-cors',keepalive:true}).then(()=>'ok',()=>'gesperrt');
    return [await f('http://127.0.0.1:'+port+'/tests/leaflet-stub.js'),await f('http://rw-netzsperre.localhost:'+port+'/tests/leaflet-stub.js')];},port);
  eq(r,['ok','gesperrt'],'Testserver erreichbar, jeder andere Name (hier ein Loopback-Name) nicht auflösbar');
  await ctx.close();},
};
