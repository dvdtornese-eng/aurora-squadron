// Aurora Squadron — Formazioni, elenco dei nemici, comparsa di aerei, mezzi a terra, treni, flotta e copione di ogni quadro.
import { CH, FPAL, H, W, clamp, lerp, lerpAng } from './core.js';
import { DIRT, SR, WORLD, canalX, chunks, decorEntry, h2, mulberry, newPJ, oB, oG, oR, pjob, railOn, railX, riverW, riverX, roadOn, roadX, sample, set_SR, set_pjob, stepPJ, typeAt } from './terrain.js';
import { STAGES } from './campaign.js';
import { ALTFAM, EFAM, SPR } from './models.js';
import { G } from './state.js';

const spl=z=>z>20?z:Math.log1p(Math.exp(z)),sgm=z=>1/(1+Math.exp(-z));
function flightPlan(e){const v=e.v0||100,ph=e.ph||0,F={x0:e.x,y0:e.y,vx:0,vy:v,A:0,w:1,ph,L:0,Ly:0,t0:0,tau:1};
  if(e.k==='jet'){F.A=e.hive?(e.amp||30):24;F.w=e.hive?1.2:.8}
  else if(e.k==='bomber'){F.A=14;F.w=.4}
  else if(e.k==='fighter'){F.A=16;F.w=.7;F.t0=Math.max(.8,(230-e.y)/v);F.tau=.8;F.Ly=110}
  else if(e.k==='dart'){F.t0=.6;F.tau=.5;F.Ly=200}
  return F}
function flyPlan(e,dt){const F=e.fp||(e.fp=flightPlan(e));e.t=(e.t||0)+dt;const t=e.t,z=(t-F.t0)/F.tau,s0=spl(-F.t0/F.tau),S=F.tau*(spl(z)-s0),g=sgm(z);
  e.x=F.x0+F.vx*t+F.A*(Math.sin(F.w*t+F.ph)-Math.sin(F.ph))+F.L*S;e.y=F.y0+F.vy*t+F.Ly*S;
  const vx=F.vx+F.A*F.w*Math.cos(F.w*t+F.ph)+F.L*g,vy=F.vy+F.Ly*g;e.h=Math.atan2(vy,vx);e.v=Math.hypot(vx,vy);if(e.hd==null)e.hd=e.h;
  if(F.L&&t>F.t0)e.st='break';
  if(e.y>-10&&e.x>-15&&e.x<W+15)e.seen=1;
  if(e.y>H+50||(t>8&&(e.x<-60||e.x>W+60)))e.gone=1}
