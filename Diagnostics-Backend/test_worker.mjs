import test from "node:test";
import assert from "node:assert/strict";
import {DatabaseSync} from "node:sqlite";
import {readFileSync} from "node:fs";
import worker,{signToken,tokenDigest,ingest,cleanup,LIMITS,validateEnvelope} from "./worker.mjs";
// Real in-memory SQLite. D1 binding shim only abstracts transport and method
// names. No network, production credentials, external storage, or paid calls.
const NOW=Date.parse("2026-12-25T16:00:00Z");
const KEY="11".repeat(32), ID="aa".repeat(16), NONCE="bb".repeat(32);
const OTHER="cc".repeat(16), OTHER_NONCE="dd".repeat(32);
const token=await signToken(ID,NONCE,KEY), otherToken=await signToken(OTHER,OTHER_NONCE,KEY);
const digest=await tokenDigest(token), otherDigest=await tokenDigest(otherToken);
function fixture() {
  const sqlite=new DatabaseSync(":memory:");
  sqlite.exec("PRAGMA foreign_keys=ON;"+readFileSync(new URL("./schema.sql",import.meta.url),"utf8"));
  const register=sqlite.prepare("INSERT INTO installs(install_id,token_sha256,created_at) VALUES (?,?,?)");
  register.run(ID,digest,Math.floor(NOW/1000)-3000);
  register.run(OTHER,otherDigest,Math.floor(NOW/1000)-3000);
  let queries=0;
  const db={prepare(sql) {queries++; return {bind(...args){return {
    async first(){return sqlite.prepare(sql).get(...args)??null},
    async run(){const r=sqlite.prepare(sql).run(...args);return {success:true,meta:{changes:r.changes}}}
  }}}}};
  const env={DIAGNOSTICS_DB:db,DIAGNOSTICS_SIGNING_KEY:KEY};
  return {sqlite,env,queries:()=>queries};
}
const id = n=>n.toString(16).padStart(32,"0");
function payload(n=1, when=NOW, install=ID) {return {
  schema:1,install_id:install,batch_id:id(n),game_version:"0.1.99",
  os:"Windows",os_version:"10.0.22631",device_model:"System Product Name",cpu:"Intel Core i7-4790",cpu_threads:8,gpu:"Intel HD Graphics 4600",ram_mb:16384,rendering_method:"gl_compatibility",
  samples:[{timestamp_utc:new Date(when).toISOString(),kind:"summary",mode:"host",ui:"chest",
    frame_p50_ms:16.67,frame_p95_ms:34.1,frame_max_ms:106,physics_p95_ms:10.0,
    spikes:2,draw_calls:871,chunks:49,mesh_ms:83.6,queue:6,drops:15,mobs:2,players:3,water:17,phase:"mesh",phase_ms:83.6}]
}};
function request(e,t=token,{method="POST",path="/v1/ingest",headers={},body,...extra}={}) {
  return new Request("https://diagnostics.invalid"+path,{method,headers:{"Content-Type":"application/json","Authorization":"Bearer "+t,...headers},...(method!=="GET"?{body:body??JSON.stringify(e)}:{}),...extra});
}
const count = db=>db.prepare("SELECT count(*) AS n FROM batches").get().n;
test("upload-only entry and strict response privacy",async()=>{
  const {env,sqlite}=fixture();
  assert.equal((await worker.fetch(request(payload(),token,{method:"GET"}),env)).status,404);
  assert.equal((await ingest(request(payload(),token,{path:"/v1/ingest?token=x"}),env,NOW)).status,404);
  assert.equal((await ingest(request(payload(),token,{path:"/admin"}),env,NOW)).status,404);
  const res=await ingest(request(payload()),env,NOW);
  assert.equal(res.status,202);assert.deepEqual(await res.json(),{ok:true});assert.equal(res.headers.get("cache-control"),"no-store");
  const row=sqlite.prepare("SELECT * FROM batches").get();
  assert.equal(row.install_id,ID);assert.equal(row.version,"0.1.99");
  assert.equal(JSON.parse(row.samples_json)[0].frame_max_ms,106);
  assert.equal(JSON.parse(row.hardware_json).cpu,"Intel Core i7-4790");
  const dump=JSON.stringify(row);assert.ok(!dump.includes(token)&&!dump.includes(digest)&&!dump.includes("diagnostics.invalid"));
  assert.equal(count(sqlite),1);
});
test("reject fake/missing token before D1, reject cross-install and revoked",async()=>{
  const f=fixture();const q0=f.queries();
  assert.equal((await ingest(request(payload(),"fake"),f.env,NOW)).status,401);
  assert.equal((await ingest(request(payload(),"v1."+NONCE+"."+"00".repeat(32)),f.env,NOW)).status,401);
  assert.equal((await ingest(request(payload(1,NOW,OTHER),token),f.env,NOW)).status,401);
  assert.equal(f.queries(),q0);
  // Even a valid HMAC is insufficient without a matching registered token hash.
  const neverRegistered=await signToken(ID,"ff".repeat(32),KEY);
  assert.equal((await ingest(request(payload(),neverRegistered),f.env,NOW)).status,401);
  f.sqlite.prepare("UPDATE installs SET revoked_at=? WHERE install_id=?").run(Math.floor(NOW/1000),ID);
  assert.equal((await ingest(request(payload()),f.env,NOW)).status,401);
  assert.equal(count(f.sqlite),0);
});
test("reject unknown keys, raw data, invalid timestamps and metrics, size/content type",async()=>{
  const f=fixture();const cases=[
    e=>e.client_ip="10.0.0.5", e=>e.hostname="Cleber-PC", e=>e.serial="ABC123", e=>e.chat="hello",
    e=>e.samples[0].path="C:\\Users\\Cleber", e=>e.samples[0].player_name="Davi",
    e=>e.samples[0].frame_p95_ms=-1,e=>e.samples[0].frame_p95_ms=999999,e=>e.samples[0].players=9,
    e=>e.samples[0].frame_p50_ms=100,e=>e.samples[0].mode="secret",e=>e.samples[0].phase="path",
    e=>e.cpu="C:\\Users\\Cleber", e=>e.os_version="user@example.com", e=>e.samples[0].timestamp_utc="2026-02-31T00:00:00Z",
    e=>e.samples[0].timestamp_utc=new Date(NOW-601000).toISOString(),e=>e.samples[0].timestamp_utc=new Date(NOW+121000).toISOString(),
    e=>e.samples=Array.from({length:13},()=>e.samples[0]),e=>e.samples=[],e=>delete e.gpu,e=>e.schema=2
  ];
  for(const mutate of cases){let e=payload();mutate(e);const r=await ingest(request(e),f.env,NOW);assert.equal(r.status,400,mutate.toString())}
  assert.equal((await ingest(request(payload(),token,{headers:{"Content-Type":"text/plain"}}),f.env,NOW)).status,415);
  assert.equal((await ingest(request(payload(),token,{headers:{"Content-Encoding":"gzip"}}),f.env,NOW)).status,415);
  assert.equal((await ingest(request(payload(),token,{body:"{not JSON"}),f.env,NOW)).status,400);
  assert.equal((await ingest(request(payload(),token,{body:"x".repeat(16385)}),f.env,NOW)).status,413);
  assert.equal((await ingest(request(payload(),token,{headers:{"Content-Length":"999999"}}),f.env,NOW)).status,413);
  const stream=new ReadableStream({start(c){c.enqueue(new Uint8Array(9000));c.enqueue(new Uint8Array(9000));c.close()}});
  assert.equal((await ingest(request(payload(),token,{body:stream,duplex:"half"}),f.env,NOW)).status,413);
  assert.equal(count(f.sqlite),0);assert.equal(f.queries(),0);
});
test("idempotence, per-install rate, concurrency, daily caps",async()=>{
  const f=fixture();
  const [a,b]=await Promise.all([ingest(request(payload(1)),f.env,NOW),ingest(request(payload(2)),f.env,NOW)]);
  assert.deepEqual([a.status,b.status].sort(),[202,429]);assert.equal(count(f.sqlite),1);
  const first=f.sqlite.prepare("SELECT batch_id FROM batches").get().batch_id;
  const retry=payload();retry.batch_id=first;
  assert.equal((await ingest(request(retry),f.env,NOW)).status,200);
  assert.equal(count(f.sqlite),1);
  const state=f.sqlite.prepare("SELECT daily_accepted,last_received FROM installs WHERE install_id=?").get(ID);
  assert.equal(state.daily_accepted,1);
  const tooEarly=await ingest(request(payload(3,NOW+59000)),f.env,NOW+59000);
  assert.equal(tooEarly.status,429);assert.equal(tooEarly.headers.get("retry-after"),"120");
  assert.equal((await ingest(request(payload(3,NOW+60000)),f.env,NOW+60000)).status,202);
  assert.equal((await ingest(request(payload(1,NOW,OTHER),otherToken),f.env,NOW)).status,202,"separate installs independent");
  f.sqlite.prepare("UPDATE installs SET daily_accepted=? WHERE install_id=?").run(LIMITS.dailyInstall,ID);
  assert.equal((await ingest(request(payload(4,NOW+120000)),f.env,NOW+120000)).status,429,"daily per install hard cap");
  const day=Math.floor(NOW/86400000);
  f.sqlite.prepare("UPDATE global_daily_quota SET accepted=? WHERE utc_day=?").run(LIMITS.dailyGlobal,day);
  assert.equal((await ingest(request(payload(2,NOW+120000,OTHER),otherToken),f.env,NOW+120000)).status,429,"daily global hard cap");
  const tomorrow=NOW+86400000;
  assert.equal((await ingest(request(payload(5,tomorrow)),f.env,tomorrow)).status,202,"day resets");
  assert.equal(f.sqlite.prepare("SELECT daily_accepted FROM installs WHERE install_id=?").get(ID).daily_accepted,1);
  f.sqlite.prepare("UPDATE installs SET revoked_at=? WHERE install_id=?").run(Math.floor(tomorrow/1000),ID);
  assert.equal((await ingest(request(payload(5,tomorrow)),f.env,tomorrow)).status,401,"revocation overrides retry");
});
test("retention deletes only expired data and no credentials from payload",async()=>{
  const f=fixture();
  const old=NOW-8*86400000;
  assert.equal((await ingest(request(payload(1,old)),f.env,old)).status,202);
  assert.equal((await ingest(request(payload(2,NOW)),f.env,NOW)).status,202);
  await cleanup(f.env,NOW);
  assert.equal(count(f.sqlite),1);
  assert.equal(f.sqlite.prepare("SELECT batch_id FROM batches").get().batch_id,id(2));
  assert.equal(f.sqlite.prepare("SELECT count(*) AS n FROM installs").get().n,2);
  assert.equal(f.sqlite.prepare("SELECT count(*) AS n FROM global_daily_quota").get().n,1);
  let job;worker.scheduled(null,f.env,{waitUntil(p){job=p}});await job;
});
test("server failure generic, no secret or backend error leakage",async()=>{
  const f=fixture();f.env.DIAGNOSTICS_DB={prepare(){throw Error("secret database path /home/user")}};
  const r=await ingest(request(payload()),f.env,NOW);
  assert.equal(r.status,503);assert.deepEqual(await r.json(),{error:"unavailable"});
  const r2=await ingest(request(payload()),{DIAGNOSTICS_DB:f.env.DIAGNOSTICS_DB},NOW);
  assert.equal(r2.status,503);
});
test("current client contract variants",()=>{
  const e=payload();
  e.os="Android";e.device_model="Samsung SM-A556E";e.rendering_method="mobile";
  e.samples[0].kind="spike";e.samples[0].mode="connecting";e.samples[0].ui="other";e.samples[0].phase="stream_slice";
  assert.equal(validateEnvelope(e,NOW),true);
});
test("installation enrollment hard cap and revoked slot recovery",()=>{
  const f=fixture();const add=f.sqlite.prepare("INSERT INTO installs(install_id,token_sha256,created_at) VALUES(?,?,?)");
  for(let i=1;i<=6;i++)add.run(id(i),digest,Math.floor(NOW/1000));
  assert.throws(()=>add.run(id(9),digest,Math.floor(NOW/1000)),/installation limit/);
  f.sqlite.prepare("UPDATE installs SET revoked_at=? WHERE install_id=?").run(Math.floor(NOW/1000),ID);
  add.run(id(9),digest,Math.floor(NOW/1000));
  assert.throws(()=>f.sqlite.prepare("UPDATE installs SET revoked_at=NULL WHERE install_id=?").run(ID),/installation limit/);
});
