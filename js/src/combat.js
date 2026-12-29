// Aurora Squadron — Punteggio, combo, monete, colpi ai nemici, bomba e missili.
import { H, W, clamp, ctx, fmtInt } from './core.js';
import { SFX } from './audio.js';
import { G, state } from './state.js';
import { boom, drop } from './director.js';
import { damageBoss, hitBoss, killBoss } from './bosses.js';

const COMBO_TIME=1.8;
function pop(x,y,text,col='#ffffff',size=13,life=.72){G.pops.push({x:clamp(x,24,W-24),y,text,col,size,t:0,life});if(G.pops.length>28)G.pops.shift()}
function score(pts,x,y){
  G.combo++;G.comboT=COMBO_TIME;if(G.combo>G.bestCombo)G.bestCombo=G.combo;
  const m=1+Math.min(6,Math.floor(G.combo/4))*.5;
  if(m>G.mult){G.mult=m;G.multFlash=.7;pop(x,y-18,'COMBO x'+m,'#ff5fd2',16,.9);SFX.combo()}
  const v=Math.round(pts*m);G.kills+=v;pop(x,y,'+'+fmtInt(v),m>1?'#ffd36b':'#ffffff',m>1?14:12);
}
function killEnemy(e){
  if(e.dead)return;G.hitstop=Math.max(G.hitstop||0,e.k==='bomber'?.085:e.heavy?.06:e.k==='heli'?.05:.028);if(G.dm&&e.born!=null)G.dm.life+=(G.t-e.born-G.dm.life)*.15;e.dead=1;score(e.pts,e.x,e.y);const gnd=e.wy!==undefined;
  boom(e.x,e.y,e.k==='bomber'?2.4:e.k==='prop'?.9:e.k==='heli'?1.6:1.3,gnd,e.k==='boat');if(gnd||e.k==='bomber'||e.k==='heli')G.shake=Math.max(G.shake,.15);
  if(e.form){const f=G.forms[e.form];f.killed++;if(f.killed===f.n){const bonus=150*f.n;G.kills+=bonus;pop(e.x,e.y-20,'SQUADRON +'+fmtInt(bonus),'#7fdcff',15,1);SFX.squad();drop(e.x,e.y,.75,0,e.ls)}}
  else if(e.k==='rail')drop(e.x,e.y,{loco:.4,wagon:.5,flak:.2}[e.car],e.car==='wagon',e.ls);
  else drop(e.x,e.y,{jet:.07,dart:.12,fighter:.32,bomber:1,heli:e.heavy?.9:.35,boat:e.cls==='dd'?1:e.cls==='sub'?.6:.22,tank:e.heavy?.5:.14,truck:.2,turret:.18}[e.k]||0,e.k==='truck'||e.k==='boat',e.ls);
  // trains: stop when the engine is hit, big bonus for the whole convoy
  if(e.k==='rail'&&G.trains){const T=G.trains[e.tid];if(T){if(e.car==='loco'){T.loco=false;G.shake=Math.max(G.shake,.4)}if(--T.left<=0){const v=400*G.level;G.kills+=v;pop(e.x,e.y-24,'TRAIN DESTROYED +'+fmtInt(v),'#ffd36b',15,1.1);SFX.squad();G.shake=Math.max(G.shake,.6);drop(e.x,e.y,1,1)}}}
  // the screen shakes for heavy kills and for chains of quick kills
  const heavyK=e.k==='bomber'?.45:e.k==='heli'?(e.heavy?.32:.2):e.k==='tank'&&e.heavy?.3:e.k==='turret'?.18:0;if(heavyK)G.shake=Math.max(G.shake,heavyK);
  G.kw=(G.kw||[]).filter(t=>G.t-t<.7);G.kw.push(G.t);if(G.kw.length>=3)G.shake=Math.max(G.shake,Math.min(.5,.07*G.kw.length));
  {const big=e.k==='bomber'||e.heavy||e.car==='loco',n=(G.kw.length>=3?Math.min(9,G.kw.length+2):0)+(big?6:0)+(e.form&&G.forms[e.form]&&G.forms[e.form].killed===G.forms[e.form].n?6:0);if(n)spawnCoins(e.x,e.y,n)}
}
function spawnCoins(x,y,n){G.coins=G.coins||[];for(let i=0;i<n;i++){const a=Math.random()*6.283,v=50+Math.random()*110;G.coins.push({x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-40,t:0,ph:Math.random()*6})}}
function updateCoins(dt){if(!G.coins)return;const p=G.p,alive=!p.dead&&state==='play';
  for(const c of G.coins){c.t+=dt;c.vx*=Math.pow(.25,dt);c.vy+=(40-c.vy)*(1-Math.exp(-dt*1.5));c.x+=c.vx*dt;c.y+=c.vy*dt;
    const dx=p.x-c.x,dy=p.y-c.y,d=Math.hypot(dx,dy)||1;if(alive&&c.t>.35&&d<75){c.x+=dx/d*320*dt;c.y+=dy/d*320*dt}
    if(alive&&d<16){c.got=1;G.coinN=(G.coinN||0)+1;const v=10*G.level*G.mult;G.kills+=v;SFX.coin();if(Math.random()<.35)pop(c.x,c.y,'+'+fmtInt(v),'#ffd84a',10,.5)}}
  G.coins=G.coins.filter(c=>!c.got&&c.t<7&&c.y<H+20)}