function pathPos(e,t){
  const P=e.P,i=e.i,v=P.v;
  const y=-30+t*v,cx=clamp(P.cx,70,W-70),A=Math.min(P.A,cx-28,W-28-cx,60),ex=k=>1-Math.exp(-k);
  switch(e.path){
    case 'snake':return[cx+A*Math.sin(t*P.w*.55),y];
    case 'zig':return[cx+A*(.85*Math.sin(t*P.w*.5)+.15*Math.sin(t*P.w*1.5)),y];
    case 'split':{const u=Math.max(0,t-(P.ys+30)/v),d=i%2?1:-1;return[cx+d*Math.min(58,cx-24,W-24-cx)*ex(u*1.3),y]}
    case 'fan':{const u=Math.max(0,t-(P.ys+30)/v),o=(P.n>1?i/(P.n-1)-.5:0)*Math.min(170,2*Math.min(cx,W-cx)-50);return[cx+o*ex(u*1.1),y]}
    case 'swoop':{const sx=P.side<0?70:W-70;return[sx+(W/2-sx)*.75*ex(t*.55),y]}
    case 'loop':case 'dloop':{const s2=e.path==='dloop'?(i%2?1:-1):P.dir;return[cx+s2*36*Math.sin(t*.9),y]}
    case 'cross':return[P.x0<W/2?W*.3+40*Math.sin(t*.9):W*.7-40*Math.sin(t*.9),y];
    case 'spiral':return[cx+40*Math.sin(t*1+i*.5),y];
  }
  return[-999,-999];
}
function spawnFormation(path,nFix){
  const D=Math.min(1,G.D);
  let pool=['snake','zig'];if(D>.12)pool.push('split','swoop','split');if(D>.3)pool.push('loop','cross','fan','fan');if(D>.55)pool.push('spiral','dloop','twin','dloop');
  const kind=path||pool[Math.floor(SR()*pool.length)];
  const n=nFix||Math.min(12,5+Math.floor(D*6+SR()*2));
  const v=lerp(100,170,D);
  const avail=G.level>=8?4:G.level>=6?3:G.level>=3?2:1,pi=SR()<.45?avail-1:Math.floor(SR()*avail),pal=FPAL[pi];
  const hp=[1,2,2,3][pi];announce(['hornet','wasp','ghost','reaper'][pi]);
  if(kind==='cross'){makeForm('cross',n,{x0:0,dir:1,v,cx:W*.3,A:40},pal,hp);makeForm('cross',n,{x0:W,dir:-1,v,cx:W*.7,A:40},pal,hp);return}
  if(kind==='twin'){const y0=50+SR()*80;makeForm('swoop',n,{side:-1,y0,v},pal,hp);makeForm('swoop',n,{side:1,y0:y0+40,v},pal,hp);return}
  const R=48+SR()*24;
  const Pp={v,n,cx:70+SR()*(W-140),A:50+SR()*50,w:1.6+SR()*.8,ys:140+SR()*120,yl:130+SR()*100,R,
    dir:SR()<.5?-1:1,side:SR()<.5?-1:1,y0:50+SR()*100};
  if(kind==='loop')Pp.cx=Pp.dir>0?clamp(Pp.cx,40,W/2):clamp(Pp.cx,W/2,W-40);
  if(kind==='dloop'){Pp.cx=W/2;Pp.R=Math.min(R,70)}
  if(kind==='spiral')Pp.cx=W/2+(SR()-.5)*80;
  if(kind==='fan'||kind==='split')Pp.cx=W/2+(SR()-.5)*120;
  makeForm(kind,n,Pp,pal,hp);
}
// ================= enemy roster: fixed identities, a new threat every stage or two =================
const ROSTER=[
  {id:'hornet',name:'E7K ALF',kind:'Recon floatplane',st:1},{id:'raptor',name:'A6M2 ZERO',kind:'Carrier fighter',st:1},{id:'tank',name:'TYPE 95 HA-GO',kind:'Light tank',st:1},
  {id:'truck',name:'TYPE 94 TRUCK',kind:'Supply truck',st:1},{id:'gunboat',name:'IJN GUNBOAT',kind:'Patrol craft',st:5},{id:'fac',name:'TORPEDO BOAT',kind:'Fast attack craft',st:5},{id:'destroyer',name:'FUBUKI CLASS',kind:'Destroyer',st:5},{id:'sub',name:'I-CLASS SUBMARINE',kind:'Submarine',st:5},
  {id:'gunship',name:'F1M PETE',kind:'Recon floatplane',st:2},{id:'flak',name:'TYPE 96 AA',kind:'Anti-aircraft battery',st:2},{id:'train',name:'ARMOURED TRAIN',kind:'Rail convoy',st:2},
  {id:'wasp',name:'A6M3 ZERO',kind:'Carrier fighter',st:3},{id:'viper',name:'KI-43 HAYABUSA',kind:'Army fighter',st:3},
  {id:'lancer',name:'B5N KATE',kind:'Torpedo bomber',st:4},{id:'titan',name:'G4M BETTY',kind:'Medium bomber',st:5},
  {id:'ghost',name:'H6K MAVIS',kind:'Flying boat',st:6},{id:'hammer',name:'E13A JAKE',kind:'Recon floatplane',st:6},{id:'goliath',name:'TYPE 97 CHI-HA',kind:'Medium tank',st:6},
  {id:'reaper',name:'A6M5 ZERO',kind:'Late-war fighter',st:8}];
const RNAME={};for(const r of ROSTER)RNAME[r.id]=r;
function announce(id){G.seen=G.seen||{};if(G.seen[id])return;G.seen[id]=1;const r=RNAME[id];if(!r||(G.level===1&&r.st===1))return;
  G.newT=(G.newT||[]);G.newT.push(r)}
const RCOMP={};
function composite(a,b,oy=0){const k=a.w>b.w?a:b,c=document.createElement('canvas');c.width=k.c.width;c.height=k.c.height;const g=c.getContext('2d'),f=c.width/k.w;
  for(const s of[a,b]){const w=s.w*f;g.drawImage(s.c,(c.width-w)/2,(c.height-w)/2-(s===b?oy*f:0),w,w)}return{c,w:k.w}}
