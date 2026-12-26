// Filmin müziği ve efektleri; tamamı burada hesaplanır, hazır kayıt kullanılmaz.
import fs from 'node:fs';
/** sure: film süresi, son: kapanışın başladığı an, efekt: [[an, tür, sıra]], ses: [{t, veri}] konuşma parçaları (48 kHz) */
export function muzikYaz(dosya,{sure:SURE,son:SON,efekt,ses=[]}){
const SR=48000,N=Math.round(SR*SURE),L=new Float32Array(N),R=new Float32Array(N),yL=new Float32Array(N),yR=new Float32Array(N);
let tohum=7;const rnd=()=>{tohum=(tohum*16807)%2147483647;return tohum/1073741823.5-1};
const hz=m=>440*2**((m-69)/12);
function ekle(t,buf,g,pan=0,yanki=.2){const s=Math.round(t*SR),l=g*Math.cos((pan+1)*Math.PI/4),r=g*Math.sin((pan+1)*Math.PI/4);
 for(let i=0;i<buf.length&&s+i<N;i++){if(s+i<0)continue;const v=buf[i];L[s+i]+=v*l;R[s+i]+=v*r;yL[s+i]+=v*l*yanki;yR[s+i]+=v*r*yanki}}
const uret=(sn,f)=>{const n=Math.round(sn*SR),b=new Float32Array(n);for(let i=0;i<n;i++)b[i]=f(i/SR,i)*Math.min(1,(n-i)/400);return b};
const onbellek=new Map();const bir=(k,f)=>{if(!onbellek.has(k))onbellek.set(k,f());return onbellek.get(k)};
// Tel (ukulele benzeri), marimba, bas
const tel=m=>bir('t'+m,()=>{const p=Math.round(SR/hz(m)),d=new Float32Array(p);let o=0;for(let i=0;i<p;i++){o=.55*o+.45*rnd();d[i]=o}
 return uret(1.1,(t,i)=>{const a=i%p,v=d[a];d[a]=.4975*(d[a]+d[(a+1)%p]);return v*Math.exp(-2.2*t)})});
const marimba=m=>bir('m'+m,()=>{const f=hz(m)*2*Math.PI;return uret(.9,t=>Math.min(1,t*600)*(Math.sin(f*t)*Math.exp(-5*t)+.28*Math.sin(3.93*f*t)*Math.exp(-16*t)+.08*Math.sin(9.2*f*t)*Math.exp(-40*t)))});
const bas=m=>bir('b'+m,()=>{const f=hz(m)*2*Math.PI;return uret(.55,t=>Math.min(1,t*200)*Math.exp(-4*t)*(Math.sin(f*t)+.25*Math.sin(2*f*t)))});
const davul=uret(.28,t=>Math.sin(2*Math.PI*(48*t+7*(1-Math.exp(-28*t))/1.6))*Math.exp(-13*t));
let hp=0;const sallama=uret(.07,t=>{const n=rnd(),v=n-hp;hp=n;return v*Math.exp(-55*t)*Math.min(1,t*250)});
const alkis=uret(.16,t=>{const n=rnd();return n*(Math.exp(-90*(t%.011))*(t<.03?1:0)+Math.exp(-30*t)*.5)*.6});
const pop=(f=520)=>uret(.13,t=>Math.sin(2*Math.PI*(f*t+f*1.6*t*t*4))*Math.exp(-30*t)*Math.min(1,t*900));
const plop=uret(.3,t=>Math.sin(2*Math.PI*(170*t+900*t*t))*Math.exp(-13*t)*Math.min(1,t*300));
const tik=uret(.5,t=>(Math.sin(2*Math.PI*1310*t)+.6*Math.sin(2*Math.PI*2170*t)+.3*Math.sin(2*Math.PI*3490*t))*Math.exp(-12*t));
const hisir=()=>{let a=0,b=0;return uret(.5,t=>{const p=t/.5,k=.03+.22*Math.sin(Math.PI*p);a+=k*(rnd()-a);b+=k*.3*(a-b);return (a-b)*Math.sin(Math.PI*p)**2})};
// Akorlar: kapanış yeni bir ölçünün başına denk gelsin diye tempo hafifçe ayarlanır
const A={C:[48,60,64,67,72],Am:[45,60,64,69,72],F:[41,60,65,69,72],G:[43,59,62,67,74]};
const SIRA=['C','Am','F','G','Am','F','C','G','Am','F','G'];
const EZGI=[[[0,76],[.5,79],[.75,81],[1.25,79]],[[0,76],[.5,72],[.75,74],[1.25,76]],[[0,77],[.5,81],[.75,84],[1.25,81]],[[0,79],[.5,74],[.75,79],[1.25,83]],[[0,81],[1,84]],[[0,77],[.25,81],[.5,84],[.75,89],[1.25,86],[1.5,83]],[[0,84],[.5,79],[.75,81],[1.25,84]],[[0,83],[.5,79],[.75,81],[1.25,83]],[[0,84],[.5,81],[.75,79],[1.25,76]],[[0,77],[.5,81],[.75,84],[1.25,81]],[[0,79],[.5,83],[.75,86],[1.25,83],[1.5,86]]];
const olcu=Math.round(SON/2),h=SON/olcu/2; // h: 2 sn'lik ölçüye göre hız çarpanı
for(let o=0;o<=olcu;o++){const son=o==olcu,k0=o==olcu-1?10:o%10,ad=son?'C':SIRA[k0],a=A[ad],t0=o*2*h,vur=o>=2&&!son;
 (son?[0]:[0,.5,.75,1.25,1.5]).forEach((d,k)=>a.slice(1).forEach((m,j)=>ekle(t0+d*h+(k%2?3-j:j)*.012,tel(m),k==0?.34:.24,(j-1.5)*.25,.25)));
 if(son)ekle(t0,bas(36),.55,0,0);else for(const [d,g] of [[0,.5],[.75,.32],[1,.42],[1.75,.3]])ekle(t0+d*h,bas(a[0]-(a[0]>45?12:0)),g,0,0);
 if(vur){for(const d of [0,1])ekle(t0+d*h,davul,.5,0,0);for(const d of [.5,1.5])ekle(t0+d*h,alkis,.17,.1,.35)}
 if(o>=1&&!son)for(let k=0;k<8;k++)ekle(t0+k*.25*h,sallama,(k%2?.17:.08),.35,.05);
 for(const [d,m] of son?[[0,88],[.02,84],[.04,79]]:EZGI[k0])ekle(t0+d*h,marimba(m),.26,-.15,.4);
}
// Efektler
const pl=[pop(430),pop(500),pop(570),pop(640)];
for(const [t,tur,i] of efekt){
 if(tur=='giris')ekle(t,pl[i],.3,0,.3);if(tur=='dokun')ekle(t,pl[3],.28,0,.2);if(tur=='plop')ekle(t,plop,.45,(i%2-.5)*.5,.3);
 if(tur=='kapak')ekle(t,tik,.14,0,.4);if(tur=='hisir')ekle(t,hisir(),.8,0,.3);
 if(tur=='parilti')[84,88,91,96,100].forEach((m,k)=>ekle(t+k*.065,marimba(m),.16,.3,.6));
}
// Küçük oda yankısı
for(const [src,dst,ds] of [[yL,L,[1433,1871,2293,2731]],[yR,R,[1511,1931,2389,2659]]])for(const d of ds){const b=new Float32Array(d);let y=0;for(let i=0;i<N;i++){const k=i%d,v=b[k];y=.6*y+.4*v;b[k]=src[i]+y*.72;dst[i]+=v*.3}}
// Konuşma: düzeyi eşitlenir; konuşma sürerken müzik kısılır
const K=new Float32Array(N);for(const {t,veri} of ses){const s=Math.round(t*SR);for(let i=0;i<veri.length&&s+i<N;i++)K[s+i]+=veri[i]}
if(ses.length){let e=0,n=0;for(const v of K)if(Math.abs(v)>.01){e+=v*v;n++}const kz=.17/Math.sqrt(e/n);let z=0,tut=0;
 for(let i=0;i<N;i++){const v=K[i]*kz;tut=Math.abs(v)>.02?SR*.3:tut-1;const hedef=tut>0?1:0;z+=(hedef-z)*(hedef>z?1/(SR*.05):1/(SR*.25));const g=.62*(1-.66*z);const u=Math.tanh(v*1.1);L[i]=L[i]*g+u;R[i]=R[i]*g+u}}
let tepe=0;for(let i=0;i<N;i++){const s=Math.min(1,(SURE-i/SR)/1.2);L[i]=Math.tanh(L[i]*1.15)*s;R[i]=Math.tanh(R[i]*1.15)*s;tepe=Math.max(tepe,Math.abs(L[i]),Math.abs(R[i]))}
const g=.84/tepe,b=Buffer.alloc(44+N*4);b.write('RIFF',0);b.writeUInt32LE(36+N*4,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);b.writeUInt32LE(SR,24);b.writeUInt32LE(SR*4,28);b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(N*4,40);
let k2=0;for(let i=0;i<N;i++){k2+=(L[i]*g)**2;b.writeInt16LE(Math.round(L[i]*g*32767),44+i*4);b.writeInt16LE(Math.round(R[i]*g*32767),46+i*4)}
fs.writeFileSync(dosya,b);return {tepe,ortalama:10*Math.log10(k2/N)};
}
