// Offline pairing utility. Does NOT contact Cloudflare or install anything.
// Outputs only mode-0600 files into a newly created private directory outside
// the repository. Never paste or commit pairing.json or signing.key.
import { randomBytes } from "node:crypto";
import { mkdirSync,writeFileSync,readFileSync,statSync } from "node:fs";
import { resolve,join } from "node:path";
import { signToken,tokenDigest } from "./worker.mjs";
const [action,outArg,keyArg,endpointArg,installArg]=process.argv.slice(2);
function help(){console.error("Usage: node provision.mjs key <NEW_PRIVATE_DIR> | pair <NEW_PRIVATE_DIR> <SIGNING_KEY_FILE> <HTTPS_ENDPOINT> [32hex_install_id]");process.exit(2)}
if(!["key","pair"].includes(action)||!outArg)help();
const out=resolve(outArg);
if(out.startsWith(resolve(process.cwd())+"/")||out===resolve(process.cwd()))throw Error("Choose a private directory outside the repository");
if(action==="key"){
  mkdirSync(out,{mode:0o700});
  writeFileSync(join(out,"signing.key"),randomBytes(32).toString("hex"),{mode:0o600,flag:"wx"});
  console.log("New secret written to private file, not printed. Set Worker secret only after approved deployment.");
}else{
  if(!keyArg||!endpointArg)help();
  const key=readFileSync(resolve(keyArg),"utf8").trim();
  if(!/^[a-f0-9]{64}$/.test(key))throw Error("Invalid key");
  const url=new URL(endpointArg);
  if(url.protocol!=="https:"||url.pathname!=="/v1/ingest"||url.username||url.password||url.search||url.hash)throw Error("Invalid ingest endpoint");
  const install=installArg??randomBytes(16).toString("hex");
  if(!/^[a-f0-9]{32}$/.test(install))throw Error("Invalid install ID");
  const token=await signToken(install,randomBytes(32).toString("hex"),key),digest=await tokenDigest(token);
  mkdirSync(out,{mode:0o700});
  const enrollment=`INSERT INTO installs(install_id,token_sha256,created_at) VALUES ('${install}','${digest}',unixepoch());\n`;
  writeFileSync(join(out,"enrollment.sql"),enrollment,{mode:0o600,flag:"wx"});
  writeFileSync(join(out,"pairing.json"),JSON.stringify({schema:1,install_id:install,endpoint:url.href,token},null,2),{mode:0o600,flag:"wx"});
  console.log("Registration SQL (hash only) and one-device pairing file written privately. No credential printed; nothing uploaded.");
}