function rosterSprite(id){if(!SPR)return null;if(id==='tank'||id==='goliath'){const k=id+(SPR.fam||'');return RCOMP[k]||(RCOMP[k]=composite(id==='tank'?SPR.tank:SPR.tankH,id==='tank'?SPR.tankTur:SPR.tankTurH))}
  if(id==='gunboat')return RCOMP.boat||(RCOMP.boat=composite(SPR.boat,SPR.bTur,9));if(id==='flak')return RCOMP.flak||(RCOMP.flak=composite(SPR.aaBase,SPR.aaTop));if(id==='fac')return SPR.fac;if(id==='sub')return SPR.sub;if(id==='destroyer')return SPR.dd;return{hornet:SPR.drone[0],wasp:SPR.drone[1],ghost:SPR.drone[2],reaper:SPR.drone[3],raptor:SPR.jet,gunship:SPR.heli,hammer:SPR.heliH,viper:SPR.fighter,lancer:SPR.dart,titan:SPR.bomber,
  tank:SPR.tank,goliath:SPR.tankH,truck:SPR.truck,gunboat:SPR.boat,flak:SPR.aaBase,train:SPR.loco}[id]}
function makeForm(kind,n,P,pal,hp){
  const id=++G.formId;G.forms[id]={n,killed:0};
  const gap=kind==='spiral'?.32:.27;
  for(let i=0;i<n;i++)G.air.push({k:'prop',path:kind,P,i,pt:-i*gap,x:-999,y:-999,ang:Math.PI/2,hp,mhp:hp,r:11,pts:40,form:id,pal,cd:2+SR()*4});
}

// ================= spawning =================
function spawnJet(){const x0=60+SR()*(W-120),v0=105+55*Math.min(1,G.D)+SR()*30;announce('raptor');G.air.push({k:'jet',x:x0,y:-24,v0,ph:SR()*6,t:0,hp:2,r:12,pts:60,cd:.9+SR()*.6})}
function spawnDart(){const left=SR()<.5,x=left?50+SR()*70:W-50-SR()*70;announce('lancer');G.air.push({k:'dart',x,y:-30,side:left?1:-1,v0:160,t:0,hp:2,r:12,pts:120})}
function spawnHeli(){const heavy=G.level>=6&&SR()<.4,x=50+SR()*(W-100),hp=heavy?16:7;
  announce(heavy?'hammer':'gunship');G.air.push({k:'heli',heavy,x,y:-40,ty:110+SR()*140,vx:0,vy2:70,ph:SR()*6,t:0,stay:7+SR()*3,hp,mhp:hp,r:16,pts:heavy?400:200,cd:1.4,burst:0,bt:0,rot:0})}
function spawnFighter(){const x=50+SR()*(W-100),v0=115+30*Math.min(1,G.D);announce('viper');G.air.push({k:'fighter',x,y:-30,v0,side:x<W/2?1:-1,t:0,hp:4+G.level,r:17,pts:150,cd:1.6})}
function spawnBomber(){const x=80+SR()*(W-160),hp=20+G.level*6;announce('titan');G.air.push({k:'bomber',x,y:-50,v0:46,ph:SR()*6,t:0,hp,mhp:hp,r:30,pts:500,cd:2})}
const isLand=t=>t>=3&&t!==6&&t!==7&&t!==255;
// ---- where ground hardware may go ----
const onRoad=(x,wy)=>roadOn(wy)&&Math.abs(x-roadX(wy))<8;
function occAt(x,wy){const k=Math.floor(wy/CH),ch=chunks.get(k);if(!ch||!ch.occ)return 0;const sy=(k+1)*CH-wy,cx=Math.floor(x/4),cy=Math.floor(sy/4);if(cx<0||cx>=90||cy<0||cy>=60)return 0;return ch.occ[cy*90+cx]}
function groundOK(x,wy){if(onRoad(x,wy)){const t=typeAt(x,wy);return t>1&&t!==255}const t=typeAt(x,wy);return(t===3||t===2)&&!occAt(x,wy)}
function tankOK(x,wy){for(const[a,b]of[[0,0],[-12,0],[12,0],[0,-12],[0,12],[-9,-9],[9,9],[-9,9],[9,-9]])if(!groundOK(x+a,wy+b))return false;return true}
function roofAt(x,wy){ // centre of a city rooftop near (x,wy), or null
  const BS=46,gx=Math.floor(x/BS),gy=Math.floor(wy/BS),cx=gx*BS+BS/2,cy=gy*BS+BS/2;if(typeAt(cx,cy)!==8)return null;
  if(Math.abs(cx-roadX(cy))<34||Math.abs(cx-railX(cy))<33||Math.abs(cx-canalX(cy))<40)return null;
  if(h2(gx+9,gy*3+4)<.24)return null;return[cx,cy]}
