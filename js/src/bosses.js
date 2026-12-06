// Aurora Squadron — Gli 11 boss: attacchi, parti, ciclo di vita, colpi e disegno.
import { W, clamp, ctx, fmtInt, lerp, lerpAng } from './core.js';
import { SFX } from './audio.js';
import { STAGES } from './campaign.js';
import { SPR, dShadow, dSpr, rollOf } from './models.js';
import { G, gunLevel, state } from './state.js';
import { bossSupply } from './flow.js';
import { boom, hurt } from './director.js';
import { pop } from './combat.js';
import { engineGlow, hpBar } from './renderers.js';

const BOSSES={};
function bossBullet(x,y,a,s,r=5){G.eb.push({x,y,vx:Math.cos(a)*s,vy:Math.sin(a)*s,r,boss:1})}
const bAim=(x,y)=>Math.atan2(G.p.y-y,G.p.x-x);
function bFan(x,y,a,n,sp,s,r=5){for(let i=0;i<n;i++)bossBullet(x,y,a+(i-(n-1)/2)*sp,s,r)}
function bRing(x,y,n,s,off=0,r=4){for(let i=0;i<n;i++)bossBullet(x,y,off+i/n*6.283,s,r)}
function bBeam(b,x,y,a,warn=.9,dur=.7,w=12){b.beams.push({x,y,a,t:0,warn,dur,w})}
const bSpd=b=>(100+b.n*9)*(b.rage?1.12:1);
const cdx=(p,k,v)=>{p.cd[k]=(p.cd[k]??v*.5)-G.dtB;if(p.cd[k]<=0){p.cd[k]=v;return true}return false};
function ellHit(b,x,y,hw,hh,ox=0,oy=0){const dx=(x-b.x-ox)/hw,dy=(y-b.y-oy)/hh;return dx*dx+dy*dy<1}
function wreck(s,x,y,rot,t){if(s)dSpr(s,x,y,rot,1,0,.92,.4);ctx.save();ctx.globalCompositeOperation='lighter';ctx.fillStyle=`rgba(255,120,40,${.35+.35*Math.sin(t*12+x)})`;ctx.beginPath();ctx.arc(x+2,y-2,6,0,7);ctx.fill();ctx.restore()}
function partDraw(b,p,s,rot){if(p.alive){dSpr(s,p.wx,p.wy,rot,1,p.flash);if(p.mhp>0)hpBar(p.wx,p.wy-p.r-8,Math.min(40,p.r*2),p.hp/p.mhp)}else wreck(s,p.wx,p.wy,rot,b.t)}
function fallbackDraw(b){ctx.fillStyle=b.flash>0?'#fff':'#3a4652';ctx.beginPath();ctx.ellipse(b.x,b.y,b.hw||50,b.hh||50,0,0,7);ctx.fill();
  for(const p of b.parts){ctx.fillStyle=p.alive?(p.flash>0?'#fff':'#8a3a44'):'#222';ctx.beginPath();ctx.arc(p.wx,p.wy,p.r,0,7);ctx.fill()}
  ctx.fillStyle='#ff3355';ctx.beginPath();ctx.arc(b.x+b.cx,b.y+b.cy,b.cr*.6,0,7);ctx.fill()}
function drawEye(x,y,eo,rage,r=24){
  ctx.save();ctx.beginPath();ctx.arc(x,y,r,0,7);ctx.fillStyle='#07090c';ctx.fill();ctx.clip();
  if(eo>.02){const a=bAim(x,y),ix=x+Math.cos(a)*r*.3,iy=y+Math.sin(a)*r*.3*eo;
    ctx.fillStyle='#1c0a10';ctx.beginPath();ctx.ellipse(x,y,r*.92,r*.84*eo,0,0,7);ctx.fill();
    ctx.globalCompositeOperation='lighter';const ig=ctx.createRadialGradient(ix,iy,0,ix,iy,r*.6);ig.addColorStop(0,rage?'#ffd0d0':'#ffb0c0');ig.addColorStop(.35,rage?'#ff2030':'#ff3060');ig.addColorStop(1,'rgba(120,0,30,0)');
    ctx.fillStyle=ig;ctx.beginPath();ctx.arc(ix,iy,r*.6,0,7);ctx.fill();ctx.globalCompositeOperation='source-over';
    ctx.fillStyle='#050203';ctx.beginPath();ctx.ellipse(ix,iy,r*.11,r*.33*eo,0,0,7);ctx.fill()}
  ctx.fillStyle='#2c3640';ctx.fillRect(x-r-2,y-r-2,2*r+4,(r+2)*(1-eo));ctx.fillRect(x-r-2,y+r*eo,2*r+4,r+2);ctx.restore();
  ctx.strokeStyle='#0c1014';ctx.lineWidth=3;ctx.beginPath();ctx.arc(x,y,r,0,7);ctx.stroke();
}
function spinBlades(x,y,r,t,n,col='rgba(16,18,22,.8)',w=3){ctx.save();ctx.translate(x,y);ctx.fillStyle='rgba(20,24,28,.16)';ctx.beginPath();ctx.arc(0,0,r,0,7);ctx.fill();
  ctx.strokeStyle=col;ctx.lineWidth=w;ctx.lineCap='round';for(let i=0;i<n;i++){const a=t+i/n*6.283;ctx.beginPath();ctx.moveTo(0,0);ctx.lineTo(Math.cos(a)*r,Math.sin(a)*r);ctx.stroke()}ctx.restore()}

