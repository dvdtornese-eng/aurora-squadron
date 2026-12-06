// Aurora Squadron — Disegno della scena e dell'interfaccia di gioco (HUD).
import { CH, H, PATTERNS, W, clamp, ctx, ctx0, cv, fmtInt, fmtKm, set_ctx } from './core.js';
import { attivo3D, avvia3D, contestoTerreno, disegna3D } from './render3d.js';
import { AU } from './audio.js';
import { chunks, cvs, h2 } from './terrain.js';
import { CLOUDS, JET, pathFrom, rr } from './sprites2d.js';
import { CHOICE, NSTAGES, PILOTS } from './campaign.js';
import { SPR } from './models.js';
import { drawFlyby, drawHaze, drawHero, drawWeather } from './actors2d.js';
import { G, gunLevel, state } from './state.js';
import { BTN, lastInput } from './flow.js';
import { rosterSprite } from './spawn.js';
import { drawBoss } from './bosses.js';
import { COMBO_TIME, drawCoins } from './combat.js';
import { boltSprites, drawBomber, drawDart, drawFighter, drawGround, drawHeli, drawJet, drawProp, ebSprites, glowSpr, hpBar } from './renderers.js';

const ITEM={pow:['P','#ffb53d'],shield:['S','#5ac8ff'],med:['+','#ff5a6a'],bomb:['B','#ff6b5a'],msl:['M','#6aa8ff']};
function drawItem(it){
  if(it.sup){ctx.save();ctx.translate(it.x,it.y);const sw=Math.sin(it.t*2)*.12;ctx.rotate(sw);ctx.strokeStyle='rgba(230,230,230,.7)';ctx.lineWidth=.8;ctx.beginPath();ctx.moveTo(-8,-6);ctx.lineTo(-15,-24);ctx.moveTo(8,-6);ctx.lineTo(15,-24);ctx.moveTo(0,-8);ctx.lineTo(0,-28);ctx.stroke();
    const g=ctx.createLinearGradient(-18,-36,18,-22);g.addColorStop(0,'#f2f2ee');g.addColorStop(1,'#c8ccd0');ctx.fillStyle=g;ctx.beginPath();ctx.moveTo(-18,-23);ctx.quadraticCurveTo(0,-44,18,-23);ctx.quadraticCurveTo(9,-27,0,-23);ctx.quadraticCurveTo(-9,-27,-18,-23);ctx.fill();ctx.strokeStyle='#05070b';ctx.lineWidth=1;ctx.stroke();ctx.fillStyle='#ff6b3a';ctx.fillRect(-3,-36,6,11);ctx.restore()}
  if(it.t>11&&Math.floor(it.t*8)%2)return;
  const[lab,col]=ITEM[it.k]||ITEM.pow,s=1+Math.sin(it.t*7)*.07;ctx.save();ctx.translate(it.x,it.y+Math.sin(it.t*3+(it.ph||0))*3);ctx.scale(s,s);
  ctx.globalCompositeOperation='lighter';ctx.globalAlpha=.55;ctx.drawImage(glowSpr(col),-22,-22,44,44);
  ctx.globalAlpha=1;ctx.globalCompositeOperation='source-over';ctx.rotate(it.t*1.2);
  ctx.beginPath();for(let i=0;i<6;i++){const a=i/6*6.283;ctx.lineTo(Math.cos(a)*11,Math.sin(a)*11)}ctx.closePath();
  const g=ctx.createLinearGradient(-11,-11,11,11);g.addColorStop(0,'#2a3440');g.addColorStop(1,'#0c1118');ctx.fillStyle=g;ctx.fill();ctx.strokeStyle=col;ctx.lineWidth=2.2;ctx.stroke();
  ctx.rotate(-it.t*1.2);ctx.fillStyle=col;ctx.font='700 13px "Chakra Petch",sans-serif';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(lab,0,1);ctx.restore();
}
function drawPops(){
  ctx.save();ctx.textAlign='center';ctx.textBaseline='middle';ctx.lineJoin='round';
  for(const q of G.pops){const k=q.t/q.life,sc=q.t<.09?1.6-q.t*6.6:1,a=q.t>q.life-.22?(q.life-q.t)/.22:1,fl=q.t<.32&&Math.floor(q.t*18)%2===0;
    ctx.globalAlpha=clamp(a);ctx.font=`700 ${Math.round(q.size*sc)}px "Chakra Petch",sans-serif`;ctx.lineWidth=3.2;ctx.strokeStyle='rgba(6,8,14,.85)';ctx.strokeText(q.text,q.x,q.y);
    ctx.fillStyle=fl?'#ffffff':q.col;ctx.fillText(q.text,q.x,q.y)}
  ctx.restore();
}
// terreno: pezzi dipinti, crateri, foschia, mezzi a terra e ombre delle nuvole (in 2D o sulla texture della scena 3D)
// velo=true: scena 3D, il suolo è vero rilievo e qui restano solo crateri, mezzi a terra e ombre (su fondo trasparente)
function drawTerrain(velo){
  if(!velo){const k0=Math.floor(G.scroll/CH),k1=Math.floor((G.scroll+H)/CH);
  ctx.fillStyle='#0c1218';ctx.fillRect(0,0,W,H);
  for(let k=k0;k<=k1;k++){const ch=chunks.get(k);if(!ch)continue;const y=H-((k+1)*CH-G.scroll);ctx.drawImage(ch.cv,0,y-.5,W,CH+1)}}
  {const ds=decalSpr();for(const d of G.decals){const y=H-(d.wy-G.scroll);if(y<-30||y>H+30)continue;ctx.drawImage(ds,d.x-d.r,y-d.r,d.r*2,d.r*2)}}
  if(!velo)drawHaze();
  for(const e of G.gr){drawGround(e);drawDamageFX(e)}
  for(const c of G.clouds){ctx.globalAlpha=.42;ctx.drawImage(CLOUDS[c.i].sh,c.x+50,c.y+80,220*c.s,130*c.s)}
  ctx.globalAlpha=1;
}
// con la scena 3D gli aerei sono modelli veri: sul canvas 2D restano solo i dettagli (rotori, mirini, vita, lampi dei colpi)
function drawDamageFX(e){
  if(e.dead||e.hp==null||!e.mhp)return;
  const ratio=clamp(e.hp/e.mhp);if(ratio>.68)return;
  const severe=ratio<.3,ang=e.hd??e.dir??-Math.PI/2;
  const bx=e.x-Math.cos(ang)*(e.r||12)*.55,by=e.y-Math.sin(ang)*(e.r||12)*.55;
  ctx.save();ctx.globalCompositeOperation='lighter';
  const pulse=.72+.28*Math.sin(G.t*(severe?24:11)+(e.x||0));
  const g=ctx.createRadialGradient(bx,by,1,bx,by,severe?13:9);
  g.addColorStop(0,severe?'rgba(255,205,105,.72)':'rgba(80,86,92,.42)');
  g.addColorStop(1,'rgba(30,34,40,0)');
  ctx.fillStyle=g;ctx.beginPath();ctx.arc(bx,by,severe?13:9,0,Math.PI*2);ctx.fill();
  if(severe){ctx.fillStyle='rgba(255,95,35,.45)';ctx.beginPath();ctx.arc(bx,by,3+Math.random()*2,0,Math.PI*2);ctx.fill()}
  ctx.restore();
}
function drawAirOverlay(e){
  if(e.flash>0&&SPR){const s=e.k==='prop'?SPR.drone[0]:e.k==='heli'?(e.heavy?SPR.heliH:SPR.heli):SPR[e.k];
    if(s){const r=e.k==='prop'?e.ang+Math.PI/2:e.k==='heli'?Math.PI:(e.hd??Math.PI/2)+Math.PI/2,sc=e.k==='prop'?1.3:e.k==='heli'?(e.heavy?1.25:1.1):e.k==='bomber'||e.k==='fighter'?1:1.12;
      ctx.save();ctx.translate(e.x,e.y);ctx.rotate(r);ctx.scale(sc,sc);ctx.globalAlpha=Math.min(1,e.flash*14)*.8;ctx.drawImage(s.white,-s.w/2,-s.w/2,s.w,s.w);ctx.restore()}}
  if(e.k==='dart'&&e.st==='lock'&&Math.floor(e.t*14)%2){ctx.strokeStyle='rgba(255,60,60,.6)';ctx.lineWidth=1.4;ctx.setLineDash([6,6]);ctx.beginPath();ctx.moveTo(e.x,e.y+16);ctx.lineTo(e.x,H);ctx.stroke();ctx.setLineDash([])}
  if(e.k==='heli'){const sc=e.heavy?1.25:1.1;ctx.save();ctx.translate(e.x,e.y+2*sc);ctx.fillStyle='rgba(20,24,28,.18)';ctx.beginPath();ctx.arc(0,0,23*sc,0,7);ctx.fill();
    ctx.strokeStyle='rgba(18,20,24,.85)';ctx.lineWidth=2.2;ctx.lineCap='round';for(let i=0;i<(e.heavy?3:2);i++){const a=e.rot+i*Math.PI/(e.heavy?1.5:1);ctx.beginPath();ctx.moveTo(-Math.cos(a)*24*sc,-Math.sin(a)*24*sc);ctx.lineTo(Math.cos(a)*24*sc,Math.sin(a)*24*sc);ctx.stroke()}
    ctx.restore();if(e.mhp>8)hpBar(e.x,e.y-34,30,e.hp/e.mhp)}
  if(e.k==='bomber')hpBar(e.x,e.y-34,44,e.hp/e.mhp);
}
function draw(){
  const R3=attivo3D()||(SPR&&avvia3D());
  let scossa=null;
  if(G.shake>0){const k=Math.min(1,G.shake/.4)*10;scossa=[(Math.random()-.5)*k,(Math.random()-.5)*k]}
  if(R3){
    // il terreno va sulla texture della scena 3D, poi la scena si disegna sotto il canvas 2D (trasparente)
    set_ctx(contestoTerreno());ctx.save();drawTerrain(true);ctx.restore();set_ctx(ctx0);
    disegna3D(G,state,scossa);
    ctx.save();ctx.setTransform(1,0,0,1,0,0);ctx.clearRect(0,0,cv.width,cv.height);ctx.restore();
  }
  ctx.save();
  if(scossa)ctx.translate(scossa[0],scossa[1]);
  if(!R3)drawTerrain();
  for(const it of G.items)drawItem(it);
  drawCoins();
  if(!R3){
  for(const c of G.clouds)if(!c.hi){ctx.globalAlpha=c.a*.5;ctx.drawImage(CLOUDS[c.i].c,c.x,c.y,220*c.s,130*c.s)}ctx.globalAlpha=1;
  // every aircraft (enemies, bosses, the player) flies above the clouds; only the ground is hidden by them
  for(const c of G.clouds)if(c.hi){ctx.globalAlpha=c.a*.85;ctx.drawImage(CLOUDS[c.i].c,c.x,c.y,220*c.s,130*c.s)}ctx.globalAlpha=1;
  }
  if(G.boss)drawBoss(G.boss);
  for(const e of G.air){if(e.x<-100)continue;
    if(R3){drawAirOverlay(e);drawDamageFX(e);continue}
    if(e.k==='prop')drawProp(e);else if(e.k==='jet')drawJet(e);else if(e.k==='dart')drawDart(e);else if(e.k==='heli')drawHeli(e);
    else if(e.k==='fighter')drawFighter(e);else drawBomber(e);
    drawDamageFX(e)}
  ctx.save();ctx.globalCompositeOperation='lighter';
  const EBS=ebSprites();for(const b of G.eb){
    const r=b.r*2.3,ang=Math.atan2(b.vy,b.vx),len=clamp(9+Math.hypot(b.vx,b.vy)*.035,10,23);
    ctx.save();ctx.translate(b.x,b.y);ctx.rotate(ang);
    ctx.strokeStyle=b.boss?'rgba(255,80,205,.9)':'rgba(255,104,62,.9)';ctx.lineWidth=Math.max(1.6,b.r*.65);ctx.lineCap='round';
    ctx.beginPath();ctx.moveTo(-len,0);ctx.lineTo(-2,0);ctx.stroke();
    ctx.strokeStyle='rgba(255,240,210,.9)';ctx.lineWidth=Math.max(.7,b.r*.22);ctx.beginPath();ctx.moveTo(-len*.62,0);ctx.lineTo(-3,0);ctx.stroke();
    ctx.restore();ctx.drawImage(b.boss?EBS[1]:EBS[0],b.x-r,b.y-r,r*2,r*2);
  }
  ctx.restore();
  for(const b of G.eb){ctx.fillStyle='#fff';ctx.beginPath();ctx.arc(b.x,b.y,b.r*.45,0,7);ctx.fill()}
  for(const q of G.parts)if(q.t==='p'){const a=q.life/q.max;ctx.fillStyle=`rgba(200,220,255,${a*.35})`;ctx.beginPath();ctx.arc(q.x,q.y,q.s*(1.8-a),0,7);ctx.fill()}
  const p=G.p,pl=PILOTS[G.pilotKey];
  if(state==='menu'){if(!R3)drawFlyby()}
  else if(!p.dead&&!(G.inv>0&&state==='play'&&Math.floor(G.inv*12)%2)){
    if(!R3)drawHero(p,G.t);
    if(G.shield>0){ctx.save();ctx.globalCompositeOperation='lighter';const a=G.shield<2?(Math.floor(G.shield*8)%2?.2:.6):.55;
      ctx.strokeStyle=`rgba(110,210,255,${a})`;ctx.lineWidth=2;ctx.beginPath();ctx.arc(p.x,p.y,28+Math.sin(G.t*8),0,7);ctx.stroke();
      ctx.fillStyle=`rgba(110,210,255,${a*.16})`;ctx.fill();ctx.restore()}
    if(G.muzzle>0&&state==='play'){ctx.save();ctx.globalCompositeOperation='lighter';ctx.fillStyle=pl.bolt[1];
      for(const[dx]of PATTERNS[gunLevel()-1]){ctx.beginPath();ctx.arc(p.x+dx,p.y-24,3.4,0,7);ctx.fill()}ctx.restore()}
  }
  for(const m of G.missiles){const a=Math.atan2(m.vy,m.vx);ctx.save();ctx.translate(m.x,m.y);ctx.rotate(a);if(m.mini)ctx.scale(.7,.7);
    ctx.fillStyle='#d8dde2';ctx.fillRect(-6,-1.4,10,2.8);ctx.fillStyle='#e04040';ctx.fillRect(3,-1.4,2.6,2.8);ctx.fillStyle='#3a4048';ctx.fillRect(-6,-2.6,2.2,5.2);
    ctx.globalCompositeOperation='lighter';ctx.fillStyle='rgba(255,190,90,.95)';ctx.beginPath();ctx.moveTo(-6,-1.5);ctx.lineTo(-6,1.5);ctx.lineTo(-12-Math.random()*5,0);ctx.fill();ctx.restore()}
  if(G.bombT>0){const k=1-G.bombT/1.4;ctx.save();ctx.globalCompositeOperation='lighter';ctx.strokeStyle=`rgba(255,230,170,${(1-k)*.9})`;ctx.lineWidth=10*(1-k)+2;
    ctx.beginPath();ctx.arc(p.x,p.y,40+k*700,0,7);ctx.stroke();ctx.strokeStyle=`rgba(255,140,60,${(1-k)*.6})`;ctx.lineWidth=4;ctx.beginPath();ctx.arc(p.x,p.y,20+k*520,0,7);ctx.stroke();ctx.restore()}
  if(G.boost>0&&!p.dead){const f=clamp(G.boostT/G.boostTime);ctx.strokeStyle=f<.3&&Math.floor(G.t*8)%2?'rgba(255,77,109,.9)':'rgba(255,200,80,.85)';ctx.lineWidth=2.5;ctx.lineCap='round';
    ctx.beginPath();ctx.arc(p.x,p.y+2,32,-Math.PI/2,-Math.PI/2+f*6.283);ctx.stroke();ctx.lineCap='butt'}
  {const bs=boltSprites(CHOICE.pilot),gl=gunLevel(),fr=Math.floor(G.t*30)%2;ctx.save();
  for(const b of G.pb){const spr=bs[Math.min(2,gl>>1)][fr],a=Math.atan2(b.vx,-b.vy);
    if(Math.abs(a)>.01){ctx.save();ctx.translate(b.x,b.y);ctx.rotate(a);ctx.drawImage(spr,-7,-12,14,34);ctx.restore()}else ctx.drawImage(spr,b.x-7,b.y-12,14,34)}
  ctx.restore()}
  for(const q of G.parts){const a=Math.max(0,q.life/q.max);
    if(R3&&(q.t==='f'||q.t==='s'||q.t==='r'))continue; // fuoco, fumo e onde d'urto sono particelle 3D
    if(q.t==='f'){ctx.globalCompositeOperation='lighter';ctx.fillStyle=`rgba(255,${120+Math.floor(a*120)},${Math.floor(a*80)},${a})`;ctx.beginPath();ctx.arc(q.x,q.y,q.s*(.5+a*.6),0,7);ctx.fill();ctx.globalCompositeOperation='source-over'}
    else if(q.t==='s'){ctx.fillStyle=`rgba(40,40,44,${a*.45})`;ctx.beginPath();ctx.arc(q.x,q.y,q.s*(1.6-a*.6),0,7);ctx.fill()}
    else if(q.t==='d'){ctx.fillStyle=`rgba(20,18,16,${a})`;ctx.fillRect(q.x,q.y,q.s,q.s)}
    else if(q.t==='k'){ctx.fillStyle=q.water?`rgba(155,225,255,${a})`:`rgba(255,255,220,${a})`;ctx.fillRect(q.x,q.y,q.s,q.s)}
    else if(q.t==='r'){ctx.strokeStyle=q.water?`rgba(125,215,255,${a})`:`rgba(255,240,200,${a})`;ctx.lineWidth=3*a;ctx.beginPath();ctx.arc(q.x,q.y,q.s*(1.8-a),0,7);ctx.stroke()}}
  ctx.globalCompositeOperation='source-over';
  drawWeather();
  drawPops();drawNewThreat();
  ctx.restore();
  if(G.speed>150){const a=clamp((G.speed-150)/110)*.3;ctx.strokeStyle=`rgba(255,255,255,${a})`;ctx.lineWidth=1;
    for(let i=0;i<10;i++){const x=h2(i,Math.floor(G.t*8))*W,y=((G.t*900+i*97)%(H+80))-40;ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(x,y+30+G.speed*.12);ctx.stroke()}}
  ctx.drawImage(vignette(),0,0,W,H);
  if(G.phase==='warn'&&state==='play'){ctx.fillStyle=`rgba(220,30,40,${.12+.1*Math.sin(G.t*10)})`;ctx.fillRect(0,0,W,H)}
  if(G.flashT>0){ctx.fillStyle=`rgba(255,250,235,${G.flashT*1.6})`;ctx.fillRect(0,0,W,H)}
  if(G.hurtT>0){ctx.fillStyle=`rgba(200,30,20,${G.hurtT*.5})`;ctx.fillRect(0,0,W,H)}
  if(state!=='menu')drawHUD();
  if(state==='play'||state==='pause')drawSpecialButtons();
  drawSpeaker();
  if(G.fade>0){ctx.fillStyle=`rgba(0,0,0,${G.fade})`;ctx.fillRect(0,0,W,H)}
}
function drawSpecialButtons(){
  const fl=G.btnFlash>0&&Math.floor(G.t*8)%2;
  const btn=(x,y,n,label,hint,col,icon)=>{ctx.save();ctx.translate(x,y);const on=n>0;
    ctx.globalAlpha=on?1:.45;
    const g=ctx.createRadialGradient(-6,-8,2,0,0,27);g.addColorStop(0,'rgba(40,52,62,.92)');g.addColorStop(1,'rgba(8,14,18,.88)');
    ctx.fillStyle=g;ctx.beginPath();ctx.arc(0,0,26,0,7);ctx.fill();ctx.strokeStyle=fl&&on?'#fff':col;ctx.lineWidth=3;ctx.stroke();
    icon();
    ctx.fillStyle=col;ctx.beginPath();ctx.arc(19,-19,9,0,7);ctx.fill();ctx.fillStyle='#0d1418';ctx.font='700 12px "Chakra Petch",sans-serif';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(String(n),19,-18.5);
    ctx.fillStyle='rgba(6,12,16,.7)';rr(-30,29,60,24,5);ctx.fill();
    ctx.fillStyle=col;ctx.font='700 9px "Chakra Petch",sans-serif';ctx.fillText(label,0,36);
    ctx.fillStyle='rgba(242,230,200,.85)';ctx.font='600 8px "Chakra Petch",sans-serif';ctx.fillText(hint,0,46);ctx.restore()};
  const touchy=lastInput==='touch';
  btn(BTN.bomb[0],BTN.bomb[1],G.bombs,'BOMB',touchy?'TAP HERE':'SPACE / R-CLICK','#ff6b5a',()=>{ctx.fillStyle='#2b2f36';ctx.beginPath();ctx.arc(0,1,10,0,7);ctx.fill();ctx.strokeStyle='#ff6b5a';ctx.lineWidth=1.5;ctx.stroke();ctx.fillStyle='#ff6b5a';ctx.fillRect(-2,-13,4,5);ctx.fillStyle='#ffd36b';ctx.beginPath();ctx.arc(0,-14,2,0,7);ctx.fill();ctx.fillStyle='rgba(255,255,255,.45)';ctx.beginPath();ctx.arc(-3.5,-2.5,2.6,0,7);ctx.fill()});
  btn(BTN.msl[0],BTN.msl[1],G.msl,'MISSILES',touchy?'TAP HERE':'X / CLICK','#6aa8ff',()=>{for(const o of[-5,5]){ctx.save();ctx.translate(o,o*.2);ctx.rotate(-Math.PI/2);ctx.fillStyle='#e8e6e0';ctx.fillRect(-9,-2.3,15,4.6);ctx.fillStyle='#c8473b';ctx.fillRect(6,-2.3,3.5,4.6);ctx.fillStyle='#6aa8ff';ctx.fillRect(-9,-4.2,3.5,8.4);ctx.restore()}});
}
function drawSpeaker(){
  ctx.save();ctx.translate(W/2,H-18);ctx.globalAlpha=.7;ctx.fillStyle='rgba(6,12,16,.6)';ctx.beginPath();ctx.arc(0,0,11,0,7);ctx.fill();
  ctx.fillStyle='#f2e6c8';ctx.beginPath();ctx.moveTo(-6,-2.5);ctx.lineTo(-3.5,-2.5);ctx.lineTo(0,-6);ctx.lineTo(0,6);ctx.lineTo(-3.5,2.5);ctx.lineTo(-6,2.5);ctx.closePath();ctx.fill();
  ctx.strokeStyle='#f2e6c8';ctx.lineWidth=1.3;
  if(AU.on){ctx.beginPath();ctx.arc(1,0,3.5,-.9,.9);ctx.stroke();ctx.beginPath();ctx.arc(1,0,6,-.9,.9);ctx.stroke()}
  else{ctx.beginPath();ctx.moveTo(2.5,-3.5);ctx.lineTo(7.5,3.5);ctx.moveTo(7.5,-3.5);ctx.lineTo(2.5,3.5);ctx.stroke()}
  ctx.restore();
}
function wrapText(t,x,y,maxW,lh){const words=t.split(' ');let line='',yy=y;for(const w of words){const test=line?line+' '+w:w;if(ctx.measureText(test).width>maxW&&line){ctx.fillText(line,x,yy);line=w;yy+=lh}else line=test}ctx.fillText(line,x,yy)}
function drawNewThreat(){
  if(!G.newT||!G.newT.length||state!=='play')return;const r=G.newT[0];G.ntT=(G.ntT||0)+1/60;if(G.ntT>2.6){G.newT.shift();G.ntT=0;return}
  const a=Math.min(1,G.ntT*4,(2.6-G.ntT)*3),y=150;ctx.save();ctx.globalAlpha=a;ctx.fillStyle='rgba(8,12,20,.72)';rr(W/2-110,y-24,220,48,8);ctx.fill();ctx.strokeStyle='#ff9f43';ctx.lineWidth=1.2;rr(W/2-110,y-24,220,48,8);ctx.stroke();
  const sp=rosterSprite(r.id);if(sp)ctx.drawImage(sp.c,W/2-104,y-21,42,42);
  ctx.textAlign='left';ctx.textBaseline='middle';ctx.fillStyle='#ff9f43';ctx.font="700 10px 'Chakra Petch',system-ui,sans-serif";ctx.fillText('NEW THREAT',W/2-56,y-10);
  ctx.fillStyle='#fff';ctx.font="400 17px 'Saira Stencil One',system-ui,sans-serif";ctx.fillText(r.name,W/2-56,y+5);ctx.fillStyle='rgba(255,255,255,.7)';ctx.font="600 9px 'Chakra Petch',system-ui,sans-serif";ctx.fillText(r.kind.toUpperCase(),W/2-56,y+18);ctx.restore()}
