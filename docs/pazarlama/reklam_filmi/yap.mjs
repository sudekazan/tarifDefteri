// Reklam filmlerini üretir. Kullanım: ./yap.sh [film adı ...]   (ad yoksa hepsi)
// Konuşma: sesler/<film>.mp3 (ya da .wav, .m4a); cümle araları en az 0,8 sn sessiz.
//   Cümle cümle dosya da olur: sesler/<film>_1.mp3, <film>_2.mp3 ...
// Ses dosyası yoksa Mac'in Yelda sesiyle DENEME sürümü çıkar; o ses yayında kullanılmaz.
import fs from 'node:fs';import os from 'node:os';import path from 'node:path';import vm from 'node:vm';import {execFileSync,execFile} from 'node:child_process';import {promisify} from 'node:util';
import {cek} from './kareler.mjs';import {muzikYaz} from './muzik.mjs';
const kok=import.meta.dirname,G=fs.mkdtempSync(path.join(os.tmpdir(),'reklam-')),SR=48000,FPS=30,ARA=.35;
const metin=JSON.parse(fs.readFileSync(kok+'/metinler.json'));const w={window:{}};vm.runInNewContext(fs.readFileSync(kok+'/filmler.js','utf8'),w);const FILM=w.window.FILMLER;
const istek=process.argv.slice(2),adlar=istek.length?istek:Object.keys(FILM);
for(const a of adlar)if(!FILM[a]){console.error('Böyle bir film yok:',a,'→',Object.keys(FILM).join(', '));process.exit(1)}
process.on('exit',()=>fs.rmSync(G,{recursive:true,force:true}));
let sayac=0;
function oku(dosya){const c=`${G}/s${sayac++}.wav`;execFileSync('afconvert',['-f','WAVE','-d','LEI16@48000','-c','1',dosya,c]);const b=fs.readFileSync(c);let i=12;while(b.toString('latin1',i,i+4)!='data')i+=8+b.readUInt32LE(i+4);const n=b.readUInt32LE(i+4)/2,v=new Float32Array(n);for(let k=0;k<n;k++)v[k]=b.readInt16LE(i+8+k*2)/32768;return v}
/** Sessiz ve sesli bölümleri bulur: [[başla, bitir], ...] 10 ms'lik adımlarla */
function sesli(v){const p=480,n=Math.floor(v.length/p),e=[];let t=0;for(let i=0;i<n;i++){let s=0;for(let k=0;k<p;k++)s+=v[i*p+k]**2;e[i]=Math.sqrt(s/p);t=Math.max(t,e[i])}const es=t*.03,b=[];let a=-1;for(let i=0;i<=n;i++){const on=i<n&&e[i]>es;if(on&&a<0)a=i;if(!on&&a>=0){b.push([a,i]);a=-1}}return b}
const kes=(v,a,b)=>v.slice(Math.max(0,(a-4)*480),Math.min(v.length,(b+12)*480));
function kirp(v){const b=sesli(v);return kes(v,b[0][0],b.at(-1)[1])}
/** Tek kaydı cümlelere böler: uzun sessizlikleri ve cümlelerin yazı uzunluğuna göre beklenen sürelerini birlikte tartar */
function bol(v,l,ad){const b=sesli(v),n=l.length,B=b.length,harf=l.map(s=>s.replace(/[^\p{L}]/gu,'').length+4),hiz=b.reduce((t,[x,z])=>t+z-x,0)/harf.reduce((x,z)=>x+z);
 // en[k][i]: ilk k cümle ilk i sesli bölümü kaplarken en düşük bedel
 const kon=(x,z)=>{let t=0;for(let i=x;i<z;i++)t+=b[i][1]-b[i][0];return t},en=[...Array(n+1)].map(()=>Array(B+1).fill(Infinity)),ge=en.map(r=>r.map(()=>0));en[0][0]=0;
 for(let k=1;k<=n;k++)for(let i=k;i<=B;i++)for(let j=k-1;j<i;j++){if(en[k-1][j]==Infinity)continue;const oran=Math.log(kon(j,i)/(harf[k-1]*hiz)),ara=j?Math.min(b[j][0]-b[j-1][1],100):0,c=en[k-1][j]+4*oran*oran-ara/100*1.2;if(c<en[k][i]){en[k][i]=c;ge[k][i]=j}}
 if(en[n][B]==Infinity)throw new Error(`${ad}: ${n} cümle bulunamadı; cümleleri ${ad}_1, ${ad}_2 diye ayrı kaydet.`);
 const yer=[B];for(let k=n,i=B;k>0;k--){i=ge[k][i];yer.unshift(i)}
 const oran=l.map((_,k)=>kon(yer[k],yer[k+1])/(harf[k]*hiz)),kotu=oran.findIndex(o=>o<.55||o>1.7);
 if(process.env.DENETLE)console.log(ad,'sessizlikler:',b.slice(1).map((x,i)=>(yer.includes(i+1)?'[':'')+((x[0]-b[i][1])/100).toFixed(2)+(yer.includes(i+1)?']':'')).join(' '),'| oran:',oran.map(o=>o.toFixed(2)).join(' '));
 if(kotu>=0)throw new Error(`${ad}: ${kotu+1}. cümlenin süresi beklenenden çok farklı; cümleleri ${ad}_1, ${ad}_2 diye ayrı kaydet.`);
 return l.map((_,k)=>kes(v,b[yer[k]][0],b[yer[k+1]-1][1]))}