// 1 — River Dreadnought: armored hovercraft with four turrets and a reactor bridge
BOSSES.dread={hp:1,ty:150,hint:'DISABLE THE MAIN BATTERIES!',
  init(b,n){b.cy=0;b.cr=18;b.hw=32;b.hh=90;const hp=34+n*10;for(const[ox,oy]of[[-20,-46],[20,-46],[-20,6],[20,6],[-20,54],[20,54]])b.parts.push({ox,oy,r:11,hp})},
  move(b){b.x=W/2+34*Math.sin(b.t*.22);b.y=b.ty+7*Math.sin(b.t*.4)},
  attack(b){const s=bSpd(b);for(const p of b.parts){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'f',b.rage?1.35:2.0))bFan(p.wx+Math.cos(p.ang)*12,p.wy+Math.sin(p.ang)*12,p.ang,3,.1,s*.85)}
    if(cdx(b,'salvo',b.rage?2.4:3.6))bFan(b.x,b.y+80,bAim(b.x,b.y+80),7,.11,s*.72)},
  hull:(b,x,y)=>ellHit(b,x,y,32,90),
  draw(b){const S=SPR.bs;dShadow(S.dreadHull,b.x,b.y,0,1.1);dSpr(S.dreadHull,b.x,b.y,0,1,b.flash);
    for(const p of b.parts)partDraw(b,p,S.dTur,p.ang+Math.PI/2)}};

BOSSES.carrier={hp:1.08,ty:145,hint:'DISABLE THE FLIGHT DECK!',
  init(b,n){b.cy=0;b.cr=20;b.hw=28;b.hh=116;const hp=30+n*9;for(const[ox,oy]of[[-20,-70],[20,-70],[-20,12],[20,12],[-20,70],[20,70]])b.parts.push({ox,oy,r:9,hp})},
  move(b){b.x=W/2+24*Math.sin(b.t*.22);b.y=b.ty+8*Math.sin(b.t*.42)},
  attack(b){const s=bSpd(b);for(const p of b.parts){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'aa',b.rage?1.15:1.7))bFan(p.wx,p.wy,p.ang,3,.12,s*.8)}
    if(cdx(b,'launch',b.rage?4.8:6.5)&&G.air.filter(e=>e.carrier).length<4){b.carrierN=(b.carrierN||0)+1;const side=b.carrierN%2?-1:1;G.air.push({k:'jet',carrier:1,x:b.x+side*22,y:b.y-85,v0:72+b.n*3,amp:26,ph:b.carrierN*1.9,hp:2,r:12,pts:70})}},
  hull:(b,x,y)=>ellHit(b,x,y,28,116),
  draw(b){const S=SPR.bs;dShadow(S.carrierHull,b.x,b.y,0,1.25);dSpr(S.carrierHull,b.x,b.y,0,1,b.flash);
    for(const p of b.parts)partDraw(b,p,S.dTur,p.ang+Math.PI/2)}};

// 2 — Sand Scorpion: walking mech with two claws and a laser stinger
BOSSES.scorpion={hp:1,ty:150,hint:'BREAK THE CLAWS!',
  init(b,n){b.cy=-38;b.cr=20;b.hw=46;b.hh=62;b.parts.push({ox:-50,oy:-66,r:20,hp:45+n*10,k:'claw'},{ox:50,oy:-66,r:20,hp:45+n*10,k:'claw'},{ox:0,oy:0,r:15,hp:40+n*10,k:'sting',abs:1})},
  move(b){b.x=W/2+80*Math.sin(b.t*.35);b.y=b.ty+8*Math.sin(b.t*1.4);const st=b.parts[2];st.wx=b.x+18*Math.sin(b.t*1.2);st.wy=b.y-6+6*Math.sin(b.t*1.7)},
  attack(b){const s=bSpd(b),[cl,cr,st]=b.parts;
    for(const p of[cl,cr]){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'f',b.rage?1.4:2.1))bFan(p.wx,p.wy+14,p.ang,3,.16,s)}
    if(st.alive){st.ang=bAim(st.wx,st.wy);if(cdx(st,'beam',b.rage?3:4.6))bBeam(b,st.wx,st.wy,st.ang,.9,.6,11)}
    if(cdx(b,'spit',3.4))bFan(b.x,b.y+b.cy+10,bAim(b.x,b.y+b.cy),b.rage?7:5,.2,s*.85)},
  hull:(b,x,y)=>ellHit(b,x,y,34,60),
  draw(b){const S=SPR.bs,walk=b.t*5;
    for(let side=-1;side<=1;side+=2)for(let i=0;i<3;i++){const hx=b.x+side*24,hy=b.y-14+i*18,ph=walk+i*2.1+(side>0?Math.PI:0),
      kx=hx+side*28,ky=hy-6+Math.sin(ph)*6,fx=hx+side*46,fy=hy+10+Math.cos(ph)*7;
      dSpr(S.scLeg,(hx+kx)/2,(hy+ky)/2,Math.atan2(ky-hy,kx-hx)-Math.PI/2,1,b.flash,.8);dSpr(S.scLeg,(kx+fx)/2,(ky+fy)/2,Math.atan2(fy-ky,fx-kx)-Math.PI/2,1,b.flash,.8)}
    dShadow(S.scBody,b.x,b.y,0,1);dSpr(S.scBody,b.x,b.y,0,1,b.flash);
    const[cl,cr,st]=b.parts,pinch=Math.sin(b.t*3)*.12;
    partDraw(b,cl,S.scClaw,Math.PI-.3+pinch);partDraw(b,cr,S.scClaw,Math.PI+.3-pinch);
    for(let i=0;i<6;i++){const k=i/6,x=b.x+(st.wx-b.x)*k,y=(b.y+56)+(st.wy-(b.y+56))*k-Math.sin(k*Math.PI)*34;dSpr(S.scTail,x,y,0,1,b.flash,1-k*.35)}
    partDraw(b,st,S.scSting,(st.ang||Math.PI/2)+Math.PI/2)}};

