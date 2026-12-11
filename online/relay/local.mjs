import {createRequire} from 'node:module';
import {createServer} from 'node:http';
import {pathToFileURL} from 'node:url';
import {Gateway} from './core.mjs';
const require=createRequire(import.meta.url);
function getServer(){try{return require('ws').WebSocketServer}catch{return require('playwright-core/lib/utilsBundle').wsServer}}
export async function launch(port=0){
 const g=new Gateway(), http=createServer((req,res)=>{res.writeHead(req.url==='/health'?200:404);res.end(req.url==='/health'?'monsoon relay':'not found')});
 const WSS=getServer(), wss=new WSS({noServer:true,maxPayload:32768,perMessageDeflate:false});
 http.on('upgrade',(req,socket,head)=>{
  if(req.url!=='/ws'){socket.destroy();return}
  wss.handleUpgrade(req,socket,head,ws=>{
   if(!g.connect(ws,req.socket.remoteAddress))return;
   ws.on('message',(data,binary)=>g.receive(ws,binary?null:data.toString('utf8')));
   ws.on('close',()=>g.leave(ws));ws.on('error',()=>g.leave(ws))
  })
 });
 const timer=setInterval(()=>g.sweep(),5000);timer.unref();
 await new Promise((ok,fail)=>http.once('error',fail).listen(port,'127.0.0.1',ok));
 return {url:'ws://127.0.0.1:'+http.address().port+'/ws',shutdown:async()=>{clearInterval(timer);for(const ws of wss.clients)ws.terminate();wss.close();await new Promise(r=>http.close(r))}}
}
if(process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href){
 const app=await launch(Number(process.env.PORT||8787));console.log(app.url)
}
