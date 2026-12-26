// Reino Goblin diagnostics. Upload only; never return stored information.
// Intentionally no third-party dependencies and no console logging.
export const LIMITS = Object.freeze({
  bytes: 16 * 1024, samples: 12, minGapSeconds: 60,
  dailyInstall: 300, dailyGlobal: 1000, retentionSeconds: 7 * 86400,
  maxAgeMs: 600000, maxFutureMs: 120000, maxInstalls: 8
});
const VERSION = /^\d{1,4}\.\d{1,4}\.\d{1,4}$/;
const HEX32 = /^[a-f0-9]{32}$/;
const HEX64 = /^[a-f0-9]{64}$/;
const TOKEN = /^v1\.([a-f0-9]{64})\.([a-f0-9]{64})$/;
// Hardware models only; reject paths, addresses, control chars and arbitrary JSON.
const MODEL = /^[\p{L}\p{N} .+(),_\-®™]*$/u;
const UTC = /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d{1,3})?Z$/;
const OS = new Set(["Windows","Linux","macOS","Android","Other"]);
const RENDER = new Set(["gl_compatibility","mobile","forward_plus","unknown"]);
const MODE = new Set(["solo","host","guest","connecting"]);
const UI = new Set(["menu","inventory","chest","furnace","commands","none","other"]);
const KIND = new Set(["summary","spike"]);
const PHASE = new Set(["lan","lan_mobs","lan_save","solo_save","lan_drops","mesh","mesh_commit","stream_slice","stream","water","drops","mobs","goblin","hud","inventory","storage","none"]);
const DECIMAL_FIELDS = ["frame_p50_ms","frame_p95_ms","frame_max_ms","physics_p95_ms","mesh_ms","phase_ms"];
const COUNT_MAX = {spikes:1000000,draw_calls:1000000,chunks:1000000,queue:1000000,drops:1000000,mobs:1000000,players:8,water:1000000};
const SAMPLE_KEYS = ["timestamp_utc","kind","mode","ui","phase",...DECIMAL_FIELDS,...Object.keys(COUNT_MAX)];
const ENVELOPE_KEYS = ["schema","install_id","batch_id","game_version","os","os_version","device_model","cpu","cpu_threads","gpu","ram_mb","rendering_method","samples"];
const encoder = new TextEncoder();
const decoder = new TextDecoder("utf-8",{fatal:true});
const exactKeys = (v, keys) => v !== null && typeof v === "object" && !Array.isArray(v) && Object.keys(v).length === keys.length && keys.every(k=>Object.hasOwn(v,k));
const int = (v,min,max) => Number.isInteger(v) && v>=min && v<=max;
const decimal = (v,max) => typeof v==="number" && Number.isFinite(v) && v>=0 && v<=max;
const model = (v,max) => typeof v==="string" && v.length<=max && MODEL.test(v);
const fromHex = s => Uint8Array.from(s.match(/../g), h=>parseInt(h,16));
const toHex = a => Array.from(new Uint8Array(a), b=>b.toString(16).padStart(2,"0")).join("");
const response = (status, payload, retryAfter=undefined) => Response.json(payload,{
  status,headers:{"Cache-Control":"no-store","X-Content-Type-Options":"nosniff",...(retryAfter?{"Retry-After":String(retryAfter)}:{})}
});
const fail = (status,code,retryAfter) => response(status,{error:code},retryAfter);
export function validateEnvelope(e, nowMs=Date.now()) {
  if(!exactKeys(e,ENVELOPE_KEYS)||e.schema!==1||!HEX32.test(e.install_id)||!HEX32.test(e.batch_id)||typeof e.install_id!=="string"||typeof e.batch_id!=="string")return false;
  if(typeof e.game_version!=="string"||!VERSION.test(e.game_version)||!OS.has(e.os)||!RENDER.has(e.rendering_method))return false;
  if(!model(e.cpu,96)||!model(e.gpu,96)||!model(e.device_model,120)||!model(e.os_version,120)||!int(e.cpu_threads,0,1024)||!int(e.ram_mb,0,2097152))return false;
  if(!Array.isArray(e.samples)||e.samples.length<1||e.samples.length>LIMITS.samples)return false;
  for(const s of e.samples) {
    if(!exactKeys(s,SAMPLE_KEYS)||!KIND.has(s.kind)||!MODE.has(s.mode)||!UI.has(s.ui)||!PHASE.has(s.phase))return false;
    if(typeof s.timestamp_utc!=="string"||!UTC.test(s.timestamp_utc))return false;
    const t=Date.parse(s.timestamp_utc);
    if(!Number.isFinite(t)||nowMs-t>LIMITS.maxAgeMs||t-nowMs>LIMITS.maxFutureMs)return false;
    // Dates such as February 31 are silently normalized by JS; disallow.
    if(new Date(t).toISOString().slice(0,19)!==s.timestamp_utc.slice(0,19))return false;
    for(const k of DECIMAL_FIELDS)if(!decimal(s[k],120000))return false;
    for(const [k,max] of Object.entries(COUNT_MAX))if(!int(s[k],0,max))return false;
    if(s.frame_p50_ms>s.frame_p95_ms || s.frame_p95_ms>s.frame_max_ms)return false;
  }
  return true;
}
async function readLimited(req) {
  const len=req.headers.get("content-length");
  if(len!==null && (!/^\d+$/.test(len)||Number(len)>LIMITS.bytes))return {status:413};
  if(!req.body)return {status:400};
  const reader=req.body.getReader();
  const chunks=[];let total=0;
  try {
    for(;;){
      const {done,value}=await reader.read();
      if(done)break;
      total+=value.byteLength;
      if(total>LIMITS.bytes){await reader.cancel();return {status:413}}
      chunks.push(value);
    }
    const bytes=new Uint8Array(total);let offset=0;
    for(const part of chunks){bytes.set(part,offset);offset+=part.byteLength}
    return {value:JSON.parse(decoder.decode(bytes))};
  } catch {return {status:400}}
  finally {reader.releaseLock()}
}
export async function tokenDigest(token) { return toHex(await crypto.subtle.digest("SHA-256",encoder.encode(token))); }
export async function signToken(installId, nonce, keyHex) {
  if(!HEX32.test(installId)||!HEX64.test(nonce)||!HEX64.test(keyHex))throw Error("invalid pairing inputs");
  const key=await crypto.subtle.importKey("raw",fromHex(keyHex),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
  const signature=await crypto.subtle.sign("HMAC",key,encoder.encode("rgdiag/v1\n"+installId+"\n"+nonce));
  return "v1."+nonce+"."+toHex(signature);
}
async function authenticate(installId, token, keyHex) {
  const match=TOKEN.exec(token);
  if(!match||typeof keyHex!=="string"||!HEX64.test(keyHex))return false;
  const key=await crypto.subtle.importKey("raw",fromHex(keyHex),{name:"HMAC",hash:"SHA-256"},false,["verify"]);
  return crypto.subtle.verify("HMAC",key,fromHex(match[2]),encoder.encode("rgdiag/v1\n"+installId+"\n"+match[1]));
}
// Guard both quota dimensions and revocation inside one atomic SQLite INSERT;
// the AFTER INSERT trigger increments counters only for NEW accepted batches.
const INSERT_BATCH = `INSERT INTO batches(install_id,batch_id,received_at,version,hardware_json,samples_json)
SELECT i.install_id, ?, ?, ?, ?, ? FROM installs i
WHERE i.install_id=? AND i.token_sha256=? AND i.revoked_at IS NULL
  AND (i.last_received=0 OR i.last_received<=?)
  AND (i.quota_day<>? OR i.daily_accepted<?)
  AND COALESCE((SELECT accepted FROM global_daily_quota WHERE utc_day=?),0)<?
ON CONFLICT(install_id,batch_id) DO NOTHING
RETURNING batch_id`;
const EXISTING = `SELECT CASE WHEN EXISTS(
  SELECT 1 FROM batches b WHERE b.install_id=i.install_id AND b.batch_id=?
) THEN 1 ELSE 0 END AS duplicate
FROM installs i WHERE i.install_id=? AND i.token_sha256=? AND i.revoked_at IS NULL`;
export async function ingest(req, env, nowMs=Date.now()) {
  const url=new URL(req.url);
  if(url.pathname!=="/v1/ingest"||url.search||req.method!=="POST")return fail(404,"not_found");
  if(url.protocol!=="https:")return fail(400,"https_required");
  if(!/^application\/json(?:;\s*charset=utf-8)?$/i.test(req.headers.get("content-type")||"")||
      !["identity",""].includes((req.headers.get("content-encoding")||"").toLowerCase()))return fail(415,"unsupported_media");
  const auth=req.headers.get("authorization")||"";
  if(!auth.startsWith("Bearer ")||!TOKEN.test(auth.slice(7)))return fail(401,"unauthorized");
  if(!env.DIAGNOSTICS_DB||!HEX64.test(env.DIAGNOSTICS_SIGNING_KEY??""))return fail(503,"unavailable",120);
  const read=await readLimited(req);
  if(read.status)return fail(read.status,read.status===413?"too_large":"invalid_json");
  const e=read.value;
  // Verify a signed installation token before reading anything from D1.
  if(e===null||typeof e!=="object"||typeof e.install_id!=="string"||!HEX32.test(e.install_id))return fail(400,"invalid_payload");
  const token=auth.slice(7);
  try {
    if(!await authenticate(e.install_id,token,env.DIAGNOSTICS_SIGNING_KEY))return fail(401,"unauthorized");
    if(!validateEnvelope(e,nowMs))return fail(400,"invalid_payload");
    const digest=await tokenDigest(token);
    const now=Math.floor(nowMs/1000), day=Math.floor(now/86400);
    const hardware=JSON.stringify({os:e.os,os_version:e.os_version,device_model:e.device_model,cpu:e.cpu,cpu_threads:e.cpu_threads,gpu:e.gpu,ram_mb:e.ram_mb,rendering_method:e.rendering_method});
    const rows=JSON.stringify(e.samples);
    const accepted=await env.DIAGNOSTICS_DB.prepare(INSERT_BATCH).bind(e.batch_id,now,e.game_version,hardware,rows,e.install_id,digest,now-LIMITS.minGapSeconds,day,LIMITS.dailyInstall,day,LIMITS.dailyGlobal).first();
    if(accepted)return response(202,{ok:true});
    const exists=await env.DIAGNOSTICS_DB.prepare(EXISTING).bind(e.batch_id,e.install_id,digest).first();
    if(!exists)return fail(401,"unauthorized");
    if(exists.duplicate===1)return response(200,{ok:true});
    return fail(429,"rate_limited",120);
  } catch {return fail(503,"unavailable",120)}
}
export async function cleanup(env, nowMs=Date.now()) {
  const cutoff=Math.floor(nowMs/1000)-LIMITS.retentionSeconds;
  // Bound cleanup to 2,000 rows per run. Daily accepts <= 1,000.
  await env.DIAGNOSTICS_DB.prepare(`DELETE FROM batches WHERE (install_id,batch_id) IN
    (SELECT install_id,batch_id FROM batches WHERE received_at<? ORDER BY received_at LIMIT 2000)`).bind(cutoff).run();
  await env.DIAGNOSTICS_DB.prepare("DELETE FROM global_daily_quota WHERE utc_day<?").bind(Math.floor(cutoff/86400)).run();
  await env.DIAGNOSTICS_DB.prepare(`DELETE FROM installs WHERE revoked_at<? 
    AND NOT EXISTS(SELECT 1 FROM batches b WHERE b.install_id=installs.install_id)`).bind(cutoff).run();
}
export default {
  fetch(request,env){return ingest(request,env)},
  scheduled(_controller,env,ctx){ctx.waitUntil(cleanup(env))}
};
