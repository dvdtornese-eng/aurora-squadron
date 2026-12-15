// Aurora Squadron — Foschia, meteo, passaggi in volo e disegni 2D di riserva di giocatore, nemici e boss.
import { H, Q, W, clamp, ctx } from './core.js';
import { THM, WORLD, cvs, h2, shade } from './terrain.js';
import { DART, DELTA, JET, drawShadow, pathFrom, rr } from './sprites2d.js';
import { PILOTS } from './campaign.js';
import { SPR, dShadow, rollOf } from './models.js';
import { G } from './state.js';

const MIST={pacificClear:[220,239,241],pacificAtoll:[221,242,239],pacificStorm:[186,208,220],pacificJungle:[205,226,207],pacificBase:[220,232,224],medieval:[242,234,212],jungle:[206,232,206],citadel:[120,96,150],alien:[206,176,232],moon:[214,216,224],volcano:[150,118,108],spring:[226,238,232],autumn:[244,230,206],gold:[250,236,208],red:[250,224,204],alpine:[232,240,250],ice:[238,246,255],tropic:[220,244,246],storm:[196,208,220],day:[228,228,234],dusk:[246,214,214],abyss:[126,104,156]};
let HAZE=null;
function pnoise(x,y,px,py){const xi=Math.floor(x),yi=Math.floor(y),xf=x-xi,yf=y-yi,u=xf*xf*(3-2*xf),v=yf*yf*(3-2*yf),m=(a,p)=>((a%p)+p)%p;
  const a=h2(m(xi,px),m(yi,py)),b=h2(m(xi+1,px),m(yi,py)),c=h2(m(xi,px),m(yi+1,py)),d=h2(m(xi+1,px),m(yi+1,py));return a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v}
function makeHaze(pal){
  const w=90,h=160,c=cvs(w,h),g=c.getContext('2d'),im=g.createImageData(w,h),d=im.data,col=MIST[pal]||MIST.spring;
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){let n=0,a=.5,f=1,nn=0;for(let o=0;o<3;o++){n+=a*pnoise(x/20*f,y/20*f,1e6,8*f);nn+=a;f*=2;a*=.5}n/=nn;
    const al=clamp((n-.42)*2)*.5,i=(y*w+x)*4;d[i]=col[0];d[i+1]=col[1];d[i+2]=col[2];d[i+3]=al*255}
  g.putImageData(im,0,0);return{c,pal}}
function drawHaze(){
  if(Q.low||!(WORLD[THM[THM.length-1].th]||{}).haze)return;const pal=THM[THM.length-1].pal;if(!HAZE||HAZE.pal!==pal)HAZE=makeHaze(pal);
  ctx.save();ctx.globalAlpha=Math.min(1,.62+.38*(G.cd||0));const off=((G.scroll*.55+G.t*6)%H+H)%H;ctx.drawImage(HAZE.c,0,off-H,W,H);ctx.drawImage(HAZE.c,0,off,W,H);ctx.restore()}

// ---- weather: each world has its own (falling snow, desert dust, alien spores, embers and ash) ----
function updWeather(dt,speed){let k=(WORLD[THM[THM.length-1].th]||{}).wx;if(k==='glint'&&THM[THM.length-1].pal==='storm')k='rain';if(!k){G.wx=null;return}
  if(!G.wx||G.wx.k!==k){const n={snow:70,dust:16,spores:34,embers:46,glint:40,rain:60}[k],P=[];for(let i=0;i<n;i++)P.push({x:h2(i,3)*W,y:h2(i,7)*H,s:h2(i,11),ph:h2(i,13)*6.28});G.wx={k,P}}
  const t=G.t;for(const q of G.wx.P){
    if(k==='snow'){q.y+=(speed*.35+30+q.s*50)*dt;q.x+=Math.sin(t*1.2+q.ph)*14*dt-8*dt}
    else if(k==='dust'){q.x+=(160+q.s*140)*dt;q.y+=(speed*.2+10)*dt}
    else if(k==='glint'){q.y+=speed*dt;q.x+=4*dt}
    else if(k==='rain'){q.y+=(420+q.s*160)*dt;q.x+=(-90)*dt}
    else if(k==='spores'){q.y+=(speed*.3-12+q.s*8)*dt;q.x+=Math.sin(t*.7+q.ph)*10*dt}
    else{q.y+=(q.s<.6?-(30+q.s*70):speed*.4+20)*dt;q.x+=Math.sin(t*2+q.ph)*18*dt}
    if(q.y>H+10){q.y=-10;q.x=((q.x*7.13+13)%W+W)%W}if(q.y<-12){q.y=H+8}if(q.x>W+80)q.x=-80;if(q.x<-10)q.x=W+8}}
