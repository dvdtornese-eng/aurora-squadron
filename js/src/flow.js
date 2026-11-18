// Aurora Squadron — Comandi (tastiera, mouse, tocco), pausa e passaggi tra menu, partita e quadri.
import { H, W, cv, ov } from './core.js';
import { AU, audioInit, setAudio } from './audio.js';
import { THM, chunks, job, newSeed, pjob, set_THM, set_job, set_pjob, warmChunks } from './terrain.js';
import { NSTAGES, STAGES, levelLen, stageCfg } from './campaign.js';
import { PALFAM, SPR } from './models.js';
import { G, keys, last, reset, set_last, set_state, set_touch, state, touch } from './state.js';
import { buildScript } from './spawn.js';
import { pop, useBomb, useMissiles } from './combat.js';
import { showOverlay } from './overlay.js';

addEventListener('keydown',e=>{
  const k=e.key.toLowerCase();keys[k]=true;
  if(['arrowup','arrowdown','arrowleft','arrowright',' '].includes(k))e.preventDefault();
  if(['arrowup','arrowdown','arrowleft','arrowright','w','a','s','d'].includes(k)&&G){G.p.tx=G.p.ty=null}
  if(k==='m'){audioInit();setAudio(!AU.on)}
  lastInput='key';
  if(state==='play'&&(k===' '||k==='b')){useBomb();return}
  if(state==='play'&&(k==='x'||k==='n'||k==='shift')){useMissiles();return}
  if((k==='p'||k==='escape')&&(state==='play'||state==='pause'))togglePause();
  
});
addEventListener('keyup',e=>{keys[e.key.toLowerCase()]=false});
function toLocal(e){const r=cv.getBoundingClientRect();return{x:(e.clientX-r.left)*W/r.width,y:(e.clientY-r.top)*H/r.height}}
cv.addEventListener('pointerdown',e=>{
  const q=toLocal(e);
  lastInput=e.pointerType==='mouse'?'mouse':'touch';
  if(Math.hypot(q.x-W/2,q.y-(H-18))<16){audioInit();setAudio(!AU.on);return}
  if(state!=='play')return;
  if(Math.hypot(q.x-BTN.bomb[0],q.y-BTN.bomb[1])<32){useBomb();return}
  if(Math.hypot(q.x-BTN.msl[0],q.y-BTN.msl[1])<32){useMissiles();return}
  if(e.pointerType==='mouse'){if(e.button===2)useBomb();else if(e.button===0)useMissiles();return}
  if(e.pointerType!=='mouse'){set_touch({ox:G.p.x-q.x,oy:G.p.y-q.y});try{cv.setPointerCapture(e.pointerId)}catch(_){}}
});
cv.addEventListener('pointermove',e=>{
  if(state!=='play')return;const q=toLocal(e);
  if(e.pointerType==='mouse'){G.p.tx=q.x;G.p.ty=q.y}
  else if(touch){G.p.tx=q.x+touch.ox;G.p.ty=q.y+touch.oy}
});
cv.addEventListener('contextmenu',e=>e.preventDefault());
const BTN={bomb:[38,H-46],msl:[W-38,H-46]};let lastInput='mouse';
const endTouch=e=>{if(e.pointerType!=='mouse'){set_touch(null)}};
cv.addEventListener('pointerup',endTouch);cv.addEventListener('pointercancel',endTouch);
document.addEventListener('visibilitychange',()=>{if(document.hidden&&state==='play')togglePause()});

function togglePause(){
  if(state==='play'){set_state('pause');cv.classList.remove('playing');if(AU.ctx)AU.ctx.suspend();showOverlay('pause')}
  else if(state==='pause'){set_state('play');cv.classList.add('playing');if(AU.ctx)AU.ctx.resume();ov.hidden=true;set_last(performance.now())}
}
let TEST=null; // stage picker for testing (menu): {stage,boss}; remove the menu panel before release
function toMenu(){if(AU.ctx)AU.ctx.resume();set_state('menu');cv.classList.remove('playing');reset();G.inv=0;showOverlay('menu')}
function start(test){audioInit();const n=test&&test.stage||1;reset(n>1);set_state('play');cv.classList.add('playing');ov.hidden=true;set_last(performance.now());
  if(n>1){G.level=n-1;nextStage()}else{introStage(1);G.tutT=9}
  if(test&&test.boss){G.lvlStart=G.scroll-G.lvlLen+20;G.script=[]}}
