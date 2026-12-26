// Konuşmaları Gemini ile üretir. Anahtar Mac'in Anahtar Zinciri'nden okunur, hiçbir dosyaya yazılmaz:
//   security add-generic-password -U -s tarifly-gemini -a gemini -w
// Örnek sesler:  node ses_uret.mjs ornek Achird Sulafat Leda      → sesler/ornek/<ses>.wav
// Bütün filmler: node ses_uret.mjs film Sulafat [film ...]        → sesler/<film>.wav
// Cümle cümle:   node ses_uret.mjs cumle Sulafat <film>           → sesler/<film>_1.wav ...
import fs from 'node:fs';import {execFileSync} from 'node:child_process';
const kok=import.meta.dirname,MODEL='gemini-3.8-flash-tts';
const TARZ='Doğal İstanbul Türkçesi. Sıcak, samimi ve hafif gülümseyerek, bir arkadaşına anlatır gibi. Reklam spikeri gibi değil; abartısız, akıcı ve canlı.';
const metin=JSON.parse(fs.readFileSync(kok+'/metinler.json'));
const [is,...r]=process.argv.slice(2);
if(!['ornek','film','cumle'].includes(is)||!r.length){console.error('Kullanım: ornek <ses...> | film <ses> [film...] | cumle <ses> <film>');process.exit(1)}
let anahtar;try{anahtar=execFileSync('security',['find-generic-password','-s','tarifly-gemini','-w'],{stdio:['ignore','pipe','ignore']}).toString().trim()}catch{console.error('Gemini anahtarı Anahtar Zinciri\'nde yok.');process.exit(2)}
async function uret(ses,yazi,dosya){
 yazi=yazi.replaceAll('Tarifly','Tariflay'); // okunuşu; ekrandaki yazı değişmez
 for(let d=0;;d++){
  const y=await fetch('https://generativelanguage.googleapis.com/v1beta/interactions',{method:'POST',headers:{'x-goog-api-key':anahtar,'Content-Type':'application/json'},body:JSON.stringify({model:MODEL,input:[{type:'user_input',content:[{type:'text',text:yazi,annotations:[{type:'speech_metadata',style:TARZ}]}]}],response_format:{type:'audio'},generation_config:{speech_config:[{voice:ses}]}})});
  if(y.status==429&&d<1){console.log('Kota sınırı, 40 sn bekleniyor…');await new Promise(z=>setTimeout(z,40000));continue}
  const j=await y.json();if(!y.ok)throw new Error(`Gemini ${y.status}: ${(j.error?.message??'').slice(0,400)}`);
  const s=(j.steps??[]).filter(a=>a.type=='model_output').flatMap(a=>a.content??[]).filter(a=>a.type=='audio').at(-1);if(!s)throw new Error('Yanıtta ses yok: '+JSON.stringify(j).slice(0,300));
  let b=Buffer.from(s.data,'base64');
  if(b.toString('latin1',0,4)!='RIFF'){const h=Buffer.alloc(44);h.write('RIFF');h.writeUInt32LE(36+b.length,4);h.write('WAVEfmt ',8);h.writeUInt32LE(16,16);h.writeUInt16LE(1,20);h.writeUInt16LE(1,22);h.writeUInt32LE(24000,24);h.writeUInt32LE(48000,28);h.writeUInt16LE(2,32);h.writeUInt16LE(16,34);h.write('data',36);h.writeUInt32LE(b.length,40);b=Buffer.concat([h,b])}
  fs.writeFileSync(dosya,b);console.log('✓',dosya.slice(kok.length+1),(b.length/48000).toFixed(1)+' sn');return}
}
fs.mkdirSync(kok+'/sesler/ornek',{recursive:true});
try{
 if(is=='ornek')await Promise.all(r.map(s=>uret(s,metin.ne_pisirsem.join(' '),`${kok}/sesler/ornek/${s}.wav`)));
 else{const [ses,...f]=r,l=f.length?f:Object.keys(metin);for(const a of l)if(!metin[a])throw new Error('Böyle bir film yok: '+a);
  for(const a of l)if(is=='film')await uret(ses,metin[a].join(' <long pause> '),`${kok}/sesler/${a}.wav`);else for(const [i,c] of metin[a].entries())await uret(ses,c,`${kok}/sesler/${a}_${i+1}.wav`)}
}catch(e){console.error(e.message);process.exit(3)}