// 3 — Thunderhawk: heavy twin-rotor gunship
BOSSES.thunder={hp:1,ty:160,hint:'TAKE OUT THE GUNSHIP!',
  init(b,n){b.cy=-62;b.cr=18;b.hw=34;b.hh=92;b.parts.push({ox:-30,oy:4,r:14,hp:36+n*9},{ox:30,oy:4,r:14,hp:36+n*9},{ox:0,oy:-84,r:12,hp:40+n*10,k:'gun'})},
  move(b){b.x=W/2+90*Math.sin(b.t*.5);b.y=b.ty+20*Math.sin(b.t*.33)},
  attack(b){const s=bSpd(b),[pl,pr,gun]=b.parts;
    if(gun.alive){const on=(b.t%3.6)<2;gun.ang=Math.PI/2+.6*Math.sin(b.t*2.4);if(on&&cdx(gun,'f',b.rage?.07:.1))bossBullet(gun.wx,gun.wy+10,gun.ang,s*1.1,4)}
    for(const p of[pl,pr]){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'r',b.rage?2.2:3.2))for(let i=0;i<4;i++)bossBullet(p.wx,p.wy+12,p.ang+(i-1.5)*.08,s*.75,6)}
    if(b.rage&&cdx(b,'ring',3))bRing(b.x,b.y,14,s*.7,b.t)},
  hull:(b,x,y)=>ellHit(b,x,y,30,92),
  draw(b){const S=SPR.bs,tb=rollOf(S.thBody,Math.cos(b.t*.5)*.8);dShadow(tb,b.x,b.y,0,1.6);dSpr(tb,b.x,b.y,0,1,b.flash);
    const[pl,pr,gun]=b.parts;partDraw(b,pl,S.thPod,(pl.ang||Math.PI/2)+Math.PI/2);partDraw(b,pr,S.thPod,(pr.ang||Math.PI/2)+Math.PI/2);partDraw(b,gun,S.thGun,(gun.ang||Math.PI/2)+Math.PI/2);
    spinBlades(b.x,b.y-64,62,b.t*14,3,'rgba(18,20,24,.85)',3.4);spinBlades(b.x,b.y+64,62,-b.t*14+.5,3,'rgba(18,20,24,.85)',3.4)}};