function drawWeather(){if(!G.wx)return;const k=G.wx.k,t=G.t;ctx.save();
  if(k==='snow'){ctx.fillStyle='rgba(255,255,255,.85)';for(const q of G.wx.P){const r=.8+q.s*1.8;ctx.globalAlpha=.45+q.s*.5;ctx.fillRect(q.x-r/2,q.y-r/2,r,r)}}
  else if(k==='glint'){ctx.globalCompositeOperation='lighter';for(const q of G.wx.P){const a=Math.max(0,Math.sin(t*3+q.ph*5));if(a<.4)continue;ctx.fillStyle=`rgba(255,255,240,${(a-.4)*1.2})`;ctx.fillRect(q.x-2,q.y,4,1);ctx.fillRect(q.x,q.y-1.5,1,4)}}
  else if(k==='rain'){ctx.strokeStyle='rgba(200,220,240,.35)';ctx.lineWidth=1;ctx.beginPath();for(const q of G.wx.P){ctx.moveTo(q.x,q.y);ctx.lineTo(q.x+5,q.y-22)}ctx.stroke()}
  else if(k==='dust'){ctx.strokeStyle='rgba(250,226,170,.22)';ctx.lineWidth=1.2;ctx.beginPath();for(const q of G.wx.P){ctx.moveTo(q.x,q.y);ctx.lineTo(q.x-40-q.s*60,q.y-3)}ctx.stroke()}
  else if(k==='spores'){ctx.globalCompositeOperation='lighter';for(const q of G.wx.P){const a=.35+.3*Math.sin(t*3+q.ph);ctx.fillStyle=q.s<.5?`rgba(120,255,230,${a})`:`rgba(255,120,240,${a})`;const r=1+q.s*1.6;ctx.fillRect(q.x-r/2,q.y-r/2,r,r)}}
  else{ctx.globalCompositeOperation='lighter';for(const q of G.wx.P){if(q.s<.6){const a=.5+.5*Math.sin(t*9+q.ph*3);ctx.fillStyle=`rgba(255,${140+q.s*150|0},40,${a})`;ctx.fillRect(q.x-1,q.y-1,2,2)}}
    ctx.globalCompositeOperation='source-over';ctx.fillStyle='rgba(60,56,56,.6)';for(const q of G.wx.P)if(q.s>=.6)ctx.fillRect(q.x,q.y,1.6,1.6)}
  ctx.restore()}