function roadDry(wy,len,maxRun){if(!roadOn(wy))return false;let run=0;for(let d=0;d<=len;d+=8){if(typeAt(roadX(wy-d),wy-d)<=1){run+=8;if(run>maxRun)return false}else run=0}return true}
function mainCol(E,e){return e.k==='tank'?E.tank[e.heavy?1:0]:e.k==='truck'?E.truck[0]:e.k==='boat'?E.boat:e.k==='turret'?E.aaTop:e.k==='rail'?E.train[e.car==='loco'?0:1]:E.drone[0]}
function pickLook(e){ // body color family and halo that stand out from the ground under the unit
  let g;if(e.k==='truck'){const th=decorEntry(e.wy).th;g=th==='city'?[78,76,80]:(DIRT[th]||DIRT.river)}else if(e.k==='rail')g=[138,132,120];else{sample(e.x,e.wy);g=[oR,oG,oB]}
  const dist=c=>Math.hypot(g[0]-((c>>16)&255),g[1]-((c>>8)&255),g[2]-(c&255));
  const fam=SPR?SPR.fam:'red',A=EFAM[fam]||EFAM.red,B=EFAM[ALTFAM[fam]];
  e.alt=dist(mainCol(B,e))>dist(mainCol(A,e))+25&&dist(mainCol(A,e))<130;
  e.light=(.3*g[0]+.59*g[1]+.11*g[2])<118;
}
function spawnTrain(wy){announce('train');
  const n=4+Math.min(3,Math.floor(G.level/3)),id=(G.trainId=(G.trainId||0)+1),toward=SR()<.55,v=toward?-(26+SR()*12):34+SR()*10;
  const T={id,v,wy:toward?wy:wy+(n-1)*25,left:n,loco:true};G.trains=G.trains||{};G.trains[id]=T;
  for(let i=0;i<n;i++){const car=i===0?'loco':(i%2?'flak':'wagon'),hp=car==='loco'?14+G.level:car==='flak'?6+G.level:5;
    const e={k:'rail',car,tid:id,i,wy:T.wy+(toward?i*25:-i*25),x:0,dir:Math.PI/2,hp,mhp:hp,r:11,pts:car==='loco'?300:car==='flak'?180:120,cd:1.5+SR(),burst:0,bt:0,ang:Math.PI/2};
    e.x=railX(e.wy);pickLook(e);G.gr.push(e)}
  G.trainCd=16;
}
function ensureChunk(wy){const k=Math.floor(wy/CH);if(chunks.has(k))return;const jb=(pjob&&pjob.k===k)?pjob:newPJ(k);while(!stepPJ(jb,Infinity));if(pjob===jb)set_pjob(null)}
function spawnGround(force){
  if(isSea(decorEntry(G.scroll+H+40).th)){spawnShip({tank:'fac',turret:'dd',truck:'gun',boat:'gun'}[force]||'gun');return}
  if(force==='boat')force='tank';
  const wy=G.scroll+H+40,th0=decorEntry(wy).th,th=th0==='jungle'?'river':th0,R=SR;ensureChunk(wy);ensureChunk(wy+60);
  const tank=(x,w2)=>{const heavy=G.level>=6&&R()<.3;announce(heavy?'goliath':'tank');const hp=heavy?12:5,e={k:'tank',heavy,x,wy:w2,dir:R()*6.28,hp,mhp:hp,r:heavy?16:13,pts:heavy?260:120,cd:1.5+R()*1.5,ang:Math.PI/2};pickLook(e);G.gr.push(e)};
  if(force==='truck'){const x=roadX(wy),t=typeAt(x,wy);if(t>=2&&t!==255&&roadDry(wy,260,th==='islands'?40:180)){announce('truck');const n=R()<.5?3:2;for(let i=0;i<n;i++){const e={k:'truck',x,wy:wy+i*24,dir:Math.PI/2,hp:2,r:10,pts:70};pickLook(e);G.gr.push(e)}return}force='tank'}
  if(force==='turret'&&th==='city'){for(let i=0;i<10;i++){const q=roofAt(24+R()*(W-48),wy+R()*40);if(q){announce('flak');const e={k:'turret',roof:1,x:q[0],wy:q[1],hp:6+G.level,mhp:6+G.level,r:13,pts:200,cd:1.5+R(),burst:0,bt:0,ang:Math.PI/2};pickLook(e);G.gr.push(e);return}}}
  if(force==='boat'){for(let i=0;i<24;i++){const x=24+R()*(W-48),t=typeAt(x,wy);if(t>1)continue;
      if(th==='islands'){if(typeAt(x-30,wy)<=1&&typeAt(x+30,wy)<=1&&typeAt(x,wy-24)<=1&&typeAt(x,wy+24)<=1){announce('gunboat');const e={k:'boat',x,wy,vx:(R()<.5?-1:1)*(16+R()*18),hp:4,r:14,pts:130,cd:2.5,ang:Math.PI/2};pickLook(e);G.gr.push(e);return}}
      else if(th==='river'&&Math.abs(x-riverX(wy))<riverW(wy)/2-8){announce('gunboat');const e={k:'boat',river:1,off:(R()-.5)*Math.max(0,riverW(wy)-26),x,wy,vy:(R()<.5?-1:1)*(14+R()*12),hp:4,r:14,pts:130,cd:2.5,ang:Math.PI/2};e.x=riverX(wy)+e.off;pickLook(e);G.gr.push(e);return}}
    return}
  for(let i=0;i<20;i++){const x=24+R()*(W-48);
    if(force==='turret'){if(tankOK(x,wy)&&!onRoad(x,wy)){announce('flak');const e={k:'turret',x,wy,hp:6+G.level,mhp:6+G.level,r:13,pts:180,cd:1.5+R(),burst:0,bt:0,ang:Math.PI/2};pickLook(e);G.gr.push(e);return}}
    else if(tankOK(x,wy)){tank(x,wy);return}}
  if(roadOn(wy)&&(th==='city'||force==='tank')){const x=roadX(wy);if(typeAt(x,wy)>1){const e={k:'tank',road:1,heavy:G.level>=6,x,wy,dir:-Math.PI/2,hp:G.level>=6?12:5,mhp:G.level>=6?12:5,r:13,pts:150,cd:1.5,ang:Math.PI/2};announce('tank');pickLook(e);G.gr.push(e)}}
}