// 4 — Abyss Kraken: armored eye with tentacles and two gun pods
BOSSES.kraken={hp:1,ty:140,hint:'AIM FOR THE EYE!',
  init(b,n){b.cr=30;b.hw=46;b.hh=46;b.eye=.4;for(const ox of[-78,78])b.parts.push({ox,oy:10,r:23,hp:40+n*12,cd:{}});b.pat=0;b.patT=0;b.spin=0;b.emit=0},
  move(b,dt){const sp=b.rage?1.45:1;b.x=W/2+82*Math.sin(b.t*.45*sp);b.y=b.ty+14*Math.sin(b.t*.9);b.eye+=((b.hp<b.mhp*.6?1:.55)-b.eye)*Math.min(1,dt*3)},
  attack(b){const s=bSpd(b);for(const p of b.parts){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'f',Math.max(1.1,1.9-b.n*.08)))bFan(p.wx+Math.cos(p.ang)*26,p.wy+Math.sin(p.ang)*26,p.ang,3,.14,s)}
    if(b.hp>b.mhp*.6){if(cdx(b,'ring',3.6))bRing(b.x,b.y+20,10+b.n,80+b.n*6,b.t);return}
    b.patT+=G.dtB;if(b.patT>3.4){b.patT=0;b.pat=(b.pat+1)%3}b.emit-=G.dtB*(b.rage?1.45:1);
    if(b.pat===0&&b.emit<=0){b.emit=.11;b.spin+=.33;bossBullet(b.x,b.y,b.spin,s*.85);bossBullet(b.x,b.y,b.spin+Math.PI,s*.85)}
    else if(b.pat===1&&b.emit<=0){b.emit=.8;bFan(b.x,b.y+20,bAim(b.x,b.y),b.rage?9:7,.15,s*1.1)}
    else if(b.pat===2&&b.emit<=0){b.emit=b.rage?.12:.18;G.eb.push({x:b.x+(Math.random()-.5)*120,y:b.y+30,vx:(Math.random()-.5)*40,vy:s*.8,r:4,boss:1})}},
  hull:(b,x,y)=>ellHit(b,x,y,46,46),
  draw(b){const{x,y,t}=b,tc=STAGES[b.n-1].tent||'#ff2a6a';dShadow(SPR.core,x,y,0,1.3,1);
    for(let i=0;i<6;i++){const bx=x+(i-2.5)*15,by=y+30;for(let k=11;k>=0;k--){const px=bx+Math.sin(t*2.2+i*1.3+k*.45)*k*1.6+(i-2.5)*k*1.2,py=by+k*7.5,sc=(8.5-k*.5)/8;
      dSpr(SPR.tent,px,py,k*.4,1,b.flash,sc);if(k%3===1){ctx.save();ctx.globalCompositeOperation='lighter';ctx.globalAlpha=.55;ctx.fillStyle=tc;ctx.beginPath();ctx.arc(px,py,3.2*sc,0,7);ctx.fill();ctx.restore()}}}
    for(const p of b.parts){ctx.strokeStyle='#26303a';ctx.lineWidth=11;ctx.lineCap='round';ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(p.wx,p.wy);ctx.stroke()}
    for(const p of b.parts){if(p.alive){dSpr(SPR.podGun,p.wx,p.wy,p.ang+Math.PI/2,1,p.flash);dSpr(SPR.pod,p.wx,p.wy,t*.6,1,p.flash);hpBar(p.wx,p.wy-27,32,p.hp/p.mhp)}else wreck(SPR.pod,p.wx,p.wy,.4,t)}
    dSpr(SPR.core,x,y,Math.sin(t*.3)*.05,1,b.flash);drawEye(x,y,b.eye,b.rage)}};

// 5 — Nightwing: giant stealth bomber with four engines
BOSSES.nightwing={hp:1.05,ty:130,hint:'HIT THE ENGINES!',
  init(b,n){b.cy=-30;b.cr=18;b.hw=135;b.hh=40;const hp=30+n*9;for(const[ox,oy]of[[-52,8],[52,8],[-96,-2],[96,-2]])b.parts.push({ox,oy,r:13,hp})},
  move(b){b.x=W/2+40*Math.sin(b.t*.3);b.y=b.ty+12*Math.sin(b.t*.6)},
  attack(b){const s=bSpd(b);
    if(cdx(b,'carpet',b.rage?2.2:3.2))for(let i=0;i<9;i++){const k=(i-4)/4;G.eb.push({x:b.x+k*120,y:b.y+10+Math.abs(k)*12,vx:0,vy:s*.55,r:5,boss:1})}
    if(cdx(b,'fan',2.2))bFan(b.x,b.y-30,bAim(b.x,b.y-30),5,.14,s);
    for(const p of b.parts){if(!p.alive)continue;if(cdx(p,'f',2.6))bossBullet(p.wx,p.wy+14,bAim(p.wx,p.wy),s*.9)}},
  hull:(b,x,y)=>Math.abs(y-b.y-(Math.abs(x-b.x)*.36-20))<30&&Math.abs(x-b.x)<138,
  draw(b){const S=SPR.bs,nb=rollOf(S.nwBody,Math.cos(b.t*.3)*.9);dShadow(nb,b.x,b.y,0,1.8);dSpr(nb,b.x,b.y,0,1,b.flash);
    for(const p of b.parts){partDraw(b,p,S.nwEng,0);if(p.alive)spinBlades(p.wx,p.wy+14,7,b.t*17,2,'rgba(24,30,26,.8)',2)}}};

