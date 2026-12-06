// Aurora Squadron — Aggiornamento di ogni fotogramma.
import { H, PATTERNS, Q, W, angDiff, clamp, lerp, lerpAng } from './core.js';
import { AU, SFX } from './audio.js';
import { THM, WORLD, pumpChunks, railX, riverX, roadX, typeAt } from './terrain.js';
import { NSTAGES, stageCfg } from './campaign.js';
import { updWeather } from './actors2d.js';
import { G, gunLevel, keys, newCloud, state } from './state.js';
import { nextStage, supportCheck } from './flow.js';
import { flyPlan, groundOK, pathPos, runScript, sailShip, shipFire } from './spawn.js';
import { boom, hurt, updateDirector, victory } from './director.js';
import { hitBoss, makeBoss, updateBoss } from './bosses.js';
import { killEnemy, pop, updateCoins, updateMissiles } from './combat.js';
import { ITEM } from './draw.js';

function musicMode(){
  if(state==='menu')return'menu';
  if(state==='over')return G.overT>2.2?'menu':'silent';
  if(state==='pause')return AU.mode;
  return G.phase==='boss'?'boss':G.phase==='warn'?'warn':G.phase==='clear'?'victory':'run';
}
// Impatti leggibili e danni progressivi, con budget adattivo per dispositivi mobili.
function hitFX(x,y,power=1){
  const n=Q.low?2:4;
  for(let i=0;i<n;i++){
    const a=Math.random()*Math.PI*2,v=(35+Math.random()*105)*power;
    G.parts.push({t:i%2?'d':'k',x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v,life:.12+Math.random()*.16,max:.28,s:1.5+Math.random()*2.5*power});
  }
  G.parts.push({t:'r',x,y,life:.16,max:.16,s:5+power*4});
  if(G.parts.length>300)G.parts.splice(0,G.parts.length-300);
}
function damageFX(e,dt,speed){
  if(e.dead||e.gone||e.hp==null||!e.mhp||e.hp/e.mhp>.68)return;
  const ratio=clamp(e.hp/e.mhp),severe=ratio<.3;
  e.dmgFxT=(e.dmgFxT||0)-dt;
  if(e.dmgFxT>0)return;
  e.dmgFxT=severe?.055:.13;
  const spread=(Math.random()-.5)*(e.r||12);
  G.parts.push({t:'s',x:e.x+spread,y:e.y+(e.k==='heli'?8:4),vx:(Math.random()-.5)*15,vy:18+speed*.16,life:severe?.95:.65,max:severe?.95:.65,s:(e.r||12)*(.45+Math.random()*.35)});
  if(severe&&Math.random()<.78)G.parts.push({t:'f',x:e.x+spread,y:e.y+5,vx:(Math.random()-.5)*20,vy:10+speed*.12,life:.22+Math.random()*.18,max:.4,s:3+Math.random()*4});
  if(G.parts.length>300)G.parts.splice(0,G.parts.length-300);
}
function update(dt){
  // Hit-stop breve sui colpi importanti: rallenta il mondo per pochi millisecondi,
  // senza sospendere il loop audio o l'input del browser.
  if(G.hitstop>0){G.hitstop=Math.max(0,G.hitstop-dt);dt*=.12}
  G.t+=dt;if(state==='over')G.overT+=dt;
  if(state==='play'){
    if(G.phase==='run'){
      const pr=clamp((G.scroll-G.lvlStart)/G.lvlLen),cf=stageCfg(G.level);G.I=clamp(pr/.92);
      G.D=lerp(cf.dMin,cf.dMax,G.I);
      if(pr>=1){G.phase='warn';G.phaseT=0;G.banner='WARNING';G.bannerSub='GIANT ENEMY INBOUND';G.bannerT=3.2;SFX.warn()}
    }else if(G.phase==='warn'){G.phaseT+=dt;if(G.phaseT>3.4&&!G.boss){makeBoss();G.phase='boss';G.bossDrop=5}}
    else if(G.phase==='clear'){G.phaseT+=dt;G.I=Math.max(0,G.I-dt*.4);if(G.phaseT>4.8&&!G.fadeDir&&G.fade<=0)G.fadeDir=1}
    G.supCd-=dt;G.medCd-=dt;if((G.supChk-=dt)<=0){G.supChk=1;supportCheck()}
  }
  if(G.fadeDir){G.fade=clamp(G.fade+G.fadeDir*dt/.9);
    if(G.fadeDir>0&&G.fade>=1){if(G.phase==='clear'){if(G.level>=NSTAGES){G.fadeDir=0;victory();return}nextStage()}G.fadeDir=-1}
    else if(G.fadeDir<0&&G.fade<=0)G.fadeDir=0}
  const cf=stageCfg(Math.min(G.level+(G.phase==='clear'?1:0),NSTAGES));
  const target=state==='menu'?55:G.phase==='run'?lerp(cf.spMin,cf.spMax,G.I):G.phase==='clear'?cf.spMin:60;
  G.speed+=(target-G.speed)*Math.min(1,dt*(G.phase==='run'?2:.8));
  const speed=G.speed;
  G.scroll+=speed*dt;
  pumpChunks(Q.low?3:4);
  for(const k of['inv','shake','msgT','bannerT','hurtT','muzzle','shield','briefT','tutT'])if(G[k]>0)G[k]-=dt;
  const p=G.p;
  p.blinkT-=dt;if(p.blinkT<=0){p.blink=.12;p.blinkT=2+Math.random()*3}if(p.blink>0)p.blink-=dt;
  if(state==='play'){
    G.score=G.kills+Math.floor(((G.distBase||0)+G.scroll)/10);
    if(G.boost>0){G.boostT-=dt;if(G.boostT<=0){G.boost=0;G.boostT=0;pop(G.p.x,G.p.y-34,'POWER DOWN','#ff9f6b',13,.8);SFX.down()}}
    let vx=0,vy=0;const sp=240*G.PL.spd;
    if(keys['arrowleft']||keys['a'])vx-=1;if(keys['arrowright']||keys['d'])vx+=1;
    if(keys['arrowup']||keys['w'])vy-=1;if(keys['arrowdown']||keys['s'])vy+=1;
    if(p.tx!=null){const tx=clamp(p.tx,16,W-16),ty=clamp(p.ty,80,H-28),dx=tx-p.x,dy=ty-p.y,d=Math.hypot(dx,dy),m=Math.min(d,Math.max(420*G.PL.spd*dt,d*Math.min(1,dt*12*G.PL.spd)));
      if(d>.01){p.x+=dx/d*m;p.y+=dy/d*m}vx=clamp(dx/26,-1,1)}
    else{p.x+=vx*sp*dt;p.y+=vy*sp*dt}
    p.x=clamp(p.x,16,W-16);p.y=clamp(p.y,80,H-28);
    p.bank+=(vx-p.bank)*Math.min(1,dt*8);
    p.look+=(vx*.9-p.look)*Math.min(1,dt*6);
    const gl=gunLevel();
    G.fire-=dt;
    if(G.fire<=0&&G.phase!=='clear'){G.fire=(gl>=5?.13:gl>=3?.16:.19)/G.PL.fire;G.muzzle=.05;SFX.shot();
      for(const[dx,a]of PATTERNS[gl-1])G.pb.push({x:p.x+dx,y:p.y-20,vx:Math.sin(a)*600,vy:-Math.cos(a)*600,dmg:G.PL.dmg})}
    // top gun levels add auto-firing homing rockets: a pair at level 4-5, two pairs at level 6
    if(gl>=4&&G.phase!=='clear'){G.amT=(G.amT||0)-dt;if(G.amT<=0){G.amT=gl>=6?.75:gl>=5?.95:1.25;const n=gl>=6?4:2;
      for(let i=0;i<n;i++){const side=i%2?1:-1;G.missiles.push({x:p.x+side*(10+(i>>1)*6),y:p.y+2,vx:side*120,vy:-60,sp:150,t:0,tg:null,mini:1})}}}
    if((G.puff-=dt)<=0){G.puff=.06;G.parts.push({t:'p',x:p.x+(Math.random()-.5)*4,y:p.y+16,vx:(Math.random()-.5)*10,vy:40,life:.5,max:.5,s:2.5+Math.random()*1.5})}
    updateDirector(dt);
    if(G.phase==='run'){
      const D=Math.min(1,G.D),pr=(G.scroll-G.lvlStart)/G.lvlLen,n=G.level,sm=G.dm?G.dm.spawn:1;
      runScript();
    }
    if(G.boss)updateBoss(dt);
  }else{p.bank*=.9}
  G.cdT=(G.cdT??4)-dt;if(G.cdT<=0){G.cdT=9+Math.random()*9;const r=Math.random();G.cdGoal=r<.28?0:r<.5?.25:r<.78?.65:1}
  G.cd=(G.cd||0)+((G.cdGoal||0)-(G.cd||0))*(1-Math.exp(-dt/3));
  const WCL=(WORLD[THM[THM.length-1].th]||{}).clouds||0;if((G.sC-=dt)<=0&&WCL&&Math.random()<WCL+.001){const c=newCloud();c.hi=G.cd>.3&&Math.random()<.55;c.s*=lerp(1,1.9,G.cd);c.a=c.hi?lerp(.38,.62,G.cd):c.a;if(c.hi)c.v*=1.3;G.clouds.push(c);G.sC=lerp(5.5,.32,G.cd)*(.6+Math.random()*.8)}
  for(const c of G.clouds)c.y+=speed*c.v*dt;updWeather(dt,speed);
  G.clouds=G.clouds.filter(c=>c.y<H+40);

  const es=95+95*Math.min(1,G.D);
  for(const b of G.pb){b.x+=b.vx*dt;b.y+=b.vy*dt}
  G.pb=G.pb.filter(b=>b.y>-4&&b.x>-20&&b.x<W+20);
  for(const b of G.eb){b.x+=b.vx*dt;b.y+=b.vy*dt}
  G.eb=G.eb.filter(b=>b.y<H+20&&b.y>-20&&b.x>-20&&b.x<W+20);

  const alive=state==='play',canShoot=alive&&(G.phase==='run'||G.phase==='boss');
  const fireMul=lerp(1.4,.8,Math.min(1,G.D));
  const aim=(x,y,s,r=4,spread=0)=>{const a=Math.atan2(p.y-y,p.x-x)+spread;G.eb.push({x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s,r})};
  for(const e of G.air){
    if(e.k==='prop'){
      e.pt+=dt;if(e.pt<0){e.x=-999;e.y=-999;continue}
      const a=pathPos(e,e.pt);if(e.x<-500){e.x=a[0];e.y=a[1]}else{const k=1-Math.exp(-dt*9);e.x+=(a[0]-e.x)*k;e.y+=(a[1]-e.y)*k}
      if(e.y>H+40||e.pt>40){e.gone=1;continue}
      if(canShoot&&e.y>30&&e.y<H*.55){e.cd-=dt;if(e.cd<=0){e.cd=(2.2+((e.i||0)*.37+(e.vol=(e.vol||0)+1)*.618)%1*2.6)*fireMul;aim(e.x,e.y,es*.9)}}
    }else if(e.k==='heli'){e.t+=dt;e.rot+=dt*28;
      // helicopters never park: they drift in slow, smooth figure-eights, then peel off to the side
      const leave=e.t>e.stay,side=0;
      const tvx=leave?(W/2-e.x)*.1:Math.cos(e.t*.55+e.ph)*46+(W/2-e.x)*.15,tvy=leave?85:(e.y<e.ty?60:Math.sin(e.t*.8+e.ph)*16+5);
      const kk=1-Math.exp(-dt*1.1);e.vx+=(tvx-e.vx)*kk;e.vy2+=(tvy-e.vy2)*kk;e.x+=e.vx*dt;e.y+=e.vy2*dt;
      if(e.y>H+60)e.gone=1;
      if(canShoot&&e.y>20){e.cd-=dt;if(e.cd<=0){e.cd=2.3*fireMul;e.burst=e.heavy?5:3;e.bt=0}
        if(e.burst>0){e.bt-=dt;if(e.bt<=0){e.bt=.13;e.burst--;
          if(e.heavy){for(const s of[-.25,0,.25])aim(e.x,e.y+12,es,4,s)}else aim(e.x,e.y+12,es)}}}}
    else{flyPlan(e,dt);
      if(e.k==='jet'&&!e.hive&&canShoot&&e.y>50&&e.y<H*.5){e.cd-=dt;if(e.cd<=0){e.cd=2*fireMul;aim(e.x,e.y+10,es*.95)}}
      if(e.k==='fighter'||e.k==='bomber'){e.cd-=dt;
        if(e.cd<=0&&e.y>20&&e.y<H*.62&&canShoot){
          if(e.k==='fighter'){if(e.st!=='break'){e.cd=1.5*fireMul;for(const da of[-.2,0,.2])aim(e.x,e.y+12,es,4,da)}}
          else{e.cd=1.3*fireMul;for(const ox of[-24,24])aim(e.x+ox,e.y+8,es*.9,5);
            if((e.vol=(e.vol||0)+1)%3===0)for(let i=0;i<8;i++){const aa=i/8*6.28;G.eb.push({x:e.x,y:e.y,vx:Math.cos(aa)*100,vy:Math.sin(aa)*100,r:4})}}}}}
    if(e.x>-500){if(e.px!==undefined){const dx=e.x-e.px,dy=e.y-e.py;if(dx*dx+dy*dy>.0004){const hd=Math.atan2(dy,dx),prev=e.hd??hd,na=lerpAng(prev,hd,1-Math.exp(-dt*(e.k==='heli'?2:7)));e.bank=lerp(e.bank||0,clamp(angDiff(prev,na)/Math.max(dt,.001)*.34,-.45,.45),1-Math.exp(-dt*5));e.hd=na;if(e.k==='prop')e.ang=na}}e.px=e.x;e.py=e.y}
    if(alive&&!e.dead&&!e.under&&Math.hypot(e.x-p.x,e.y-p.y)<e.r+G.PL.hit+3&&G.inv<=0){if(e.k!=='bomber'&&e.k!=='heli'){e.dead=1;boom(e.x,e.y)}hurt()}
  }
  if(G.trains)for(const id in G.trains){const T=G.trains[id];if(!T.loco)T.v*=Math.pow(.25,dt);T.wy+=T.v*dt}
  G.trainCd=(G.trainCd||0)-dt;
  for(const e of G.gr){
    if(e.k==='tank'&&e.road){e.wy-=14*dt;const nx=roadX(e.wy);e.dir=Math.atan2(2,roadX(e.wy-2)-nx);e.x=nx}
    else if(e.k==='tank'){const sp=e.heavy?8:12,nx=e.x+Math.cos(e.dir)*sp*dt,nw=e.wy-Math.sin(e.dir)*sp*dt;
      // look a little ahead: never roll into water, houses, woods or cliffs
      if(groundOK(nx+Math.cos(e.dir)*14,nw-Math.sin(e.dir)*14)&&groundOK(nx+Math.cos(e.dir+.5)*12,nw-Math.sin(e.dir+.5)*12)&&groundOK(nx+Math.cos(e.dir-.5)*12,nw-Math.sin(e.dir-.5)*12)){e.x=nx;e.wy=nw}
      else if(e.tdir==null)e.tdir=e.dir+Math.PI*(.6+.8*(((e.ls||.5)*9.7+(e.turns=(e.turns||0)+1)*.618)%1));if(e.tdir!=null){e.dir=lerpAng(e.dir,e.tdir,1-Math.exp(-dt*2.2));if(Math.abs(angDiff(e.dir,e.tdir))<.05)e.tdir=null}}
    else if(e.k==='rail'){const T=G.trains[e.tid];e.wy=T.wy+(T.v<0?e.i*25:-e.i*25);e.x=railX(e.wy);const s2=Math.sign(T.v)||-1,dx=railX(e.wy+s2*2)-e.x;e.dir=Math.atan2(-s2*2,dx)}
    else if(e.k==='truck'){e.wy-=24*dt;const nx=roadX(e.wy);e.dir=Math.atan2(2,roadX(e.wy-2)-nx);e.x=nx}
    else if(e.k==='boat'&&e.cls)sailShip(e,dt);
    else if(e.k==='boat'&&e.river){e.wy+=e.vy*dt;e.x=riverX(e.wy)+e.off;e.dir=Math.atan2(-Math.sign(e.vy),riverX(e.wy+Math.sign(e.vy)*2)-riverX(e.wy))}
    else if(e.k==='boat'){const nx=e.x+e.vx*dt,f=Math.sign(e.vx)*18;if(typeAt(nx+f,e.wy)<=1&&typeAt(nx+f,e.wy+8)<=1&&typeAt(nx+f,e.wy-8)<=1)e.x=nx;else e.vx*=-1}
    e.y=H-(e.wy-G.scroll);
    if(e.k==='truck'||(e.k==='rail'&&e.car!=='flak'))continue;
    e.ang=lerpAng(e.ang??Math.PI/2,Math.atan2(p.y-e.y,p.x-e.x),1-Math.exp(-dt*3));
    const inRange=e.y>30&&e.y<p.y-50&&canShoot&&G.phase==='run';
    if(e.cls){shipFire(e,dt,inRange,fireMul,es,aim);continue}
    if(e.k==='turret'||e.car==='flak'){e.cd-=dt;if(e.cd<=0&&inRange){e.cd=2*fireMul;e.burst=2;e.bt=0}
      if(e.burst>0){e.bt-=dt;if(e.bt<=0){e.bt=.16;e.burst--;aim(e.x+Math.cos(e.ang)*18,e.y+Math.sin(e.ang)*18,es*1.1)}}}
    else{e.cd-=dt;if(e.cd<=0&&inRange){e.cd=(1.8+1.3*(((e.ls||.5)*7.1+(e.vol=(e.vol||0)+1)*.618)%1))*fireMul;
      const n=e.k==='boat'||e.heavy?2:1;for(let i=0;i<n;i++)aim(e.x+Math.cos(e.ang)*14,e.y+Math.sin(e.ang)*14,es,4,n>1?(i-.5)*.16:0)}}
  }
  // Fumo e fiammate persistenti seguono gli obiettivi danneggiati.
  for(const e of G.air)damageFX(e,dt,speed);
  for(const e of G.gr)damageFX(e,dt,speed);
  // player bullets vs enemies and boss
  const hitList=G.air.concat(G.gr);
  const armorK=1;
  for(const b of G.pb){
    for(const e of hitList){if(e.dead||e.gone||b.hit||e.y<8||e.under)continue;
      if(Math.abs(b.x-e.x)<e.r&&Math.abs(b.y-e.y)<e.r+5){b.hit=1;e.hp-=(b.dmg||1)*armorK;e.flash=.06;
        hitFX(b.x,b.y,.72);
        if(e.hp<=0)killEnemy(e)}}
    if(!b.hit&&hitBoss(b.x,b.y,b.dmg||1)){b.hit=1;G.parts.push({t:'f',x:b.x,y:b.y,vx:0,vy:0,life:.08,max:.08,s:5})}
  }
  if(state==='play')updateMissiles(dt);
  updateCoins(dt);
  if(G.bombT>0){G.bombT-=dt;if(G.bombT>.7)G.eb=[]}if(G.flashT>0)G.flashT-=dt;if(G.comboT>0){G.comboT-=dt;if(G.comboT<=0){G.combo=0;G.mult=1}}if(G.multFlash>0)G.multFlash-=dt;
  for(const q of G.pops){q.t+=dt;q.y-=34*dt}G.pops=G.pops.filter(q=>q.t<q.life);if(G.btnFlash>0)G.btnFlash-=dt;
  for(const e of hitList)if(e.flash>0)e.flash-=dt;
  G.pb=G.pb.filter(b=>!b.hit);
  G.air=G.air.filter(e=>!e.dead&&!e.gone&&e.y<H+60);
  G.gr=G.gr.filter(e=>!e.dead&&!e.gone&&e.y<H+50&&e.y>-260);
  if(alive)for(const b of G.eb)if(Math.hypot(b.x-p.x,b.y-p.y)<b.r+G.PL.hit){hitFX(b.x,b.y,1.1);b.y=H+99;hurt()}
  for(const it of G.items){it.t+=dt;if(it.ph==null){it.ph=Math.random()*6;it.vx=0;it.vy=0}
    const dx=p.x-it.x,dy=p.y-it.y,d=Math.hypot(dx,dy)||1;
    if(it.sup){it.y+=38*dt;it.x+=Math.sin(it.t*1.3+it.ph)*10*dt}
    else{ // power-ups float: slow drift, a lazy wander, and they shy away from the player until caught
      let ax=Math.sin(it.t*1.1+it.ph)*26,ay=24+Math.cos(it.t*.9+it.ph)*10;
      if(alive&&d<150&&d>=G.magnet){const f=(1-d/150)*150;ax-=dx/d*f;ay-=dy/d*f*.8}
      if(it.x<26)ax+=60;if(it.x>W-26)ax-=60;if(it.y<60)ay+=50;
      const kk=1-Math.exp(-dt*2.2);it.vx+=(ax-it.vx)*kk;it.vy+=(ay-it.vy)*kk;it.x+=it.vx*dt;it.y+=it.vy*dt}
    if(alive&&d<G.magnet){it.x+=dx/d*(G.magnet>100?260:180)*dt;it.y+=dy/d*(G.magnet>100?260:180)*dt}
    if(alive&&d<20){it.got=1;SFX.pick();
      const pc=ITEM[it.k][1];
      if(it.k==='med'){G.lives=Math.min(G.maxLives,G.lives+1);pop(it.x,it.y,'+1 LIFE',pc,14,.9)}
      else if(it.k==='shield'){G.shield=G.shieldTime;pop(it.x,it.y,'SHIELD '+Math.round(G.shieldTime)+'s',pc,14,.9)}
      else if(it.k==='bomb'){G.bombs=Math.min(G.bombMax,G.bombs+1);pop(it.x,it.y,'+1 BOMB',pc,14,.9);G.btnFlash=1.2}
      else if(it.k==='msl'){G.msl=Math.min(6,G.msl+2);pop(it.x,it.y,'+2 MISSILES',pc,14,.9);G.btnFlash=1.2}
      else{const g0=gunLevel();if(g0<6)G.boost++;G.boostT=G.boostTime;pop(it.x,it.y,'POWER x'+gunLevel()+' \u00b7 '+Math.round(G.boostTime)+'s',pc,14,.9);if(g0<4&&gunLevel()>=4)pop(W/2,H*.42,'HOMING ROCKETS ONLINE','#7fdcff',13,1.2);else if(g0<6&&gunLevel()>=6)pop(W/2,H*.42,'ROCKET SWARM','#7fdcff',13,1.2)}
      }}
  G.items=G.items.filter(i=>!i.got&&i.y<H+20&&(i.sup||i.t<14));
  for(const q of G.parts){q.life-=dt;q.x+=q.vx*dt;q.y+=q.vy*dt;q.vx*=.93;q.vy*=.93;if(q.t==='s')q.y+=speed*dt*.6}
  G.parts=G.parts.filter(q=>q.life>0);
}

export { musicMode, update };