function retryStage(){const ck=G&&G.ck;if(!ck||ck.level<=1){start();return}
  audioInit();reset(1);set_state('play');cv.classList.add('playing');ov.hidden=true;set_last(performance.now());
  G.level=ck.level-1;nextStage();Object.assign(G,{kills:ck.kills,distBase:ck.distBase,base:ck.base,bombs:Math.max(G.bombs,ck.bombs),msl:Math.max(G.msl,ck.msl),coinN:ck.coinN,bestCombo:ck.bestCombo,lives:G.PL.armor,inv:2.5});G.score=G.kills+Math.floor(G.distBase/10)}
function nextStage(){
  G.level++;const st=STAGES[G.level-1];G.distBase=(G.distBase||0)+G.scroll;G.scroll=0;newSeed(G.level);chunks.clear();set_job(null);set_pjob(null);set_THM([{from:-1e9,th:st.th,pal:st.pal}]);
  G.air=[];G.gr=[];G.eb=[];G.pb=[];G.items=[];G.coins=[];G.decals=[];G.parts=[];G.missiles=[];G.pops=[];G.forms={};G.boss=null;G.clouds=[];G.wx=null;G.cd=.15;G.cdGoal=.25;G.cdT=6;
  const cf=stageCfg(G.level);G.phase='run';G.lvlStart=G.scroll;G.lvlLen=levelLen(G.level);G.I=0;G.D=cf.dMin;G.speed=cf.spMin;
  Object.assign(G.p,{x:W/2,y:H-120,bank:0});G.inv=2.5;Object.assign(G,{sForm:3,sJet:6,sG:3,sHeli:8,sDart:9,sF:10,sB:20,supCd:8});
  warmChunks();introStage(G.level);
}
function supplyDrop(k,x){G.items.push({k,x:x??(50+Math.random()*(W-100)),y:-24,t:0,sup:1})}
function supportCheck(){
  if(state!=='play'||(G.phase!=='run'&&G.phase!=='boss')||G.supCd>0)return;
  let pr=0;for(const e of G.air)if(!e.dead&&e.y>0&&e.y<H)pr+=e.k==='bomber'||e.k==='heli'?2:1;for(const e of G.gr)if(e.y>0&&e.y<H)pr+=.7;pr+=G.eb.length/10;
  const boss=G.phase==='boss',thr=boss?4:9+G.D*4;if(pr<thr)return;
  let k=null;const nd=G.dm?G.dm.need:0;if(G.lives<=1&&G.medCd<=0&&nd>.4){k='med';G.medCd=60}else if(G.boost===0&&nd>.6&&Math.random()<.4)k='pow';
  if(!k){G.supCd=6;return}supplyDrop(k);pop(W/2,128,'SUPPLY DROP','#7fdcff',13,1);G.supCd=boss?30:40;
}
function bossSupply(){if(G.lives>=G.maxLives&&G.boost>0){G.supCd=20;return}supplyDrop(G.lives<G.maxLives?'med':'pow',W/2);pop(W/2,128,'SUPPLY DROP','#7fdcff',13,1);G.supCd=25}
function introStage(n){const st=STAGES[n-1];G.ck={level:n,kills:G.kills,distBase:G.distBase||0,base:G.base,bombs:G.bombs,msl:G.msl,coinN:G.coinN||0,bestCombo:G.bestCombo};G.script=buildScript(n);G.si=0;if(SPR&&SPR.rebake)SPR.rebake(PALFAM[st.pal]||'fixed');G.banner=st.name;G.bannerSub='STAGE '+n+' OF '+NSTAGES;G.bannerT=4.5;G.brief=st.brief;G.briefT=6}
// setters for state written by other modules
function set_TEST(v){return TEST=v}

export { BTN, TEST, bossSupply, endTouch, introStage, lastInput, nextStage, retryStage, set_TEST, start, supplyDrop, supportCheck, toLocal, toMenu, togglePause };