// 6 — Rust Serpent: segmented war-drone snake
BOSSES.serpent={hp:.95,ty:170,hint:'GO FOR THE HEAD!',
  init(b,n){b.cr=19;b.trail=[];b.segs=[];for(let i=0;i<12;i++)b.segs.push({x:W/2,y:-60,a:Math.PI/2});
    for(const i of[3,6,9])b.parts.push({seg:i,r:13,hp:30+n*9,abs:1});b.hx=W/2;b.hy=-60;b.ha=Math.PI/2},
  move(b,dt){const px=b.hx,py=b.hy;b.hx=W/2+125*Math.sin(b.t*.7);b.hy=b.ty+70*Math.sin(b.t*1.3)+(b.phase==='enter'?0:0);b.x=b.hx;b.y=b.hy;
    if(dt>0)b.ha=lerpAng(b.ha,Math.atan2(b.hy-py,b.hx-px),Math.min(1,dt*6));
    const tr=b.trail;tr.unshift([b.hx,b.hy]);if(tr.length>400)tr.pop();
    let si=0,acc=0;for(let i=1;i<tr.length&&si<b.segs.length;i++){acc+=Math.hypot(tr[i][0]-tr[i-1][0],tr[i][1]-tr[i-1][1]);if(acc>=(si+1)*19){const s=b.segs[si];s.x=tr[i][0];s.y=tr[i][1];s.a=Math.atan2(tr[i-1][1]-tr[i][1],tr[i-1][0]-tr[i][0]);si++}}
    for(const p of b.parts){const s=b.segs[p.seg];p.wx=s.x;p.wy=s.y}},
  attack(b){const s=bSpd(b);if(cdx(b,'head',b.rage?1.1:1.6))bFan(b.hx,b.hy,bAim(b.hx,b.hy),3,.18,s);
    for(const p of b.parts){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'f',2.4))bossBullet(p.wx,p.wy,p.ang,s*.9)}
    if(b.rage&&cdx(b,'ring',2.6))bRing(b.hx,b.hy,12,s*.7,b.t)},
  hull:(b,x,y)=>b.segs.some(s=>Math.hypot(x-s.x,y-s.y)<15),
  draw(b){const S=SPR.bs;for(let i=b.segs.length-1;i>=0;i--){const s=b.segs[i];dShadow(S.spSeg,s.x,s.y,s.a+Math.PI/2,.9,1-i*.025);dSpr(S.spSeg,s.x,s.y,s.a+Math.PI/2,1,b.flash,1-i*.025)}
    for(const p of b.parts)partDraw(b,p,SPR.bs.dTur,(p.ang||0)+Math.PI/2);
    dShadow(S.spHead,b.hx,b.hy,b.ha-Math.PI/2,1);dSpr(S.spHead,b.hx,b.hy,b.ha-Math.PI/2,1,b.flash)}};

// 7 — Scarlet Hive: rotating mothership that launches drones
BOSSES.hive={hp:1,ty:150,hint:'DESTROY THE BAYS!',
  init(b,n){b.cr=26;b.hw=92;b.hh=92;b.rot=0;for(let i=0;i<6;i++)b.parts.push({i,r:14,hp:28+n*8,abs:1});b.drones=0},
  move(b,dt){b.x=W/2+40*Math.sin(b.t*.4);b.y=b.ty+10*Math.sin(b.t*.8);b.rot+=dt*(b.rage?.6:.35);
    for(const p of b.parts){const a=b.rot+p.i/6*6.283;p.wx=b.x+Math.cos(a)*66;p.wy=b.y+Math.sin(a)*66;p.a=a}},
  attack(b){const s=bSpd(b);
    for(const p of b.parts){if(!p.alive)continue;if(cdx(p,'spawn',7)&&G.air.filter(e=>e.hive).length<6){const x0=p.wx;b.hn=(b.hn||0)+1;G.air.push({k:'jet',hive:1,x:x0,y:p.wy,v0:70+b.n*4,amp:30,ph:b.hn*1.7,hp:2,r:12,pts:60})}
      if(cdx(p,'f',2.8))bossBullet(p.wx,p.wy,bAim(p.wx,p.wy),s*.9)}
    const burst=(b.t%5)<1.8;if(burst&&cdx(b,'spiral',b.rage?.09:.13)){b.sa=(b.sa||0)+.37;for(let k=0;k<3;k++)bossBullet(b.x,b.y,b.sa+k*2.094,s*.75,4)}},
  hull:(b,x,y)=>Math.hypot(x-b.x,y-b.y)<88,
  draw(b){const S=SPR.bs;dShadow(S.hvDisc,b.x,b.y,b.rot,1.6);dSpr(S.hvDisc,b.x,b.y,b.rot,1,b.flash);for(const p of b.parts)partDraw(b,p,S.hvBay,p.a+Math.PI/2);drawEye(b.x,b.y,.6+.4*Math.sin(b.t*1.3)**2,b.rage,22)}};

// 8 — Glacier Heart: a living crystal with orbiting shards
BOSSES.glacier={hp:1,ty:160,hint:'SHATTER THE CORE!',
  init(b,n){b.cr=28;b.hw=34;b.hh=34;b.rot=0;for(let i=0;i<6;i++)b.parts.push({i,r:13,hp:26+n*7,abs:1})},
  move(b,dt){b.x=W/2+70*Math.sin(b.t*.45);b.y=b.ty+16*Math.sin(b.t*.9);b.rot+=dt*(b.rage?1.6:.9);
    for(const p of b.parts){const a=b.rot+p.i/6*6.283,r=62+8*Math.sin(b.t*2+p.i);p.wx=b.x+Math.cos(a)*r;p.wy=b.y+Math.sin(a)*r;p.a=a}},
  attack(b){const s=bSpd(b);for(const p of b.parts){if(!p.alive)continue;if(cdx(p,'f',2.2))bossBullet(p.wx,p.wy,bAim(p.wx,p.wy),s*1.25,3)}
    if(cdx(b,'ring',b.rage?2.2:3.4)){bRing(b.x,b.y,16+b.n,s*.65,b.t,5);if(b.rage)bRing(b.x,b.y,16,s*.5,b.t+.2,4)}},
  hull:(b,x,y)=>Math.hypot(x-b.x,y-b.y)<36,
  draw(b){const S=SPR.bs;ctx.save();ctx.globalCompositeOperation='lighter';const g=ctx.createRadialGradient(b.x,b.y,10,b.x,b.y,90);g.addColorStop(0,'rgba(140,220,255,.35)');g.addColorStop(1,'rgba(140,220,255,0)');ctx.fillStyle=g;ctx.beginPath();ctx.arc(b.x,b.y,90,0,7);ctx.fill();ctx.restore();
    dShadow(S.glCore,b.x,b.y,b.t*.3,1.4);dSpr(S.glCore,b.x,b.y,b.t*.3,1,b.flash,1+.04*Math.sin(b.t*3));for(const p of b.parts)partDraw(b,p,S.glShard,p.a+Math.PI/2)}};

