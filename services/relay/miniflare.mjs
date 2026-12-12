/* Run the real workerd runtime from a separate test dependency directory. */
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
const here=path.dirname(fileURLToPath(import.meta.url));
const base=process.env.EW_MINIFLARE_DIR;
if (!base) throw Error("Set EW_MINIFLARE_DIR to the npm install directory for Miniflare");
const require=createRequire(path.resolve(base,"test.mjs"));
const {Miniflare,convertV4MiniflareOptions}=require("miniflare");
const mf=new Miniflare(convertV4MiniflareOptions({modules:true,scriptPath:path.join(here,"relay.mjs"),compatibilityDate:"2026-12-01",
  host:"127.0.0.1", port:Number(process.env.EW_RELAY_PORT || 43921),
  bindings:{EW_ALLOW_DEV:"1"},durableObjects:{
    ROOMS:{className:"Room",useSQLite:true},GATE:{className:"JoinGate",useSQLite:true}
  }}));
for (const signal of ["SIGINT","SIGTERM"]) process.on(signal,async()=>{await mf.dispose();process.exit(0);});
console.log("EW HOSTED READY",String(await mf.ready));