let COINS=null;function coinSpr(){if(COINS)return COINS;const c=document.createElement('canvas');c.width=c.height=36;const g=c.getContext('2d');g.scale(3,3);const gr=g.createRadialGradient(4.4,4.2,.5,6,6,5.6);gr.addColorStop(0,'#fff6c0');gr.addColorStop(.45,'#ffd23a');gr.addColorStop(1,'#b8740c');g.fillStyle=gr;g.beginPath();g.arc(6,6,5.4,0,7);g.fill();g.strokeStyle='rgba(150,90,10,.8)';g.lineWidth=.9;g.beginPath();g.arc(6,6,3.6,0,7);g.stroke();return COINS=c}
function drawCoins(){if(!G.coins)return;for(const c of G.coins){if(c.t>5&&Math.floor(c.t*10)%2)continue;const sx=Math.abs(Math.cos(c.t*7+c.ph))*.85+.15;
  ctx.save();ctx.translate(c.x,c.y);ctx.fillStyle='rgba(0,0,0,.25)';ctx.beginPath();ctx.ellipse(3,4,5*sx,5,0,0,7);ctx.fill();ctx.scale(sx,1);
  ctx.drawImage(coinSpr(),-6,-6,12,12);ctx.restore()}}
function hitEnemy(e,dmg){if(e.dead||e.gone||e.under||e.x<-100)return;e.hp-=dmg;e.flash=.06;if(e.hp<=0)killEnemy(e)}
// ---- one-shot specials ----
function useBomb(){
  if(state!=='play'||G.bombs<=0||G.bombT>0)return;
  G.bombs--;G.bombT=1.4;G.flashT=.45;G.shake=.9;G.inv=Math.max(G.inv,1.4);G.eb=[];SFX.bomb();
  boom(G.p.x,G.p.y-30,2.4);
  for(const e of G.air.concat(G.gr))if(e.y>-10&&e.y<H+10&&e.x>-10&&e.x<W+10)hitEnemy(e,25);
  const B=G.boss;if(B&&B.phase==='fight'){for(const p of B.parts)if(p.alive){p.hp-=20;if(B.sum)B.hp-=20;if(p.hp<=0){p.alive=false;boom(p.wx,p.wy,2);G.kills+=600*G.level}}if(B.sum){if(B.hp<=0)killBoss(B)}else damageBoss(B,B.x,B.y,40)}
  G.msg='BOMB!';G.msgT=.6;
}
function useMissiles(){
  if(state!=='play'||G.msl<=0||G.mslQ>0)return;
  G.msl--;G.mslQ=10;G.mslT=0;SFX.launch();
}
function findTarget(x,y){
  let best=null,bd=1e9;
  for(const e of G.air.concat(G.gr)){if(e.dead||e.gone||e.under||e.y<14||e.y>H||e.x<0||e.x>W)continue;const d=Math.hypot(e.x-x,e.y-y)-(e.k==='bomber'||e.k==='heli'?60:0);if(d<bd){bd=d;best={e}}}
  const B=G.boss;if(B&&B.phase==='fight'){for(const p of B.parts)if(p.alive){const d=Math.hypot(p.wx-x,p.wy-y);if(d<bd){bd=d;best={part:p}}}
    if(!B.sum){const d=Math.hypot(B.x+B.cx-x,B.y+B.cy-y);if(d<bd){bd=d;best={boss:B}}}}
  return best;
}
function updateMissiles(dt){
  if(G.mslQ>0){G.mslT-=dt;if(G.mslT<=0){G.mslT=.05;G.mslQ--;const side=G.mslQ%2?-1:1;
    G.missiles.push({x:G.p.x+side*14,y:G.p.y,vx:side*160,vy:-40,sp:160,t:0,tg:null})}}
  for(const m of G.missiles){m.t+=dt;
    if(!m.tg||m.tg.e&&(m.tg.e.dead||m.tg.e.gone)||m.tg.part&&!m.tg.part.alive||m.tg.boss&&G.boss!==m.tg.boss)m.tg=findTarget(m.x,m.y);
    let tx=m.x,ty=m.y-200;const B=G.boss;
    if(m.tg){if(m.tg.e){tx=m.tg.e.x;ty=m.tg.e.y}else if(m.tg.part&&B){tx=m.tg.part.wx;ty=m.tg.part.wy}else if(m.tg.boss&&B){tx=B.x+B.cx;ty=B.y+B.cy}}
    m.sp=Math.min(460,m.sp+700*dt);
    const want=Math.atan2(ty-m.y,tx-m.x);let cur=Math.atan2(m.vy,m.vx),d=want-cur;while(d>Math.PI)d-=6.283;while(d<-Math.PI)d+=6.283;
    cur+=clamp(d,-7*dt,7*dt);m.vx=Math.cos(cur)*m.sp;m.vy=Math.sin(cur)*m.sp;m.x+=m.vx*dt;m.y+=m.vy*dt;
    G.parts.push({t:'s',x:m.x-m.vx*.02,y:m.y-m.vy*.02,vx:0,vy:0,life:.35,max:1.5,s:2});
    if(m.tg&&m.tg.e){const e=m.tg.e;if(Math.abs(m.x-e.x)<e.r+4&&Math.abs(m.y-e.y)<e.r+6){m.done=1;boom(m.x,m.y,m.mini?.4:.7);hitEnemy(e,m.mini?2:5)}}
    else if(hitBoss(m.x,m.y,m.mini?2:5)){m.done=1;boom(m.x,m.y,.7)}
    if(m.t>(m.mini?2.2:3)||m.y<-40||m.y>H+40||m.x<-40||m.x>W+40)m.done=1;
  }
  G.missiles=G.missiles.filter(m=>!m.done);
}

export { COINS, COMBO_TIME, coinSpr, drawCoins, findTarget, hitEnemy, killEnemy, pop, score, spawnCoins, updateCoins, updateMissiles, useBomb, useMissiles };