let VIG=null,DECAL=null,HUDB=null;
function vignette(){if(VIG)return VIG;const c=cvs(90,160),g=c.getContext('2d'),vg=g.createRadialGradient(45,80,44.8,45,80,120);vg.addColorStop(0,'rgba(0,0,0,0)');vg.addColorStop(1,'rgba(2,6,12,.5)');g.fillStyle=vg;g.fillRect(0,0,90,160);return VIG=c}
function decalSpr(){if(DECAL)return DECAL;const c=cvs(48,48),g=c.getContext('2d'),gr=g.createRadialGradient(24,24,0,24,24,24);gr.addColorStop(0,'rgba(8,6,6,.75)');gr.addColorStop(.6,'rgba(20,14,12,.35)');gr.addColorStop(1,'rgba(20,14,12,0)');g.fillStyle=gr;g.fillRect(0,0,48,48);return DECAL=c}
function drawHUD(){
  if(!HUDB){HUDB=cvs(4,64);const g=HUDB.getContext('2d'),gr=g.createLinearGradient(0,0,0,64);gr.addColorStop(0,'rgba(6,12,16,.88)');gr.addColorStop(1,'rgba(6,12,16,0)');g.fillStyle=gr;g.fillRect(0,0,4,64)}ctx.drawImage(HUDB,0,0,W,64);
  const pr=G.phase==='run'?clamp((G.scroll-G.lvlStart)/G.lvlLen):1;
  ctx.fillStyle='rgba(255,255,255,.1)';ctx.fillRect(0,0,W,4);
  const pg=ctx.createLinearGradient(0,0,W,0);pg.addColorStop(0,'#8fd3e8');pg.addColorStop(.7,'#ffb53d');pg.addColorStop(1,'#ff4d6d');
  ctx.fillStyle=pg;ctx.fillRect(0,0,W*pr,4);
  ctx.fillStyle='#ff4d6d';ctx.beginPath();ctx.arc(W-5,6,4,0,7);ctx.fill();
  ctx.textBaseline='alphabetic';
  ctx.font='600 9px "Chakra Petch",sans-serif';ctx.fillStyle='#8fd3e8';ctx.textAlign='left';ctx.fillText('SCORE',12,19);
  ctx.font='700 21px "Chakra Petch",sans-serif';ctx.fillStyle='#f2e6c8';ctx.fillText(fmtInt(G.score),12,39);
  ctx.font='600 11px "Chakra Petch",sans-serif';ctx.fillStyle='#8fd3e8';ctx.fillText(fmtKm((G.distBase||0)+G.scroll),12,54);
  {const cx=78,cy=50;const cg=ctx.createRadialGradient(cx-1,cy-1,.5,cx,cy,5);cg.addColorStop(0,'#fff6c0');cg.addColorStop(.5,'#ffd23a');cg.addColorStop(1,'#b8740c');ctx.fillStyle=cg;ctx.beginPath();ctx.arc(cx,cy,4.6,0,7);ctx.fill();ctx.fillStyle='#ffd84a';ctx.fillText('\u00d7'+(G.coinN||0),cx+8,54)}
  ctx.textAlign='center';ctx.font='600 9px "Chakra Petch",sans-serif';ctx.fillStyle='#8fd3e8';ctx.fillText('STAGE '+G.level+'/'+NSTAGES+' \u00b7 GUNS',W/2,19);
  const gl=gunLevel();
  for(let i=0;i<6;i++){const on=i<gl,boosted=i>=G.base&&on;ctx.fillStyle=on?(boosted?'#ffd36b':'#ffb53d'):'rgba(255,255,255,.14)';
    ctx.fillRect(W/2-41+i*14,26,10,12);if(on){ctx.fillStyle='rgba(255,255,255,.35)';ctx.fillRect(W/2-41+i*14,26,10,2)}}
  if(G.boost>0){const f=clamp(G.boostT/G.boostTime);ctx.fillStyle='rgba(255,255,255,.12)';ctx.fillRect(W/2-41,43,80,4);
    ctx.fillStyle=f<.3&&Math.floor(G.t*8)%2?'#ff4d6d':'#ffd36b';ctx.fillRect(W/2-41,43,80*f,4);
    ctx.font='600 9px "Chakra Petch",sans-serif';ctx.fillStyle='#ffd36b';ctx.fillText('POWER '+Math.ceil(G.boostT)+'s',W/2,58)}
  if(G.combo>1&&G.phase!=='clear'){const f=clamp(G.comboT/COMBO_TIME),fl=G.multFlash>0&&Math.floor(G.t*16)%2,y0=G.boss?108:70;ctx.save();
    ctx.textAlign='right';ctx.font='700 18px "Chakra Petch",sans-serif';ctx.lineWidth=3;ctx.strokeStyle='rgba(6,8,14,.8)';ctx.strokeText(G.combo+'',W-14,y0+14);ctx.fillStyle=fl?'#fff':'#ff5fd2';ctx.fillText(G.combo+'',W-14,y0+14);
    ctx.font='700 9px "Chakra Petch",sans-serif';ctx.fillStyle='#f2e6c8';ctx.fillText('COMBO'+(G.mult>1?' \u00b7 x'+G.mult:''),W-14,y0+26);
    ctx.fillStyle='rgba(255,255,255,.14)';ctx.fillRect(W-74,y0+30,60,3);ctx.fillStyle='#ff5fd2';ctx.fillRect(W-74,y0+30,60*f,3);ctx.restore()}
  ctx.textAlign='right';ctx.font='600 9px "Chakra Petch",sans-serif';ctx.fillStyle='#8fd3e8';ctx.fillText('LIVES',W-12,19);
  for(let i=0;i<G.lives;i++){const x=W-18-i*18,y=32;if(SPR)ctx.drawImage(SPR.hero[G.pilotKey].c,x-9,y-9,18,18);else{ctx.save();ctx.translate(x,y);ctx.fillStyle=PILOTS[G.pilotKey].accent;pathFrom(JET,.45);ctx.fill();ctx.restore()}}
  if(G.shield>0){ctx.font='600 10px "Chakra Petch",sans-serif';ctx.fillStyle='#6ed2ff';ctx.fillText('SHIELD '+Math.ceil(G.shield)+'s',W-12,54)}
  ctx.textAlign='center';
  const B=G.boss;
  if(B&&B.phase!=='dying'){
    const tot=clamp(B.hp/B.mhp);
    ctx.fillStyle='rgba(6,12,16,.72)';rr(16,66,W-32,30,6);ctx.fill();
    ctx.font='12px "Saira Stencil One",Impact,sans-serif';ctx.fillStyle='#ff9fb5';ctx.textAlign='left';ctx.fillText(B.name,26,80);
    ctx.textAlign='right';ctx.font='700 10px "Chakra Petch",sans-serif';ctx.fillStyle='#f2e6c8';ctx.fillText(Math.ceil(tot*100)+'%',W-26,80);
    ctx.fillStyle='rgba(255,255,255,.12)';ctx.fillRect(26,86,W-52,5);
    const bg=ctx.createLinearGradient(26,0,W-26,0);bg.addColorStop(0,'#ff4d6d');bg.addColorStop(1,'#ff9f43');ctx.fillStyle=B.flash>0?'#fff':bg;ctx.fillRect(26,86,(W-52)*tot,5);ctx.textAlign='center'}
  if(G.bannerT>0){const a=Math.min(1,G.bannerT*1.5);ctx.globalAlpha=a;
    ctx.fillStyle='rgba(6,12,16,.6)';ctx.fillRect(0,104,W,40);
    ctx.font='600 9px "Chakra Petch",sans-serif';ctx.fillStyle=G.phase==='warn'?'#ff9fb5':'#8fd3e8';ctx.fillText(G.bannerSub,W/2,118);
    ctx.font='19px "Saira Stencil One",Impact,sans-serif';ctx.fillStyle=G.phase==='warn'?'#ff4d6d':'#f2e6c8';ctx.fillText(G.banner,W/2,137);ctx.globalAlpha=1}
  if(G.briefT>0&&G.phase==='run'){const a=Math.min(1,G.briefT,(6-G.briefT)*3);ctx.save();ctx.globalAlpha=a;ctx.fillStyle='rgba(6,12,16,.55)';rr(24,150,W-48,40,6);ctx.fill();
    ctx.fillStyle='#f2e6c8';ctx.font='italic 500 11px "Chakra Petch",sans-serif';ctx.textAlign='center';wrapText(G.brief,W/2,165,W-64,13);ctx.restore()}
  if(G.tutT>0&&G.tutT<5.5&&state==='play'){const a=Math.min(1,G.tutT,(5.5-G.tutT)*3);ctx.save();ctx.globalAlpha=a;ctx.fillStyle='rgba(6,12,16,.72)';rr(70,H-128,W-140,44,7);ctx.fill();
    ctx.textAlign='center';ctx.fillStyle='#ffd36b';ctx.font='700 10px "Chakra Petch",sans-serif';ctx.fillText(lastInput==='touch'?'DRAG YOUR FINGER TO FLY':'MOVE THE MOUSE TO FLY',W/2,H-111);
    ctx.fillStyle='#f2e6c8';ctx.font='500 9px "Chakra Petch",sans-serif';ctx.fillText('Special weapons: the buttons below \u2193',W/2,H-96);
    ctx.strokeStyle='rgba(255,211,107,.8)';ctx.lineWidth=1.5;ctx.setLineDash([3,3]);ctx.beginPath();ctx.moveTo(72,H-100);ctx.lineTo(BTN.bomb[0]+12,BTN.bomb[1]-24);ctx.moveTo(W-72,H-100);ctx.lineTo(BTN.msl[0]-12,BTN.msl[1]-24);ctx.stroke();ctx.setLineDash([]);ctx.restore()}
  if(G.msgT>0){ctx.save();ctx.globalAlpha=Math.min(1,G.msgT*2);ctx.font='24px "Saira Stencil One",Impact,sans-serif';
    ctx.fillStyle='#9a5a0c';ctx.fillText(G.msg,W/2,H/2-30+3);ctx.fillStyle='#ffb53d';ctx.fillText(G.msg,W/2,H/2-30);ctx.restore()}
}

export { DECAL, HUDB, ITEM, VIG, decalSpr, draw, drawHUD, drawItem, drawNewThreat, drawPops, drawSpeaker, drawSpecialButtons, vignette, wrapText };