function konusma(ad){const l=metin[ad],bul=x=>['mp3','wav','m4a','aiff'].map(u=>`${kok}/sesler/${x}.${u}`).find(f=>fs.existsSync(f));
 const tek=bul(ad);if(tek)return {parca:bol(oku(tek),l,ad),deneme:false};
 const cok=l.map((_,i)=>bul(`${ad}_${i+1}`));if(cok.every(Boolean))return {parca:cok.map(f=>kirp(oku(f))),deneme:false};
 if(cok.some(Boolean))throw new Error(`${ad}: ${l.length} cümle dosyasının bir kısmı eksik.`);
 return {parca:l.map((s,i)=>{const f=`${G}/${ad}${i}.aiff`;execFileSync('say',['-v','Yelda','-o',f,s]);return kirp(oku(f))}),deneme:true}}
if(process.env.DENETLE){for(const ad of adlar)try{const {parca,deneme}=konusma(ad);console.log(ad,deneme?'DENEME':'',parca.map(p=>(p.length/SR).toFixed(1)).join(' '));if(process.env.PARCA)parca.forEach((p,i)=>{const h=Buffer.alloc(44+p.length*2);h.write('RIFF');h.writeUInt32LE(36+p.length*2,4);h.write('WAVEfmt ',8);h.writeUInt32LE(16,16);h.writeUInt16LE(1,20);h.writeUInt16LE(1,22);h.writeUInt32LE(SR,24);h.writeUInt32LE(SR*2,28);h.writeUInt16LE(2,32);h.writeUInt16LE(16,34);h.write('data',36);h.writeUInt32LE(p.length*2,40);p.forEach((x,k)=>h.writeInt16LE(Math.round(x*32767),44+k*2));fs.writeFileSync(`${process.env.PARCA}/${ad}_${i+1}.wav`,h)})}catch(e){console.log(e.message)}process.exit(0)}
const kapanis=fs.existsSync(kok+'/sesler/kapanis.wav')&&kirp(oku(kok+'/sesler/kapanis.wav')); // bütün filmlerde aynı son cümle
const plan=adlar.map(ad=>{const F=FILM[ad],{parca,deneme}=konusma(ad),m=F.isaret,n=m.length;if(parca.length!=n)throw new Error(ad+': cümle ve sahne sayısı farklı');if(kapanis&&!deneme)parca[n-1]=kapanis;
 // Sahne, konuşma kadar sürer; hareketler anlaşılmaz hâle gelmesin diye çizelgenin %80'inden kısa olmaz.
 const an=[0];for(let i=0;i<n;i++){const c=(i<n-1?m[i+1]:F.sure)-m[i],ses=parca[i].length/SR;an.push(an[i]+(i<n-1?Math.max(ses+ARA+(i?0:.15),c*.8):Math.max(ses+1.3,3.3)))}
 const ciz=[...m,F.sure],cevir=(x,a,b)=>{let i=0;while(i<a.length-2&&x>=a[i+1])i++;return b[i]+(x-a[i])*(b[i+1]-b[i])/(a[i+1]-a[i])};
 const g=t=>cevir(t,ciz,an),efekt=[],e=(t,tur,i)=>efekt.push([g(t),tur,i]);
 F.dok.forEach(d=>e(d[0],'dokun'));if(F.ucus)[0,1,2,3].forEach(i=>e(F.ucus+.4+i*.5,'giris',i));
 if(F.tencere2){[0,1,2,3].forEach(i=>e(F.tencere2+1.05+i*.15,'plop',i));e(F.tencere2+1.7,'kapak')}
 if(F.pirilti)e(F.pirilti+.1,'parilti');if(F.balon)e(F.balon,'parilti');e(m.at(-1)+.45,'parilti');
 F.tel.forEach((k,i)=>{const o=F.tel[i-1];if(o&&(k[1]>1000)!=(o[1]>1000))e(o[0],'hisir')});F.ekr.forEach(x=>x[2]&&e(x[0]-.05,'hisir'));
 const sure=Math.round(an[n]*FPS)/FPS,adet=Math.round(sure*FPS);fs.mkdirSync(`${G}/${ad}`);
 const olcum=muzikYaz(`${G}/${ad}.wav`,{sure,son:an[n-1],efekt,ses:parca.map((veri,i)=>({t:an[i]+(i==n-1?.3:.12),veri}))});
 return {ad,deneme,sure,adet,olcum,kareler:[...Array(adet)].map((_,i)=>[+cevir(i/FPS,an,ciz).toFixed(4),`${G}/${ad}/${String(i).padStart(4,'0')}.jpg`])}});
const kod=promisify(execFile);fs.copyFileSync(kok+'/birlestir.swift',G+'/main.swift');
await kod('swiftc',['-O',G+'/main.swift','-o',G+'/b']);fs.mkdirSync(kok+'/videolar',{recursive:true});
// Kareler çok yer tutar: filmler sırayla yapılır, biten filmin kareleri hemen silinir.
for(const p of plan){await cek([{film:p.ad,kareler:p.kareler}]);const c=`${kok}/videolar/tarifly_${p.ad}${p.deneme?'_DENEME':''}.mp4`;const r=await kod(G+'/b',[`${G}/${p.ad}`,`${G}/${p.ad}.wav`,c]);
 for(const f of fs.readdirSync(kok+'/videolar'))if(f.startsWith(path.basename(c)+'.sb-'))fs.rmSync(kok+'/videolar/'+f);
 fs.rmSync(`${G}/${p.ad}`,{recursive:true});
 console.log(path.basename(c),p.sure.toFixed(1)+' sn',(fs.statSync(c).size/1e6).toFixed(1)+' MB','ses ort.',p.olcum.ortalama.toFixed(1)+' dB',r.stdout.trim())}
process.exit(0);
