import http from 'node:http';
import {readFile} from 'node:fs/promises';
import {resolve,extname,sep} from 'node:path';
import {fileURLToPath} from 'node:url';
const base=fileURLToPath(new URL('../build/web/',import.meta.url)).replace(/[\\/]$/,'');
const types={'.html':'text/html; charset=utf-8','.js':'application/javascript','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.otf':'font/otf'};
http.createServer(async(req,res)=>{
 try {
 const path=resolve(base,'.'+decodeURIComponent(new URL(req.url,'http://localhost').pathname));
 if(path!==base && !path.startsWith(base+sep)){res.writeHead(403).end();return;}
 const file=path===base?resolve(base,'index.html'):path;
 const data=await readFile(file);
 res.writeHead(200,{'Content-Type':types[extname(file)]||'application/octet-stream','Cache-Control':'no-store'}).end(data);
 }catch{res.writeHead(404).end('Not found');}
}).listen(Number(process.env.PORT || 8341),'127.0.0.1',()=>console.log(`Preview http://127.0.0.1:${process.env.PORT || 8341}`));