// ================= the fleet: only on sea stages =================
// Four ship classes, each with its own sailing pattern; same place, same time, every run.
const isSea=th=>th==='ocean';
function seaFree(x,wy,r){for(const[a,b]of[[0,0],[-r,0],[r,0],[0,-r],[0,r]])if(typeAt(clamp(x+a,0,W-1),wy+b)>1)return false;return true}
function spawnShip(cls){
  const wy0=G.scroll+H+40,R=SR;ensureChunk(wy0);ensureChunk(wy0+80);
  for(let i=0;i<16;i++){let e=null;
    if(cls==='gun'){const A=14+R()*16,x=2*A+30+R()*(W-60-4*A);if(!seaFree(x,wy0,22))continue;announce('gunboat');e={k:'boat',cls,x,x0:x,wy:wy0,vwy:-(14+R()*10),A,ph:R()*6,hp:5,r:14,pts:130,cd:1.6}}
    else if(cls==='fac'){const A=18+R()*22,x=2*A+24+R()*(W-48-4*A);if(!seaFree(x,wy0,16))continue;announce('fac');e={k:'boat',cls,x,x0:x,wy:wy0,vwy:-(34+R()*14),A,ph:R()*6,hp:3,r:11,pts:110,cd:1.2}}
    else if(cls==='dd'){const x=80+R()*(W-160),wy=wy0+40;ensureChunk(wy+60);if(!seaFree(x,wy,40))continue;announce('destroyer');const hp=24+G.level*3;e={k:'boat',cls,x,x0:x,wy,vwy:14,ph:R()*6,hp,mhp:hp,r:24,pts:700,cd:2}}
    else{const x=60+R()*(W-120);if(!seaFree(x,wy0,26))continue;announce('sub');const hp=10+G.level;e={k:'boat',cls:'sub',x,x0:x,wy:wy0,vwy:-8,ph:R()*7,hp,mhp:hp,r:16,pts:400,cd:1}}
    e.t=0;e.ang=Math.PI/2;e.dir=-Math.PI/2;pickLook(e);G.gr.push(e);return true}
  return false}