function drawFlyby(){
  if(!SPR)return;const t=G.t,cyc=(t*58)%(H+460),by=H+170-cyc,bx=W/2+46*Math.sin(t*.33),bank=Math.cos(t*.33)*.32;
  for(const[k,dx,dy]of[['vega',0,0],['marco',-52,46],['kofi',52,46],['zyx',0,92]]){const x=bx+dx+Math.sin(t*1.3+dx)*2,y=by+dy,pl=PILOTS[k],hs=rollOf(SPR.hero[k],-bank*2.4);
    const cg=ctx.createLinearGradient(0,y+18,0,y+200);cg.addColorStop(0,'rgba(255,255,255,.32)');cg.addColorStop(1,'rgba(255,255,255,0)');ctx.strokeStyle=cg;ctx.lineWidth=2.4;
    for(const[nx]of pl.nozzles){ctx.beginPath();ctx.moveTo(x+nx,y+18);ctx.lineTo(x+nx-bank*30,y+200);ctx.stroke()}
    dShadow(hs,x,y,0,1.6,1.3);ctx.save();ctx.translate(x,y);ctx.scale(1.3,1.3);ctx.globalCompositeOperation='lighter';
    for(const[nx,ny]of pl.nozzles){const gr=ctx.createRadialGradient(nx,ny+2,0,nx,ny+2,11);gr.addColorStop(0,pl.bolt[1]);gr.addColorStop(1,'rgba(0,0,0,0)');ctx.fillStyle=gr;ctx.globalAlpha=.75;ctx.beginPath();ctx.arc(nx,ny+2,11,0,7);ctx.fill();ctx.globalAlpha=1;
      ctx.fillStyle=pl.bolt[0];ctx.beginPath();ctx.moveTo(nx-1.8,ny);ctx.lineTo(nx+1.8,ny);ctx.lineTo(nx,ny+8+Math.random()*6);ctx.closePath();ctx.fill()}
    ctx.globalCompositeOperation='source-over';ctx.globalAlpha=.45;ctx.drawImage(hs.edge,-26,-26,52,52);ctx.globalAlpha=1;ctx.drawImage(hs.dark,-26,-26,52,52);ctx.drawImage(hs.c,-26,-26,52,52);ctx.restore()}
}
function drawHero(p,t){
  const pl=PILOTS[G.pilotKey],tilt=p.bank*.06;
  if(SPR){
    const hs=rollOf(SPR.hero[G.pilotKey],p.bank*1.15);
    dShadow(hs,p.x,p.y,tilt,1,1);
    ctx.save();ctx.translate(p.x,p.y);ctx.rotate(tilt);
    ctx.globalAlpha=.42;ctx.drawImage(hs.edge,-28,-30,56,60);ctx.globalAlpha=1;
    ctx.drawImage(hs.dark,-28,-30,56,60);ctx.drawImage(hs.c,-28,-30,56,60);
    ctx.restore();return;
  }
  // Native 2D F4F-inspired top-down silhouette: carrier fighter with panel detail and US Navy roundels.
  const palette={vega:['#52634f','#9da58e'],marco:['#5c6e4d','#c2b992'],kofi:['#596b59','#b9bca7'],zyx:['#4d6074','#b4bdc2'],aiko:['#5d7658','#b9c3aa'],rafael:['#52675f','#b7b9aa']}[G.pilotKey]||['#596b55','#aeb7a2'];
  ctx.save();ctx.translate(p.x,p.y);ctx.rotate(tilt);
  ctx.fillStyle='rgba(2,12,18,.25)';ctx.beginPath();ctx.ellipse(2,7,24,31,0,0,7);ctx.fill();
  const wing=ctx.createLinearGradient(-25,0,25,0);wing.addColorStop(0,'#354638');wing.addColorStop(.16,palette[0]);wing.addColorStop(.5,palette[1]);wing.addColorStop(.84,palette[0]);wing.addColorStop(1,'#354638');
  ctx.fillStyle=wing;ctx.beginPath();ctx.moveTo(-4,-8);ctx.lineTo(-18,-4);ctx.lineTo(-24,1);ctx.lineTo(-24,6);ctx.lineTo(-21,9);ctx.lineTo(-6,5);ctx.lineTo(-4,8);ctx.lineTo(4,8);ctx.lineTo(6,5);ctx.lineTo(21,9);ctx.lineTo(24,6);ctx.lineTo(24,1);ctx.lineTo(18,-4);ctx.lineTo(4,-8);ctx.closePath();ctx.fill();
  ctx.strokeStyle='rgba(24,34,27,.95)';ctx.lineWidth=1.15;ctx.stroke();
  ctx.strokeStyle='rgba(25,39,31,.62)';ctx.lineWidth=.65;ctx.beginPath();ctx.moveTo(-20,5);ctx.lineTo(-7,1);ctx.lineTo(-5,5);ctx.moveTo(20,5);ctx.lineTo(7,1);ctx.lineTo(5,5);ctx.moveTo(-16,-3);ctx.lineTo(-7,-1);ctx.moveTo(16,-3);ctx.lineTo(7,-1);ctx.stroke();
  ctx.fillStyle=palette[0];ctx.beginPath();ctx.moveTo(-2,17);ctx.lineTo(-9,22);ctx.lineTo(-10,25);ctx.lineTo(-3,24);ctx.lineTo(3,24);ctx.lineTo(10,25);ctx.lineTo(9,22);ctx.lineTo(2,17);ctx.closePath();ctx.fill();ctx.stroke();
  const body=ctx.createLinearGradient(-4,0,4,0);body.addColorStop(0,'#344437');body.addColorStop(.38,palette[0]);body.addColorStop(.62,palette[1]);body.addColorStop(1,'#344437');
  ctx.fillStyle=body;ctx.beginPath();ctx.moveTo(0,-27);ctx.bezierCurveTo(3,-24,3.2,-17,3.1,-10);ctx.lineTo(4,14);ctx.lineTo(2.4,23);ctx.lineTo(-2.4,23);ctx.lineTo(-4,14);ctx.lineTo(-3.1,-10);ctx.bezierCurveTo(-3.2,-17,-3,-24,0,-27);ctx.closePath();ctx.fill();ctx.strokeStyle='rgba(22,31,25,.95)';ctx.lineWidth=1;ctx.stroke();
  ctx.fillStyle='#3d4b3e';ctx.beginPath();ctx.ellipse(0,-22,3.1,4.2,0,0,7);ctx.fill();
  ctx.fillStyle='rgba(28,78,101,.96)';ctx.beginPath();ctx.ellipse(0,-7.5,2.7,6.1,0,0,7);ctx.fill();ctx.strokeStyle='rgba(218,236,237,.7)';ctx.lineWidth=.7;ctx.stroke();
  ctx.strokeStyle='rgba(225,234,216,.38)';ctx.beginPath();ctx.moveTo(0,-12);ctx.lineTo(0,-3);ctx.stroke();
  for(const x of[-15,15]){ctx.fillStyle='#f0eee2';ctx.beginPath();ctx.arc(x,2,3.1,0,7);ctx.fill();ctx.fillStyle='#315d83';ctx.beginPath();ctx.arc(x,2,2.45,0,7);ctx.fill();ctx.fillStyle='#f5f2e7';ctx.beginPath();ctx.arc(x,2,1.35,0,7);ctx.fill()}
  ctx.fillStyle='rgba(26,31,25,.8)';for(const x of[-4,4])ctx.fillRect(x-.6,-17,1.2,2.5);
  ctx.fillStyle='#e7e1c7';ctx.beginPath();ctx.arc(-22,5,1.15,0,7);ctx.arc(22,5,1.15,0,7);ctx.fill();
  ctx.save();ctx.translate(0,-27);ctx.rotate(t*19);ctx.fillStyle='rgba(25,33,30,.82)';ctx.fillRect(-1,-10,2,20);ctx.fillRect(-10,-1,20,2);ctx.fillStyle='#d9d7c8';ctx.beginPath();ctx.arc(0,0,2,0,7);ctx.fill();ctx.restore();
  ctx.restore();
}