// 9 — Storm Leviathan: armored sky-battleship
BOSSES.leviathan={hp:1.05,ty:175,hint:'SINK THE BATTLESHIP!',
  init(b,n){b.cy=10;b.cr=22;b.hw=44;b.hh=110;const hp=30+n*8;for(const[ox,oy]of[[-34,-64],[34,-64],[-42,-6],[42,-6],[-34,56],[34,56]])b.parts.push({ox,oy,r:13,hp})},
  move(b){b.x=W/2+60*Math.sin(b.t*.25);b.y=b.ty+12*Math.sin(b.t*.5)},
  attack(b){const s=bSpd(b);for(const p of b.parts){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'f',b.rage?1.6:2.3))bossBullet(p.wx+Math.cos(p.ang)*16,p.wy+Math.sin(p.ang)*16,p.ang,s)}
    if(cdx(b,'side',4)){const sd=Math.sin(b.t)>0?1:-1;for(const p of b.parts)if(p.alive&&Math.sign(p.ox)===sd)bFan(p.wx,p.wy,Math.PI/2-sd*.5,3,.18,s*.85)}
    if(cdx(b,'beam',b.rage?3.4:5))bBeam(b,b.x,b.y+b.cy+30,Math.PI/2,1,.8,16)},
  hull:(b,x,y)=>ellHit(b,x,y,44,110),
  draw(b){const S=SPR.bs;dShadow(S.lvHull,b.x,b.y,0,2);dSpr(S.lvHull,b.x,b.y,0,1,b.flash);for(const s of[-1,1])spinBlades(b.x+s*16,b.y+116,11,b.t*16*s,4,'rgba(30,30,34,.9)',2.2);
    for(const p of b.parts)partDraw(b,p,S.dTur,p.ang+Math.PI/2)}};

// 10 — Twin Reapers: two stealth fighters that hunt as a pair
BOSSES.reapers={hp:1,ty:150,sum:1,hint:'TWO TARGETS!',
  init(b,n){b.cr=0;b.hw=1;b.hh=1;for(const s of[-1,1])b.parts.push({s,r:30,hp:Math.round((100+n*24)*1.1),abs:1})},
  move(b,dt){const alone=b.parts.filter(p=>p.alive).length===1,sp=alone?1.5:1;
    for(const p of b.parts){const t=b.t*.6*sp;p.wx=W/2+p.s*100*Math.sin(t)+(alone?0:0);p.wy=b.ty+36*Math.sin(t*2+(p.s>0?Math.PI:0));const px=p.lx??p.wx;p.tilt=lerp(p.tilt||0,clamp((p.wx-px)/(dt||1)/220,-1,1)*.3,.1);p.lx=p.wx}
    b.x=W/2;b.y=b.ty},
  attack(b){const s=bSpd(b),alone=b.parts.filter(p=>p.alive).length===1;
    for(const p of b.parts){if(!p.alive)continue;if(cdx(p,'f',alone?1.5:2.4))bFan(p.wx,p.wy+20,bAim(p.wx,p.wy),5,.13,s);
      if(cdx(p,'burst',alone?1.7:2.7))bFan(p.wx,p.wy+18,bAim(p.wx,p.wy),7,.09,s*.9)}},
  hull:()=>false,
  draw(b){const S=SPR.bs;for(const p of b.parts){if(p.alive){const rb=rollOf(S.rpBody,clamp((p.tilt||0)/.22,-1,1));dShadow(rb,p.wx,p.wy,p.tilt,1.3);dSpr(rb,p.wx,p.wy,p.tilt,1,p.flash);spinBlades(p.wx,p.wy+23,8,b.t*18,2,'rgba(24,30,26,.85)',2.2);hpBar(p.wx,p.wy-52,60,p.hp/p.mhp)}else wreck(S.rpBody,p.wx,p.wy,0,b.t)}}};