function sailShip(e,dt){e.t+=dt;const t=e.t;let nx=e.x,nw=e.wy,vx=0,vy=0;
  if(e.cls==='gun'){nw=e.wy+e.vwy*dt;nx=e.x0+e.A*(Math.sin(t*.7+e.ph)-Math.sin(e.ph));vx=e.A*.7*Math.cos(t*.7+e.ph);vy=-e.vwy}
  else if(e.cls==='fac'){nw=e.wy+e.vwy*dt;nx=e.x0+e.A*(Math.sin(t*1.2+e.ph)-Math.sin(e.ph));vx=e.A*1.2*Math.cos(t*1.2+e.ph);vy=-e.vwy}
  else if(e.cls==='dd'){nw=e.wy+e.vwy*dt;nx=e.x0+16*(Math.sin(t*.3+e.ph)-Math.sin(e.ph));vx=4.8*Math.cos(t*.3+e.ph);vy=-e.vwy}
  else{nw=e.wy+e.vwy*dt;nx=e.x0+24*(Math.sin(t*.35+e.ph)-Math.sin(e.ph));vx=8.4*Math.cos(t*.35+e.ph);vy=-e.vwy;const u=(t+e.ph)%7;e.under=u<3;e.rise=u>=3&&u<3.6?(u-3)/.6:u<3?0:1}
  const hd=Math.atan2(vy,vx),ax=nx+Math.cos(hd)*(e.cls==='dd'?40:16),aw=nw-Math.sin(hd)*(e.cls==='dd'?40:16);
  if(typeAt(clamp(ax,0,W-1),aw)<=1||ax<0||ax>=W){e.x=nx;e.wy=nw}
  e.dir=lerpAng(e.dir??hd,hd,1-Math.exp(-dt*3))}
function shipFire(e,dt,inRange,fireMul,es,aim){e.cd-=dt;if(e.cd>0||!inRange)return;e.vol=(e.vol||0)+1;
  if(e.cls==='gun'){e.cd=2.2*fireMul;for(const s of[-.08,.08])aim(e.x+Math.cos(e.ang)*14,e.y+Math.sin(e.ang)*14,es,4,s)}
  else if(e.cls==='fac'){e.cd=(e.vol%3?.18:1.6)*fireMul;aim(e.x,e.y,es*1.1,3)}
  else if(e.cls==='dd'){e.cd=1.9*fireMul;const cx=Math.cos(e.dir),cy=Math.sin(e.dir);for(const o of[24,-24]){const gx=e.x+cx*o,gy=e.y+cy*o;aim(gx,gy,es,4,-.07);aim(gx,gy,es,4,.07)}
    if(e.vol%3===0)for(let i=-2;i<=2;i++)G.eb.push({x:e.x,y:e.y,vx:Math.sin(i*.28)*es*.8,vy:Math.cos(i*.28)*es*.8,r:5})}
  else{if(e.under||e.rise<1){e.cd=.2;return}e.cd=(e.vol%4===1?1.2:.8)*fireMul;if(e.vol%4===1){for(let i=0;i<10;i++){const a=i/10*6.283+e.ph;G.eb.push({x:e.x,y:e.y,vx:Math.cos(a)*80,vy:Math.sin(a)*80,r:4})}}else aim(e.x,e.y,es,4)}}
// ================= stage screenplays: every stage plays out the same way, every time =================
// Each stage has its own hand-written sequence of beats. A beat is one kind of action (a drone squadron
// on a named flight path, a jet run, an armored column on the road, a river patrol, an armored train,
// gunships, a flak nest, a bomber with escort, a quiet lull...). Beats share the stage length evenly, and
// every spawn inside a beat uses its own fixed seed, so the same enemies appear in the same place at the
// same moment on every run: a player who restarts can learn the stage. Air, ground, water and quiet
// moments take turns, so the screen is never full of everything at once.
const SCREENPLAY=[
  'air:snake lull ground air:zig naval jets lull convoy air:split mix naval air:swoop lull jets ground air:fan finale',
  'column air:zig lull train jets flak air:swoop lull heli convoy air:split train lull jets column air:loop mix finale',
  'air:snake jets lull fighters ground air:loop train lull heli air:cross flak fighters lull convoy air:fan jets mix finale',
  'column air:split lull darts flak air:loop heli lull column fighters air:cross darts lull convoy air:spiral mix ground finale',
  'naval air:swoop fleet jets subs bomber air:fan flotilla heli naval darts air:twin fleet subs fighters bomber mix finale',
  'air:spiral ground lull heli fighters air:dloop flak lull column darts bomber air:twin lull heli ground air:cross mix finale',
  'air:loop flak lull train fighters air:spiral darts lull column bomber air:twin lull train fighters flak air:dloop mix finale',
  'column air:dloop lull train heli flak air:spiral lull bomber darts column air:twin lull train fighters air:fan mix finale',
  'fleet heli air:snake subs flotilla darts naval air:dloop fleet heli bomber subs air:spiral flotilla fighters fleet air:twin mix finale',
  'convoy air:cross lull flak fighters train air:dloop lull column heli darts air:twin lull bomber flak train air:spiral mix finale',
  'flak air:spiral lull train fighters column air:dloop lull bomber heli darts air:twin lull flak train fighters air:cross mix finale'];