// --- enemy air ---
function drawProp2D(e){
  const f=e.flash>0,pal=e.pal,rot=e.ang+Math.PI/2;
  ctx.save();ctx.translate(e.x+12,e.y+18);ctx.rotate(rot);ctx.fillStyle='rgba(5,15,10,.25)';rr(-12,-3,24,7,3.5);ctx.fill();ctx.beginPath();ctx.ellipse(0,0,4,10,0,0,7);ctx.fill();ctx.restore();
  ctx.save();ctx.translate(e.x,e.y);ctx.rotate(rot);
  ctx.fillStyle=f?'#fff':pal.b;rr(-6,8,12,4.5,2);ctx.fill();
  const g=ctx.createLinearGradient(0,-4,0,4);g.addColorStop(0,f?'#fff':shade(pal.w,1.15));g.addColorStop(1,f?'#fff':shade(pal.w,.8));
  ctx.fillStyle=g;rr(-13,-3.5,26,7.5,3.6);ctx.fill();ctx.strokeStyle='rgba(0,0,0,.35)';ctx.lineWidth=.6;ctx.stroke();
  ctx.fillStyle=f?'#fff':pal.b;ctx.beginPath();ctx.ellipse(0,0,4,11,0,0,7);ctx.fill();ctx.strokeStyle='rgba(12,14,20,.8)';ctx.lineWidth=1;ctx.stroke();
  ctx.fillStyle='#fff';ctx.beginPath();ctx.arc(-8,.3,2.4,0,7);ctx.arc(8,.3,2.4,0,7);ctx.fill();
  ctx.fillStyle=pal.m;ctx.beginPath();ctx.arc(-8,.3,1.4,0,7);ctx.arc(8,.3,1.4,0,7);ctx.fill();
  ctx.fillStyle='rgba(25,35,45,.85)';ctx.beginPath();ctx.ellipse(0,-1.5,2.2,3.2,0,0,7);ctx.fill();
  ctx.fillStyle=pal.m;ctx.beginPath();ctx.arc(0,-11,2.4,0,7);ctx.fill();
  ctx.fillStyle='rgba(230,240,255,.25)';ctx.beginPath();ctx.ellipse(0,-12.5,8,1.6,0,0,7);ctx.fill();
  ctx.restore();
}
function drawPacificAircraft2D(e,kind){
  const f=e.flash>0,bomber=kind==='bomber',torpedo=kind==='torpedo';
  ctx.save();ctx.translate(e.x,e.y);ctx.rotate(Math.PI);
  // soft contact shadow and clear silhouette, with a light underside edge
  ctx.fillStyle='rgba(4,14,18,.2)';ctx.beginPath();ctx.ellipse(2,5,bomber?39:25,bomber?25:20,0,0,7);ctx.fill();
  const wing=ctx.createLinearGradient(- (bomber?40:25),0,bomber?40:25,0);
  wing.addColorStop(0,f?'#fff':'#3f4b3b');wing.addColorStop(.5,f?'#fff':bomber?'#849078':'#9aa18b');wing.addColorStop(1,f?'#fff':'#3f4b3b');
  ctx.fillStyle=wing;ctx.beginPath();
  if(bomber){ctx.moveTo(-5,9);ctx.lineTo(-42,-3);ctx.lineTo(-45,-8);ctx.lineTo(-39,-13);ctx.lineTo(-6,-4);ctx.lineTo(0,-7);ctx.lineTo(6,-4);ctx.lineTo(39,-13);ctx.lineTo(45,-8);ctx.lineTo(42,-3);ctx.lineTo(5,9)}
  else{ctx.moveTo(-4,8);ctx.lineTo(-24,-2);ctx.lineTo(-25,-7);ctx.lineTo(-19,-9);ctx.lineTo(-5,-4);ctx.lineTo(0,-7);ctx.lineTo(5,-4);ctx.lineTo(19,-9);ctx.lineTo(25,-7);ctx.lineTo(24,-2)}
  ctx.closePath();ctx.fill();ctx.strokeStyle='rgba(25,34,28,.8)';ctx.lineWidth=1;ctx.stroke();
  // ailerons and panel breaks
  ctx.strokeStyle='rgba(30,40,34,.5)';ctx.lineWidth=.65;ctx.beginPath();ctx.moveTo(-18,-5);ctx.lineTo(-6,-1);ctx.moveTo(18,-5);ctx.lineTo(6,-1);ctx.stroke();
  // fuselage and tailplane
  ctx.fillStyle=f?'#fff':'#68745a';ctx.beginPath();ctx.moveTo(-2,-22);ctx.lineTo(2,-22);ctx.lineTo(4,17);ctx.lineTo(2,25);ctx.lineTo(-2,25);ctx.lineTo(-4,17);ctx.closePath();ctx.fill();ctx.stroke();
  ctx.fillStyle=f?'#fff':'#7f8970';ctx.beginPath();ctx.moveTo(-2,-15);ctx.lineTo(-9,-21);ctx.lineTo(-10,-24);ctx.lineTo(-2,-22);ctx.lineTo(2,-22);ctx.lineTo(10,-24);ctx.lineTo(9,-21);ctx.lineTo(2,-15);ctx.closePath();ctx.fill();
  // cockpit canopy and rear glazing
  ctx.fillStyle='rgba(36,75,91,.95)';ctx.beginPath();ctx.ellipse(0,-7,2.4,bomber?6:5,0,0,7);ctx.fill();
  ctx.strokeStyle='rgba(220,232,224,.65)';ctx.lineWidth=.7;ctx.beginPath();ctx.moveTo(0,-12);ctx.lineTo(0,-2);ctx.stroke();
  // red hinomaru on both wings
  for(const x of[-(bomber?27:15),bomber?27:15]){ctx.fillStyle='#e4e0d1';ctx.beginPath();ctx.arc(x,-5,2.8,0,7);ctx.fill();ctx.fillStyle='#b8322e';ctx.beginPath();ctx.arc(x,-5,1.9,0,7);ctx.fill()}
  if(torpedo){ctx.fillStyle='#42483e';ctx.fillRect(-1.3,1,2.6,13);ctx.fillStyle='#9ca08e';ctx.fillRect(-2,12,4,2)}
  if(bomber){for(const x of[-16,16]){ctx.fillStyle='#515b4c';ctx.beginPath();ctx.ellipse(x,-1,4,7,0,0,7);ctx.fill();ctx.save();ctx.translate(x,6);ctx.rotate((e.t||0)*12);ctx.strokeStyle='rgba(28,34,30,.8)';ctx.lineWidth=1;ctx.beginPath();ctx.moveTo(-4,0);ctx.lineTo(4,0);ctx.moveTo(0,-4);ctx.lineTo(0,4);ctx.stroke();ctx.restore()}}
  // propeller blur and hub at the nose
  ctx.save();ctx.translate(0,25);ctx.rotate((e.rot||e.t||0)*16);ctx.fillStyle='rgba(28,34,30,.8)';ctx.fillRect(-.9,-8,1.8,16);ctx.fillRect(-8,-.9,16,1.8);ctx.fillStyle='#c8c8b8';ctx.beginPath();ctx.arc(0,0,1.6,0,7);ctx.fill();ctx.restore();
  if(e.mhp>8){ctx.fillStyle='rgba(0,0,0,.5)';ctx.fillRect(-15,-32,30,3);ctx.fillStyle='#e0b84c';ctx.fillRect(-15,-32,30*e.hp/e.mhp,3)}
  ctx.restore();
}
function drawJet2D(e){drawPacificAircraft2D(e,'fighter')}
function drawDart2D(e){
  if(e.st==='lock'&&Math.floor(e.t*14)%2){ctx.strokeStyle='rgba(230,210,160,.45)';ctx.lineWidth=1;ctx.setLineDash([6,6]);ctx.beginPath();ctx.moveTo(e.x,e.y+16);ctx.lineTo(e.x,H);ctx.stroke();ctx.setLineDash([])}
  drawPacificAircraft2D(e,'torpedo');
}
function drawFighter2D(e){drawPacificAircraft2D(e,'fighter')}
function drawBomber2D(e){drawPacificAircraft2D(e,'bomber')}
function drawHeli2D(e){
  // Ricognitore/idrovolante giapponese: silhouette top-down, elica anteriore e galleggianti.
  const f=e.flash>0;
  ctx.save();ctx.translate(e.x,e.y);
  ctx.fillStyle='rgba(4,18,24,.22)';ctx.beginPath();ctx.ellipse(2,7,17,28,0,0,7);ctx.fill();
  const wing=ctx.createLinearGradient(-22,0,22,0);wing.addColorStop(0,f?'#fff':'#3e4c3b');wing.addColorStop(.5,f?'#fff':'#879078');wing.addColorStop(1,f?'#fff':'#3e4c3b');
  ctx.fillStyle=wing;ctx.beginPath();ctx.moveTo(-4,-5);ctx.lineTo(-21,3);ctx.lineTo(-22,8);ctx.lineTo(-7,7);ctx.lineTo(-5,12);ctx.lineTo(5,12);ctx.lineTo(7,7);ctx.lineTo(22,8);ctx.lineTo(21,3);ctx.lineTo(4,-5);ctx.closePath();ctx.fill();
  ctx.strokeStyle='rgba(24,34,29,.8)';ctx.lineWidth=1;ctx.stroke();
  ctx.fillStyle=f?'#fff':'#68745a';ctx.beginPath();ctx.moveTo(-3,-16);ctx.lineTo(3,-16);ctx.lineTo(5,16);ctx.lineTo(2,22);ctx.lineTo(-2,22);ctx.lineTo(-5,16);ctx.closePath();ctx.fill();ctx.stroke();
  ctx.fillStyle=f?'#fff':'#273b45';ctx.beginPath();ctx.ellipse(0,-5,2.8,6.2,0,0,7);ctx.fill();
  ctx.fillStyle='rgba(220,232,224,.8)';ctx.fillRect(-2,1,4,5);
  for(const x of[-13,13]){ctx.fillStyle='#e2e0d4';ctx.beginPath();ctx.arc(x,5,2.4,0,7);ctx.fill();ctx.fillStyle='#b8322e';ctx.beginPath();ctx.arc(x,5,1.35,0,7);ctx.fill();
    ctx.strokeStyle='#414a43';ctx.lineWidth=1.6;ctx.beginPath();ctx.moveTo(x,8);ctx.lineTo(x,18);ctx.stroke()}
  // Elica: due pale in movimento, non rotore di elicottero.
  ctx.save();ctx.translate(0,22);ctx.rotate((e.rot||0)*2.8);ctx.fillStyle='rgba(35,42,38,.78)';ctx.fillRect(-.9,-8,1.8,16);ctx.fillRect(-8,-.9,16,1.8);ctx.fillStyle='#c9c8b8';ctx.beginPath();ctx.arc(0,0,1.7,0,7);ctx.fill();ctx.restore();
  if(e.mhp>8){ctx.fillStyle='rgba(0,0,0,.5)';ctx.fillRect(-14,-29,28,3);ctx.fillStyle='#e0b84c';ctx.fillRect(-14,-29,28*e.hp/e.mhp,3)}
  ctx.restore();
}

