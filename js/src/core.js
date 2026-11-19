// Aurora Squadron — Costanti di base, canvas principale, qualità adattiva, schermo intero e ridimensionamento.
const W=360,H=640,CH=240,CELL=2,COLS=W/CELL,ROWS=CH/CELL,CS=2;
const cv=document.getElementById('c'),ov=document.getElementById('ov');
// il contesto 2D in uso: di solito quello del canvas principale; con la scena 3D il terreno si disegna su un canvas a parte
const ctx0=cv.getContext('2d');let ctx=ctx0;
const PATTERNS=[
  [[0,0]],
  [[-6,0],[6,0]],
  [[0,0],[-8,-.11],[8,.11]],
  [[-5,0],[5,0],[-10,-.14],[10,.14]],
  [[0,0],[-7,-.08],[7,.08],[-12,-.22],[12,.22]],
  [[-4,0],[4,0],[-9,-.1],[9,.1],[-13,-.24],[13,.24]]
];
const BOOST_TIME=20, SHIELD_TIME=14;
const BOSS_NAMES=['KRAKEN D’ACCIAIO','KRAKEN CORAZZATO','KRAKEN DEL TUONO','KRAKEN SUPREMO'];
const FPAL=[{b:'#56663a',w:'#6f8148',m:'#d24a36'},{b:'#5a6b80',w:'#7790a8',m:'#f2c33e'},{b:'#9a845a',w:'#b9a171',m:'#2f6fb0'},{b:'#2c3038',w:'#434a55',m:'#e85050'}];
const fmtInt=n=>Math.round(n).toLocaleString('en-US');
const fmtKm=m=>(m/1000).toLocaleString('en-US',{minimumFractionDigits:2,maximumFractionDigits:2})+' km';
const clamp=(v,a=0,b=1)=>v<a?a:v>b?b:v;
const lerp=(a,b,t)=>a+(b-a)*t;
const angDiff=(a,b)=>{let d=b-a;while(d>Math.PI)d-=6.2832;while(d<-Math.PI)d+=6.2832;return d};
const lerpAng=(a,b,t)=>a+angDiff(a,b)*t;

let localBest={score:0,dist:0};
try{const s=JSON.parse(localStorage.getItem('vr_best')||'null');if(s)localBest=s}catch(e){}

const Q={low:0,ema:16.7,slow:0,dprCap:1.75};
// ---- full screen: a button always on screen; from a public link the first tap also enters full screen ----
const PUBLIC=/^\/p\//.test(location.pathname);
const FS={el:document.documentElement,btn:document.getElementById('fs'),veil:document.getElementById('veil')};
FS.can=!!(FS.el.requestFullscreen||FS.el.webkitRequestFullscreen);
FS.is=()=>!!(document.fullscreenElement||document.webkitFullscreenElement);
FS.enter=()=>{const f=FS.el.requestFullscreen||FS.el.webkitRequestFullscreen;try{const p=f.call(FS.el,{navigationUI:'hide'});if(p&&p.catch)p.catch(()=>{})}catch(e){}};
FS.exit=()=>{const f=document.exitFullscreen||document.webkitExitFullscreen;try{f.call(document)}catch(e){}};
FS.toggle=()=>{FS.is()?FS.exit():FS.enter()};
if(FS.can){FS.btn.hidden=false;FS.btn.onclick=e=>{e.stopPropagation();FS.toggle()};
  document.addEventListener('fullscreenchange',()=>{document.body.classList.toggle('fs',FS.is());setTimeout(resize,50)});
  document.addEventListener('webkitfullscreenchange',()=>{document.body.classList.toggle('fs',FS.is());setTimeout(resize,50)})}
if(PUBLIC&&FS.can){FS.veil.hidden=false;FS.veil.onclick=()=>{FS.veil.hidden=true;FS.enter()}}
window.addEventListener('keydown',e=>{if(e.key==='f'||e.key==='F'){if(FS.can)FS.toggle()}});
function resize(){
  const r=document.getElementById('wrap').getBoundingClientRect();
  let h=r.height-28,w=h*W/H;const maxW=r.width-32;if(w>maxW){w=maxW;h=w*H/W}
  const st=document.getElementById('stage');st.style.width=w+'px';st.style.height=h+'px';
  cv.style.width=w+'px';cv.style.height=h+'px';
  const d=Math.min(window.devicePixelRatio||1,Q.dprCap);cv.width=Math.round(W*d);cv.height=Math.round(H*d);ctx0.setTransform(d,0,0,d,0,0);
}
addEventListener('resize',resize);resize();
// setters for state written by other modules
function set_localBest(v){return localBest=v}
function set_ctx(v){return ctx=v}

export { ctx0, set_ctx, BOOST_TIME, BOSS_NAMES, CELL, CH, COLS, CS, FPAL, FS, H, PATTERNS, PUBLIC, Q, ROWS, SHIELD_TIME, W, angDiff, clamp, ctx, cv, fmtInt, fmtKm, lerp, lerpAng, localBest, ov, resize, set_localBest };