function stageWater(th){return isSea(th)}
function stageRail(th){return !!(WORLD[th]||{}).rail}
function buildScript(n){
  const R=mulberry(n*7919+17),st=STAGES[n-1],th=st.th,ev=[],has=id=>RNAME[id]&&RNAME[id].st<=n;
  const water=stageWater(th),rail=stageRail(th)&&n>=2,extra=Math.floor(n/4);
  const L=SCREENPLAY[(n-1)%SCREENPLAY.length].split(' ');
  const p0=.006,p1=.965,len=(p1-p0)/L.length;
  let beatNow='';const at=(p,f)=>ev.push({p,seed:Math.floor(R()*4294967295),f,beat:beatNow});
  L.forEach((beat,bi)=>{const a=p0+bi*len,q=k=>a+len*k,[b,arg]=beat.split(':');beatNow=b;
    switch(b){
      case 'air':for(let i=0;i<3+(n>=6?1:0);i++)at(q(.06+i*.24),()=>spawnFormation(arg));break;
      case 'jets':for(let i=0;i<3+extra;i++)at(q(.08+i*.2),()=>spawnJet());break;
      case 'ground':for(let i=0;i<3+extra;i++){const k=['tank',n>=2?'turret':'tank','tank','truck'][i%4];at(q(.06+i*.22),()=>spawnGround(k))}break;
      case 'column':at(q(.05),()=>spawnColumn(2+extra,2));at(q(.55),()=>spawnFormation('snake'));break;
      case 'convoy':at(q(.05),()=>spawnGround('truck'));at(q(.25),()=>spawnJet());at(q(.4),()=>spawnGround('truck'));at(q(.6),()=>spawnJet());break;
      case 'flak':if(has('flak'))for(let i=0;i<3;i++)at(q(.06+i*.25),()=>spawnGround('turret'));else for(let i=0;i<3;i++)at(q(.06+i*.25),()=>spawnGround('tank'));break;
      case 'naval':if(water){for(let i=0;i<3+extra;i++)at(q(.08+i*.24),()=>spawnShip(i%2?'fac':'gun'));at(q(.5),()=>spawnJet())}else{at(q(.08),()=>spawnGround('tank'));at(q(.3),()=>spawnJet());at(q(.55),()=>spawnGround('tank'));at(q(.75),()=>spawnJet())}break;
      case 'fleet':at(q(.05),()=>spawnShip('dd'));at(q(.25),()=>spawnShip('fac'));at(q(.4),()=>spawnShip('fac'));at(q(.6),()=>spawnFormation('snake'));at(q(.8),()=>spawnShip('gun'));break;
      case 'subs':at(q(.05),()=>spawnShip('sub'));at(q(.3),()=>spawnJet());at(q(.45),()=>spawnShip('sub'));at(q(.7),()=>spawnFormation('zig'));break;
      case 'flotilla':for(let i=0;i<4+extra;i++)at(q(.06+i*.16),()=>spawnShip('fac'));at(q(.5),()=>spawnJet());break;
      case 'train':if(rail)at(q(.05),()=>{const wy=G.scroll+H+40;ensureChunk(wy);if(railOn(wy)&&typeAt(railX(wy),wy)>1)spawnTrain(wy);else spawnColumn(2,1)});else at(q(.05),()=>spawnColumn(2,1));at(q(.6),()=>spawnFormation('zig'));break;
      case 'heli':if(has('gunship')){at(q(.05),()=>spawnHeli());at(q(.4),()=>spawnHeli())}else{at(q(.05),()=>spawnJet());at(q(.4),()=>spawnJet())}at(q(.7),()=>spawnGround('tank'));break;
      case 'fighters':if(has('viper')){at(q(.05),()=>spawnFighter());at(q(.35),()=>spawnFighter())}else{at(q(.05),()=>spawnJet());at(q(.35),()=>spawnJet())}at(q(.65),()=>spawnFormation('swoop'));break;
      case 'darts':for(let i=0;i<3+extra;i++)at(q(.06+i*.22),()=>has('lancer')?spawnDart():spawnJet());break;
      case 'bomber':at(q(.05),()=>has('titan')?spawnBomber():spawnHeli());at(q(.15),()=>spawnJet());at(q(.25),()=>spawnJet());break;
      case 'mix':at(q(.05),()=>spawnFormation('cross'));at(q(.3),()=>spawnGround(n>=2?'turret':'tank'));at(q(.5),()=>spawnJet());at(q(.7),()=>spawnGround('truck'));break;
      case 'lull':at(q(.1),()=>spawnFormation('snake',4));at(q(.45),()=>spawnGround('truck'));at(q(.7),()=>spawnJet());break;
      case 'finale':at(q(0),()=>spawnFormation('fan'));at(q(.15),()=>spawnColumn(2,1));at(q(.3),()=>has('viper')?spawnFighter():spawnJet());at(q(.45),()=>spawnFormation('split'));
        at(q(.6),()=>spawnGround(n>=2?'turret':'tank'));at(q(.75),()=>has('gunship')?spawnHeli():spawnJet());break;
    }
    beatNow='patrol';
    // patrol layer: between the beat's own events there is always something light on screen (same every run)
    const pk=['mini','jet','pair','gnd','mini','jet','gnd2','pair'];for(let i=0;i<4;i++){const kind=pk[(bi*4+i)%pk.length],pp=q(.14+i*.23);
      if(kind==='mini')at(pp,()=>spawnFormation(['snake','zig','split','swoop'][(bi+i)%4],4));
      else if(kind==='jet')at(pp,()=>spawnJet());
      else if(kind==='pair')at(pp,()=>{spawnJet();spawnJet()});
      else at(pp,()=>spawnGround(water?(kind==='gnd'?'tank':'truck'):kind==='gnd'?'tank':(n>=2&&has('flak')&&bi%2?'turret':'tank')))}});
  ev.sort((a,b)=>a.p-b.p);return ev;
}
// an armored column rolling down the main road: trucks in front, tanks behind
function spawnColumn(nt,nk){
  if(isSea(decorEntry(G.scroll+H+40).th)){spawnShip('fac');spawnShip('fac');spawnShip('fac');return}
  const wy=G.scroll+H+40;ensureChunk(wy);ensureChunk(wy+120);const x=roadX(wy),t=typeAt(x,wy);
  if(!(t>=2&&t!==255)||!roadDry(wy,200,120)){for(let i=0;i<nk+1;i++)spawnGround('tank');return}
  announce('truck');let off=0;
  for(let i=0;i<nt;i++){const e={k:'truck',x,wy:wy+off,dir:Math.PI/2,hp:2,r:10,pts:70};pickLook(e);G.gr.push(e);off+=24}
  for(let i=0;i<nk;i++){const heavy=G.level>=6&&i===nk-1,e={k:'tank',road:1,heavy,x,wy:wy+off+6,dir:-Math.PI/2,hp:heavy?12:5,mhp:heavy?12:5,r:13,pts:150,cd:1.5+i*.4,ang:Math.PI/2};announce(heavy?'goliath':'tank');pickLook(e);G.gr.push(e);off+=30}
}
function runScript(){if(G.phase!=='run'||!G.script)return;const pr=(G.scroll-G.lvlStart)/G.lvlLen;
  while(G.si<G.script.length&&G.script[G.si].p<=pr){const e=G.script[G.si++];set_SR(mulberry(e.seed));const na=G.air.length,ng=G.gr.length;try{e.f()}catch(err){}
    for(let i=na;i<G.air.length;i++)if(G.air[i].ls==null)G.air[i].ls=SR();for(let i=ng;i<G.gr.length;i++)if(G.gr[i].ls==null)G.gr[i].ls=SR();set_SR(Math.random)}}

export { RCOMP, RNAME, ROSTER, SCREENPLAY, announce, buildScript, composite, ensureChunk, flightPlan, flyPlan, groundOK, isLand, isSea, mainCol, makeForm, occAt, onRoad, pathPos, pickLook, roadDry, roofAt, rosterSprite, runScript, sailShip, seaFree, sgm, shipFire, spawnBomber, spawnColumn, spawnDart, spawnFighter, spawnFormation, spawnGround, spawnHeli, spawnJet, spawnShip, spawnTrain, spl, stageRail, stageWater, tankOK };