// 11 — Baron Abyss: the citadel itself
BOSSES.citadel={hp:1.25,ty:150,hint:'END THIS!',
  init(b,n){b.cr=32;b.hw=60;b.hh=60;b.rot=0;b.eye=.5;for(const a of[.6,2.55,3.75,5.7])b.parts.push({a,r:20,hp:50+n*10,abs:1});b.pat=0;b.patT=0;b.spin=0;b.emit=0},
  move(b,dt){b.x=W/2+50*Math.sin(b.t*.35);b.y=b.ty+10*Math.sin(b.t*.7);b.rot+=dt*(b.rage?.5:.25);b.eye+=((b.rage?1:.75)-b.eye)*Math.min(1,dt*2);
    for(const p of b.parts){const a=p.a+b.rot;p.wx=b.x+Math.cos(a)*86;p.wy=b.y+Math.sin(a)*86}},
  attack(b){const s=bSpd(b);for(const p of b.parts){if(!p.alive)continue;p.ang=bAim(p.wx,p.wy);if(cdx(p,'f',1.8))bFan(p.wx,p.wy,p.ang,3,.14,s)}
    if(cdx(b,'darts',8)){for(let i=0;i<2;i++){b.dn=(b.dn||0)+1;const x=[70,W-70,130,W-130][b.dn%4];G.air.push({k:'dart',x,y:-30,side:x<W/2?1:-1,v0:160,t:0,hp:2,r:12,pts:120})}}
    b.patT+=G.dtB;if(b.patT>3){b.patT=0;b.pat=(b.pat+1)%4}b.emit-=G.dtB;
    if(b.pat===0&&b.emit<=0){b.emit=.1;b.spin+=.31;for(let k=0;k<(b.rage?4:3);k++)bossBullet(b.x,b.y,b.spin+k*6.283/(b.rage?4:3),s*.8)}
    else if(b.pat===1&&b.emit<=0){b.emit=.7;bFan(b.x,b.y+30,bAim(b.x,b.y),b.rage?11:8,.13,s*1.1)}
    else if(b.pat===2&&b.emit<=0){b.emit=.16;G.eb.push({x:b.x+(Math.random()-.5)*160,y:b.y+40,vx:(Math.random()-.5)*30,vy:s*.8,r:4,boss:1})}
    else if(b.pat===3&&b.emit<=0){b.emit=1.4;bBeam(b,b.x,b.y,bAim(b.x,b.y),.9,.7,14);if(b.rage){bBeam(b,b.x,b.y,bAim(b.x,b.y)+.5,.9,.7,12);bBeam(b,b.x,b.y,bAim(b.x,b.y)-.5,.9,.7,12)}}},
  hull:(b,x,y)=>Math.hypot(x-b.x,y-b.y)<60,
  draw(b){const S=SPR.bs;dShadow(S.ctRing,b.x,b.y,b.rot,1.5);dSpr(S.ctRing,b.x,b.y,b.rot,1,b.flash);dSpr(SPR.core,b.x,b.y,-b.rot*.5,1,b.flash,.85);
    for(const p of b.parts){if(p.alive){dSpr(SPR.podGun,p.wx,p.wy,p.ang+Math.PI/2,1,p.flash,.8);dSpr(SPR.pod,p.wx,p.wy,b.t*.6,1,p.flash,.85);hpBar(p.wx,p.wy-26,32,p.hp/p.mhp)}else wreck(SPR.pod,p.wx,p.wy,.4,b.t)}
    drawEye(b.x,b.y,b.eye,b.rage,22)}};

