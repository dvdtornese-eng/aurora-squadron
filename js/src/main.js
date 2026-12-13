// Avvio del gioco: i moduli si caricano nell'ordine del vecchio file unico (alcuni preparano dati all'avvio).
import './stile.css';
import './core.js';
import './audio.js';
import './terrain.js';
import './sprites2d.js';
import './campaign.js';
import './models.js';
import './actors2d.js';
import './state.js';
import { nextStage, retryStage, start } from './flow.js';
import './spawn.js';
import { gameOver, victory } from './director.js';
import './bosses.js';
import './combat.js';
import './update.js';
import './renderers.js';
import './draw.js';
import './hangar.js';
import './overlay.js';
import { stato3D } from './render3d.js';
import { H, Q, resize } from './core.js';
import { AU, THEMES, playStep, setMusic, songFor } from './audio.js';
import { THM, chunks, job, newPJ, newSeed, pjob, set_THM, set_job, set_pjob, stepPJ } from './terrain.js';
import { STAGES } from './campaign.js';
import { PALFAM, SPR, initSprites } from './models.js';
import { G, last, reset, set_last, state } from './state.js';
import { spawnGround, spawnTrain } from './spawn.js';
import { spawnCoins } from './combat.js';
import { musicMode, update } from './update.js';
import { draw } from './draw.js';
import { MS } from './hangar.js';
import { showOverlay } from './overlay.js';

function loop(now){
  const raw=now-last,dt=Math.min(.033,raw/1000||0);set_last(now);
  if(state==='play'&&raw>0&&raw<200){Q.ema+=(raw-Q.ema)*.05;if(Q.ema>23)Q.slow+=raw/1000;else Q.slow=Math.max(0,Q.slow-raw/2000);
    if(Q.slow>2.5&&!Q.low){Q.low=1;Q.dprCap=1.2;resize()}}
  if(state!=='pause')update(dt);
  setMusic(musicMode());
  draw();
  requestAnimationFrame(loop);
}
initSprites();reset();G.inv=0;
if(window.__test){window.__test.r3=stato3D;window.__test.G=()=>G;window.__test.state=()=>state;window.__test.start=n=>start(n?{stage:n}:null);window.__test.nextStage=nextStage;window.__test.retryStage=retryStage;window.__test.gameOver=gameOver;window.__test.victory=victory;window.__test.audio={AU,playStep,setMusic,songFor,THEMES,get AUs(){return AU}};window.__test.MS=MS;window.__test.coins=(x,y,n)=>spawnCoins(x,y,n);window.__test.spawn=()=>{spawnTrain(G.scroll+H-60);for(let i=0;i<12;i++)spawnGround()};window.__test.pj=k=>{const t=performance.now();const j=newPJ(k);while(!stepPJ(j,Infinity));return performance.now()-t};window.__test.SPR=()=>SPR;window.__test.boss=n=>{G.level=n;G.lvlStart=G.scroll-G.lvlLen+20};window.__test.stage=n=>{const st=STAGES[n-1];newSeed(n);G.level=n;if(SPR&&SPR.rebake)SPR.rebake(PALFAM[st.pal]||'fixed');set_THM([{from:-1e9,th:st.th,pal:st.pal}]);chunks.clear();set_job(null);set_pjob(null)}}
showOverlay('menu');
requestAnimationFrame(t=>{set_last(t);loop(t)});

export { loop };
