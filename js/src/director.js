// Aurora Squadron — Regista dell'equilibrio, bottino, esplosioni, danni, vittoria e fine partita.
import { H, Q, clamp, cv, lerp, localBest, set_localBest } from './core.js';
import { SFX, setMusic } from './audio.js';
import { mulberry } from './terrain.js';
import { NSTAGES } from './campaign.js';
import { G, gunLevel, set_state, state } from './state.js';
import { pop } from './combat.js';
import { LB, saveRun, showOverlay } from './overlay.js';

const THREAT={ship:1.6,prop:.6,jet:.8,dart:1,fighter:1.6,bomber:4,heli:2.5,tank:1.2,turret:1.5,boat:1.4,truck:.4};
function newDirector(){return{threat:3,power:2,stress:0,life:3.2,dom:0,need:0,spawn:1,armor:1,drop:1}}
function updateDirector(dt){
  const D=G.dm||(G.dm=newDirector()),gl=gunLevel();
  let th=0;
  for(const e of G.air)if(!e.dead&&e.y>0&&e.y<H){th+=(THREAT[e.k]||1)*(e.heavy?1.6:1);if(e.born==null)e.born=G.t}
  for(const e of G.gr)if(!e.dead&&e.y>0&&e.y<H){th+=e.k==='rail'?(e.car==='flak'?1.5:.7):(THREAT[e.k]||1)*(e.heavy?2:1);if(e.born==null)e.born=G.t}
  th+=G.eb.length*.12;if(G.boss&&G.boss.phase==='fight')th+=5+G.level*.4;
  const pw=gl*G.PL.dmg*G.PL.fire*(gl>=4?1.25:1)+(G.shield>0?2:0)+G.bombs*.35+G.msl*.12;
  const a=1-Math.exp(-dt/1.5);D.threat+=(th-D.threat)*a;D.power+=(pw-D.power)*a;D.stress*=Math.exp(-dt/14);
  const target=lerp(3.2,2.2,clamp(G.I||0));                         // seconds a visible enemy should last
  const want=lerp(3,10,clamp(G.I||0))*(1+.07*(G.level-1));            // how busy the screen should be right now
  const dom=clamp(.6*clamp((want-D.threat)/want,-1,1)+.4*clamp((target-D.life)/target,-1,1),-1,1); // + : player clears everything at once
  const need=clamp(D.threat/(D.power*1.6+2)-1,-1,1.5)+D.stress*.6+(G.lives<=1?.5:0)+(gl<=1&&G.I>.3?.3:0); // + : outgunned
  D.need=need;D.dom+=(clamp(dom-Math.max(0,need),-1,1)-D.dom)*(1-Math.exp(-dt/3));
  D.spawn=clamp(1+D.dom*.5,.7,1.5);
  D.armor=clamp(1+D.dom*.35,.85,1.35)*(1+.1*(gl-1));
  D.drop=clamp(1-D.dom*.7+Math.max(0,need)*.5,.35,2.2);
}
function lootKind(cargo,RN=Math.random){
  const D=G.dm||newDirector(),gl=gunLevel(),w={pow:cargo?2:4.2,shield:1.8,med:cargo?1.8:1,msl:cargo?2.4:1.6,bomb:cargo?1.8:1.4};
  if(D.need>0&&gl<=2)w.pow*=2.5;               // outgunned: bring the guns back first
  if(D.dom>.25||gl>=6)w.pow*=.25;              // already dominant: no more firepower
  if(G.lives<G.maxLives&&D.need>.3)w.med*=2.5;if(G.lives>=G.maxLives)w.med=0;
  if(G.eb.length>12)w.shield*=2;if(D.need>.8)w.bomb*=2;if(G.bombs>=G.bombMax)w.bomb=0;
  let tot=0;for(const k in w)tot+=w[k];let r=RN()*tot;for(const k in w){r-=w[k];if(r<=0)return k}return 'msl';
}
function drop(x,y,chance,cargo,ls){
  const RN=ls!=null?mulberry((ls*4294967295)>>>0):Math.random;
  if(RN()>chance*(G.dm?G.dm.drop:1))return;
  const k=lootKind(cargo,RN);
  G.items.push({k,x,y,t:0});
}
function boom(x,y,size=1,ground=false,water=false){
  // Esplosione a strati: flash iniziale, nucleo caldo, schegge, fumo e doppia onda d'urto.
  // Il budget è limitato per non saturare il frame su telefoni e scene già affollate.
  const budget=G.parts.length>220?.35:G.parts.length>150?.6:1;
  const pk=(Q.low?.45:1)*budget;
  const count=Math.max(4,Math.round(18*size*pk));
  for(let i=0;i<count;i++){
    const a=Math.random()*6.2832,s=(48+Math.random()*168)*size;
    G.parts.push({t:'f',x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s,life:.28+Math.random()*.38,max:.66,s:2+Math.random()*5*size});
  }
  // Flash bianco molto breve, reso come scintille quadrate dal renderer già presente.
  for(let i=0;i<Math.max(3,Math.round(7*size*pk));i++){
    const a=Math.random()*6.2832,s=18+Math.random()*105;
    G.parts.push({t:'k',x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s,life:.055+Math.random()*.045,max:.1,s:2+Math.random()*3*size});
  }
  for(let i=0;i<Math.max(3,Math.round(8*size*pk));i++){
    const a=Math.random()*6.2832,s=Math.random()*48;
    G.parts.push({t:'s',x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s-12,life:.75+Math.random()*.85,max:1.6,s:6+Math.random()*9*size});
  }
  for(let i=0;i<Math.max(3,Math.round(7*size*pk));i++){
    const a=Math.random()*6.2832,s=65+Math.random()*145;
    G.parts.push({t:'d',x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s,life:.42+Math.random()*.48,max:.9,s:1.5+Math.random()*2.8*size});
  }
  G.parts.push({t:'r',x,y,life:.42,max:.42,s:18*size});
  G.parts.push({t:'r',x,y,life:.24,max:.24,s:9*size});
  if(ground&&!water){G.decals.push({x,wy:G.scroll+(H-y),r:9+size*5});if(G.decals.length>40)G.decals.shift()}
  if(water){
    // Spruzzi freddi e cerchi concentrici per le esplosioni navali.
    for(let i=0;i<Math.max(6,Math.round(10*size*pk));i++){
      const a=Math.random()*Math.PI*2,v=35+Math.random()*115;
      G.parts.push({t:'k',water:1,x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-25,life:.2+Math.random()*.22,max:.45,s:2+Math.random()*3});
    }
    G.parts.push({t:'r',water:1,x,y,life:.65,max:.65,s:20*size});
    G.parts.push({t:'r',water:1,x,y,life:.42,max:.42,s:11*size});
  }
  SFX.boom(size);
}
function hurt(){
  if(G.inv>0)return;
  if(G.shield>0){G.shield=0;G.inv=1;boom(G.p.x,G.p.y,.6);return}
  if(G.combo>=5)pop(G.p.x,G.p.y-30,'COMBO LOST','#ff6b6b',13,.8);G.combo=0;G.comboT=0;G.mult=1;
  if(G.dm)G.dm.stress+=1;G.lives--;G.inv=2.2;G.shake=.4;G.hitstop=Math.max(G.hitstop||0,.085);G.hurtT=.5;boom(G.p.x,G.p.y,1.5);SFX.hurt();
  
  if(G.lives<=0)gameOver();
}
function victory(){
  set_state('over');G.won=true;G.overT=0;cv.classList.remove('playing');SFX.clear&&SFX.clear();
  const run={score:G.score,dist:Math.round((G.distBase||0)+G.scroll),gun:gunLevel(),lvl:NSTAGES,pilot:G.pilotKey,combo:G.bestCombo};
  if(run.score>localBest.score)set_localBest({score:run.score,dist:Math.max(run.dist,localBest.dist)});try{localStorage.setItem('vr_best',JSON.stringify(localBest))}catch(e){}
  LB.lastRun=run;LB.lastStatus='You saved the Earth.';setTimeout(()=>{showOverlay('victory');saveRun(run)},600);
}
function gameOver(){
  set_state('over');G.p.dead=true;G.overT=0;boom(G.p.x,G.p.y,2.2);cv.classList.remove('playing');setMusic('silent');SFX.over();
  const run={score:G.score,dist:Math.round((G.distBase||0)+G.scroll),gun:gunLevel(),lvl:G.level,pilot:G.pilotKey,combo:G.bestCombo};
  let newLocal=false;
  if(run.score>localBest.score){set_localBest({score:run.score,dist:Math.max(run.dist,localBest.dist)});newLocal=true}
  else if(run.dist>localBest.dist)localBest.dist=run.dist;
  try{localStorage.setItem('vr_best',JSON.stringify(localBest))}catch(e){}
  LB.lastRun=run;LB.lastStatus=newLocal?'New personal best!':'';
  setTimeout(()=>{showOverlay('over');saveRun(run)},1000);
}

export { THREAT, boom, drop, gameOver, hurt, lootKind, newDirector, updateDirector, victory };