// --- enemy ground ---
function drawTank(e){
  const f=e.flash>0,s=e.heavy?1.25:1,body=e.heavy?'#4f5a35':'#6c7a3e',top=e.heavy?'#66734a':'#8a9a52';
  ctx.save();ctx.translate(e.x,e.y);ctx.scale(s,s);ctx.rotate(e.dir+Math.PI/2);
  ctx.fillStyle='rgba(0,0,0,.3)';rr(-10,-11,24,27,4);ctx.fill();
  ctx.fillStyle='#2b301f';rr(-12.5,-13.5,6.5,27,2.5);ctx.fill();rr(6,-13.5,6.5,27,2.5);ctx.fill();
  ctx.fillStyle='rgba(255,255,255,.12)';for(let i=-12;i<13;i+=3.2){ctx.fillRect(-12.5,i,6.5,1);ctx.fillRect(6,i,6.5,1)}
  const g=ctx.createLinearGradient(-7,0,7,0);g.addColorStop(0,f?'#fff':shade(body,.8));g.addColorStop(.5,f?'#fff':shade(body,1.15));g.addColorStop(1,f?'#fff':shade(body,.8));
  ctx.fillStyle=g;rr(-7.5,-12,15,24,2.5);ctx.fill();ctx.strokeStyle='rgba(0,0,0,.3)';ctx.lineWidth=.6;ctx.stroke();
  ctx.fillStyle='rgba(0,0,0,.18)';ctx.fillRect(-5,8,10,1.4);ctx.fillRect(-5,10.5,10,1.4);
  ctx.restore();
  ctx.save();ctx.translate(e.x,e.y);ctx.scale(s,s);ctx.rotate(e.ang);
  ctx.fillStyle='#2b301f';ctx.fillRect(3,-1.7,16,3.4);ctx.fillRect(17,-2.6,3.5,5.2);
  if(e.heavy){ctx.fillRect(3,-4.6,13,2.2)}
  const tg=ctx.createRadialGradient(-2,-2,1,0,0,7.5);tg.addColorStop(0,f?'#fff':shade(top,1.2));tg.addColorStop(1,f?'#fff':shade(top,.8));
  ctx.fillStyle=tg;ctx.beginPath();ctx.ellipse(0,0,7.5,6.5,0,0,7);ctx.fill();ctx.strokeStyle='rgba(0,0,0,.35)';ctx.lineWidth=.6;ctx.stroke();
  ctx.fillStyle=shade(top,.7);ctx.beginPath();ctx.arc(-2,-1.5,2.2,0,7);ctx.fill();
  ctx.restore();
  if(e.heavy){ctx.fillStyle='rgba(0,0,0,.5)';ctx.fillRect(e.x-12,e.y-22,24,2.5);ctx.fillStyle='#ff7a3d';ctx.fillRect(e.x-12,e.y-22,24*e.hp/e.mhp,2.5)}
}
function drawTurret(e){
  const f=e.flash>0;ctx.save();ctx.translate(e.x,e.y);
  ctx.fillStyle='rgba(0,0,0,.25)';ctx.beginPath();ctx.ellipse(2,3,14,13,0,0,7);ctx.fill();
  ctx.fillStyle=f?'#fff':'#9a967e';ctx.beginPath();ctx.arc(0,0,12,0,7);ctx.fill();ctx.strokeStyle='#555d4d';ctx.lineWidth=1;ctx.stroke();
  ctx.fillStyle=f?'#fff':'#687052';ctx.beginPath();ctx.arc(0,0,7.5,0,7);ctx.fill();
  ctx.rotate(e.ang);ctx.fillStyle='#28312d';ctx.fillRect(2,-3.3,17,2);ctx.fillRect(2,1.3,17,2);
  ctx.fillStyle='#b9b8a8';ctx.fillRect(16,-3.3,3,2);ctx.fillRect(16,1.3,3,2);
  ctx.restore();
}
function drawGround2D(e){
  if(e.k==='rail'){
    ctx.save();ctx.translate(e.x,e.y);ctx.rotate(e.dir);
    ctx.fillStyle='rgba(0,0,0,.22)';ctx.fillRect(-15,-6,30,12);
    if(e.car==='loco'){
      ctx.fillStyle=e.flash>0?'#fff':'#414a49';rr(-13,-5,25,10,2);ctx.fill();
      ctx.fillStyle='#66716a';rr(-7,-4,12,8,2);ctx.fill();
      ctx.fillStyle='#252d2d';ctx.beginPath();ctx.arc(9,0,3.8,0,7);ctx.fill();
      ctx.fillStyle='#343b3c';ctx.fillRect(-11,-7,4,14);
      ctx.fillStyle='#b7b9ac';ctx.fillRect(10,-1,4,2);
    }else{
      ctx.fillStyle=e.flash>0?'#fff':'#687263';rr(-14,-5,28,10,1.5);ctx.fill();
      ctx.strokeStyle='rgba(25,32,28,.55)';ctx.lineWidth=.8;for(let x=-10;x<12;x+=4){ctx.beginPath();ctx.moveTo(x,-4.5);ctx.lineTo(x,4.5);ctx.stroke()}
      ctx.fillStyle='#313938';ctx.fillRect(-15,-6,2,12);ctx.fillRect(13,-6,2,12);
    }
    ctx.restore();return;
  }
  if(e.k==='tank')return drawTank(e);
  if(e.k==='turret')return drawTurret(e);
  const f=e.flash>0;
  ctx.save();ctx.translate(e.x,e.y);
  if(e.k==='truck'){
    ctx.rotate(e.dir);ctx.fillStyle='rgba(0,0,0,.3)';rr(-8,-5,20,11,2);ctx.fill();
    ctx.fillStyle=f?'#fff':'#687052';rr(-10,-5,13,10,1.5);ctx.fill();
    ctx.fillStyle=f?'#fff':'#8c8a6c';rr(3,-4.5,9,9,1.5);ctx.fill();
    ctx.strokeStyle='rgba(0,0,0,.35)';ctx.lineWidth=.7;for(let x=-7;x<11;x+=4){ctx.beginPath();ctx.moveTo(x,-4);ctx.lineTo(x,4);ctx.stroke()}
    ctx.fillStyle='#303833';ctx.fillRect(-8,-6,3,12);ctx.fillRect(8,-6,3,12);
  }else if(e.k==='boat'){
    const d=e.vx>0?1:-1;
    ctx.strokeStyle='rgba(235,250,252,.6)';ctx.lineWidth=1.5;ctx.beginPath();ctx.moveTo(-d*12,0);ctx.lineTo(-d*42,-9);ctx.moveTo(-d*12,0);ctx.lineTo(-d*42,9);ctx.stroke();
    ctx.fillStyle='rgba(235,250,252,.35)';ctx.beginPath();ctx.ellipse(-d*17,0,8,3.5,0,0,7);ctx.fill();
    ctx.scale(d,1);
    ctx.fillStyle='rgba(0,0,0,.25)';ctx.beginPath();ctx.moveTo(20,0);ctx.lineTo(11,-6);ctx.lineTo(-15,-6);ctx.lineTo(-18,0);ctx.lineTo(-15,6);ctx.lineTo(11,6);ctx.closePath();ctx.fill();
    ctx.fillStyle=f?'#fff':'#66737a';ctx.beginPath();ctx.moveTo(19,0);ctx.lineTo(10,-5);ctx.lineTo(-15,-5);ctx.lineTo(-17,0);ctx.lineTo(-15,5);ctx.lineTo(10,5);ctx.closePath();ctx.fill();
    ctx.fillStyle=f?'#fff':'#8a918c';ctx.fillRect(-5,-3.5,10,7);ctx.fillStyle='#263a45';ctx.fillRect(-4,-2.5,5,5);
    ctx.fillStyle='#303a40';ctx.fillRect(7,-1,9,2);ctx.fillRect(9,-2.2,2,4.4);
    ctx.restore();ctx.save();ctx.translate(e.x+(e.vx>0?7:-7),e.y);ctx.rotate(e.ang);
    ctx.fillStyle='#303a40';ctx.fillRect(2,-1.1,10,2.2);ctx.fillStyle=f?'#fff':'#9aa4a0';ctx.beginPath();ctx.arc(0,0,3.2,0,7);ctx.fill();
  }
  ctx.restore();
}
// --- the stage boss ---
function drawBoss2D(b){
  // Fallback senza WebGL: silhouette di una corazzata del Pacifico, senza mostri o tecnologia sci-fi.
  const{x,y}=b,f=b.flash>0;
  ctx.save();ctx.translate(x,y);
  ctx.fillStyle='rgba(0,8,14,.28)';ctx.beginPath();ctx.ellipse(3,8,48,100,0,0,7);ctx.fill();
  ctx.fillStyle=f?'#fff':'#3e4c54';ctx.beginPath();ctx.moveTo(0,-94);ctx.lineTo(18,-64);ctx.lineTo(22,48);ctx.lineTo(14,79);ctx.lineTo(0,94);ctx.lineTo(-14,79);ctx.lineTo(-22,48);ctx.lineTo(-18,-64);ctx.closePath();ctx.fill();ctx.strokeStyle='#202b30';ctx.lineWidth=2;ctx.stroke();
  ctx.fillStyle=f?'#fff':'#77817e';ctx.beginPath();ctx.moveTo(0,-80);ctx.lineTo(14,-55);ctx.lineTo(17,48);ctx.lineTo(0,78);ctx.lineTo(-17,48);ctx.lineTo(-14,-55);ctx.closePath();ctx.fill();
  ctx.strokeStyle='rgba(35,45,43,.65)';ctx.lineWidth=1;for(const yy of[-42,-15,22,48]){ctx.beginPath();ctx.moveTo(-14,yy);ctx.lineTo(14,yy);ctx.stroke()}
  // ponte e fumaioli
  ctx.fillStyle=f?'#fff':'#4a5556';ctx.fillRect(-10,-13,20,31);ctx.fillStyle='#9aa49c';ctx.fillRect(-7,-11,14,9);ctx.fillStyle='#343d3d';ctx.fillRect(-4,22,8,12);
  for(const yy of[-2,9]){ctx.fillStyle='#303a3d';ctx.beginPath();ctx.arc(0,yy,4,0,7);ctx.fill()}
  // torrette principali e cannoni
  for(const yy of[-52,-18,42]){ctx.fillStyle='#303a3d';ctx.beginPath();ctx.arc(0,yy,9,0,7);ctx.fill();ctx.fillStyle=f?'#fff':'#818b87';ctx.beginPath();ctx.arc(0,yy,6.5,0,7);ctx.fill();
    ctx.fillStyle='#202a2d';ctx.fillRect(-2,yy-17,1.8,12);ctx.fillRect(1,yy-17,1.8,12)}
  for(const sx of[-1,1])for(const yy of[-30,28]){ctx.fillStyle='#303b3e';ctx.beginPath();ctx.arc(sx*14,yy,3.2,0,7);ctx.fill()}
  if(b.hp!==undefined&&b.mhp){ctx.fillStyle='rgba(0,0,0,.55)';ctx.fillRect(-30,-108,60,4);ctx.fillStyle='#e2bd73';ctx.fillRect(-30,-108,60*clamp(b.hp/b.mhp,0,1),4)}
  ctx.restore();
}

export { HAZE, MIST, drawBomber2D, drawBoss2D, drawDart2D, drawFighter2D, drawFlyby, drawGround2D, drawHaze, drawHeli2D, drawHero, drawJet2D, drawProp2D, drawTank, drawTurret, drawWeather, makeHaze, pnoise, updWeather };