// ---- shared lifecycle ----
function makeBoss(){
  const n=G.level,type=STAGES[n-1].bossType,D=BOSSES[type];
  const b={type,n,x:W/2,y:-180,ty:D.ty||150,t:0,phase:'enter',flash:0,parts:[],beams:[],deathT:0,cd:{},name:STAGES[n-1].boss,cx:0,cy:0,cr:28,hw:50,hh:50,sum:!!D.sum,
    mhp:Math.round((D.hp||1)*(250+(n-1)*60))};
  b.hp=b.mhp;D.init(b,n);
  for(const p of b.parts){p.hp=Math.round(p.hp*1.4);p.mhp=p.hp;p.alive=true;p.flash=0;p.ang=Math.PI/2;p.wx=-999;p.wy=-999;p.cd=p.cd||{};p.ox=p.ox||0;p.oy=p.oy||0}
  if(b.sum){b.mhp=b.parts.reduce((s,p)=>s+p.hp,0);b.hp=b.mhp}
  G.boss=b;
}
function updateBoss(dt){
  const b=G.boss,D=BOSSES[b.type];G.dtB=dt*(b.phase==='fight'?(1.15+.025*b.n)*(b.rage?1.35:1):1);b.t+=dt;if(b.flash>0)b.flash-=dt;for(const p of b.parts)if(p.flash>0)p.flash-=dt;
  const place=()=>{for(const p of b.parts)if(!p.abs){p.wx=b.x+p.ox;p.wy=b.y+p.oy}};
  if(b.phase==='enter'){const real=b.ty,k=clamp(b.t/3),e=1-(1-k)**3;b.ty=-200+(real+200)*e;D.move(b,dt);b.ty=real;place();
    if(b.t>3){b.phase='fight';G.msg=D.hint||'TAKE IT DOWN!';G.msgT=2.2;bossSupply()}return}
  if(b.phase==='dying'){b.deathT+=dt;b.x+=(Math.random()-.5)*2;const R=Math.max(40,Math.min(110,b.hw));
    if(Math.random()<dt*16)boom(b.x+(Math.random()-.5)*R*2,b.y+(Math.random()-.5)*Math.min(R,b.hh)*2,.8+Math.random()*.7);
    if(b.deathT>2.8){boom(b.x,b.y,3.4);G.shake=.9;G.boss=null;bossDefeated()}return}
  const wasR=b.rage;b.rage=b.hp<b.mhp*.45;if(b.rage&&!wasR){G.msg='IT IS ENRAGED!';G.msgT=1.8;G.shake=.5;SFX.warn()}D.move(b,dt);place();D.attack(b,dt);
  for(const m of b.beams){m.t+=dt;if(m.t>m.warn&&m.t<m.warn+m.dur&&G.inv<=0&&state==='play'){const px=G.p.x-m.x,py=G.p.y-m.y,ca=Math.cos(m.a),sa=Math.sin(m.a),al=px*ca+py*sa,pe=Math.abs(-px*sa+py*ca);if(al>0&&pe<m.w/2+G.PL.hit-1)hurt()}}
  b.beams=b.beams.filter(m=>m.t<m.warn+m.dur);
  if(b.cr>0&&Math.hypot(G.p.x-b.x-b.cx,G.p.y-b.y-b.cy)<b.cr+10&&G.inv<=0)hurt();
  for(const p of b.parts)if(p.alive&&Math.hypot(G.p.x-p.wx,G.p.y-p.wy)<p.r+8&&G.inv<=0)hurt();
}
function killBoss(b){if(b.phase==='dying')return;b.phase='dying';b.deathT=0;G.eb=[];b.beams=[];const v=2000*G.level;G.kills+=v;pop(b.x,b.y,'+'+fmtInt(v),'#ffd36b',20,1.2)}
function damageBoss(b,x,y,a=1){if(b.phase!=='fight')return;b.hp-=a;b.flash=.05;if(Math.random()<.2)SFX.hit();if(b.hp<=0)killBoss(b)}
function hitBoss(x,y,dmg){
  const b=G.boss;if(!b||b.phase!=='fight')return false;dmg/=1+.12*(gunLevel()-1);
  for(const p of b.parts){if(!p.alive||Math.hypot(x-p.wx,y-p.wy)>=p.r)continue;
    p.hp-=dmg;p.flash=.05;if(b.sum){b.hp-=dmg;b.flash=.05}
    if(p.hp<=0){p.alive=false;boom(p.wx,p.wy,1.8);const v=600*G.level;G.kills+=v;pop(p.wx,p.wy,'+'+fmtInt(v),'#ffd36b',16,.9);G.shake=.45}
    if(b.sum&&b.hp<=0)killBoss(b);return true}
  if(b.sum)return false;
  if(b.cr>0&&Math.hypot(x-b.x-b.cx,y-b.y-b.cy)<b.cr){damageBoss(b,x,y,dmg);return true}
  if(BOSSES[b.type].hull(b,x,y)){damageBoss(b,x,y,dmg*.5);return true}
  return false;
}
function drawBoss(b){
  if(!SPR||!SPR.bs)return fallbackDraw(b);
  BOSSES[b.type].draw(b);
  for(const m of b.beams){const L=900,ex=m.x+Math.cos(m.a)*L,ey=m.y+Math.sin(m.a)*L;ctx.save();ctx.lineCap='round';
    if(m.t<m.warn){ctx.strokeStyle=`rgba(255,60,80,${.35+.35*Math.sin(m.t*30)})`;ctx.lineWidth=1.6;ctx.setLineDash([8,6]);ctx.beginPath();ctx.moveTo(m.x,m.y);ctx.lineTo(ex,ey);ctx.stroke();ctx.setLineDash([])}
    else{const k=1-(m.t-m.warn)/m.dur;ctx.globalCompositeOperation='lighter';ctx.strokeStyle=`rgba(255,40,90,${.5*k})`;ctx.lineWidth=m.w*1.8;ctx.beginPath();ctx.moveTo(m.x,m.y);ctx.lineTo(ex,ey);ctx.stroke();
      ctx.strokeStyle=`rgba(255,230,240,${.95*k})`;ctx.lineWidth=m.w*.55;ctx.stroke()}ctx.restore()}
}
function bossDefeated(){
  const bonus=5000*G.level;G.kills+=bonus;G.phase='clear';G.phaseT=0;
  G.banner=`STAGE ${G.level} CLEAR`;G.bannerSub=`+${fmtInt(bonus)} POINTS`;G.bannerT=4.2;G.eb=[];G.briefT=0;
  if(G.lives<G.maxLives)G.items.push({k:'med',x:W/2,y:-10,t:0});
  G.items.push({k:'bomb',x:W/2-40,y:-30,t:0});
}

export { BOSSES, bAim, bBeam, bFan, bRing, bSpd, bossBullet, bossDefeated, cdx, damageBoss, drawBoss, drawEye, ellHit, fallbackDraw, hitBoss, killBoss, makeBoss, partDraw, spinBlades, updateBoss, wreck };
