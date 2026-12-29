// film.html'i Chrome'da kare kare çeker.
import {spawn} from 'node:child_process';import fs from 'node:fs';import path from 'node:path';import os from 'node:os';
const adres='file://'+path.resolve(import.meta.dirname,'film.html');
const acik=new Set();process.on('exit',()=>{for(const [c,p] of acik){c.kill('SIGKILL');fs.rmSync(p,{recursive:true,force:true})}});for(const s of ['SIGINT','SIGTERM'])process.on(s,()=>process.exit(130));
async function isci(kuyruk){
 const prof=fs.mkdtempSync(path.join(os.tmpdir(),'film-'));
 const c=spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',['--headless=new','--remote-debugging-port=0','--user-data-dir='+prof,'--allow-file-access-from-files','--hide-scrollbars','--no-first-run','--window-size=1080,1920','about:blank'],{stdio:['ignore','ignore','pipe']});const kayit=[c,prof];acik.add(kayit);
 try{
  const port=await new Promise((ok,no)=>{let s='';c.stderr.on('data',d=>{s+=d;const m=s.match(/ws:\/\/127\.0\.0\.1:(\d+)/);if(m)ok(m[1])});setTimeout(()=>no(new Error('Chrome açılmadı')),60000).unref()});
  const h=(await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(x=>x.type=='page');
  const ws=new WebSocket(h.webSocketDebuggerUrl);await new Promise(r=>ws.onopen=r);
  let id=0,yuklendi;const bek=new Map();ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id){const [a,b]=bek.get(m.id);bek.delete(m.id);m.error?b(new Error(m.error.message)):a(m.result)}else if(m.method=='Page.loadEventFired')yuklendi?.()};
  const g=(method,params={})=>new Promise((a,b)=>{bek.set(++id,[a,b]);ws.send(JSON.stringify({id,method,params}))});
  const js=async x=>{const r=await g('Runtime.evaluate',{expression:x,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw new Error(r.exceptionDetails.exception?.description);return r.result.value};
  await g('Page.enable');await g('Emulation.setDeviceMetricsOverride',{width:1080,height:1920,deviceScaleFactor:1,mobile:false});
  for(let is;is=kuyruk.shift();){
   const y=new Promise(r=>yuklendi=r);await g('Page.navigate',{url:adres+'?film='+is.film});await y;await js('window.hazir');
   for(const [t,dosya] of is.kareler){await js(`seek(${t})`);const r=await g('Page.captureScreenshot',{format:'jpeg',quality:95,optimizeForSpeed:true});fs.writeFileSync(dosya,Buffer.from(r.data,'base64'))}
  }
  ws.close();
 }finally{c.kill();await new Promise(r=>setTimeout(r,300));fs.rmSync(prof,{recursive:true,force:true,maxRetries:5,retryDelay:200});acik.delete(kayit)}
}
/** isler: [{film, kareler:[[çizelge saniyesi, dosya], ...]}] */
export async function cek(isler,sayi=3){
 const kuyruk=[];for(const i of isler)for(let k=0;k<i.kareler.length;k+=90)kuyruk.push({film:i.film,kareler:i.kareler.slice(k,k+90)});
 await Promise.all([...Array(Math.min(sayi,kuyruk.length))].map(()=>isci(kuyruk)));
}
