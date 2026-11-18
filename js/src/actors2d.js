// Aurora Squadron — Foschia, meteo, passaggi in volo e disegni 2D di riserva di giocatore, nemici e boss.
import { H, Q, W, clamp, ctx } from './core.js';
import { THM, WORLD, cvs, h2, shade } from './terrain.js';
import { DART, DELTA, JET, drawShadow, pathFrom, rr } from './sprites2d.js';
import { PILOTS } from './campaign.js';
import { SPR, dShadow, rollOf } from './models.js';
import { G } from './state.js';

const MIST={medieval:[242,234,212],jungle:[206,232,206],citadel:[120,96,150],alien:[206,176,232],moon:[214,216,224],volcano:[150,118,108],spring:[226,238,232],autumn:[244,230,206],gold:[250,236,208],red:[250,224,204],alpine:[232,240,250],ice:[238,246,255],tropic:[220,244,246],storm:[196,208,220],day:[228,228,234],dusk:[246,214,214],abyss:[126,104,156]};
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
  const pl=PILOTS[G.pilotKey],b=1-Math.abs(p.bank)*.24,tilt=p.bank*.06;
  if(SPR){const hs=rollOf(SPR.hero[G.pilotKey],p.bank*1.15),cr=Math.cos(clamp(p.bank*1.15,-1,1)*.78);
    dShadow(hs,p.x,p.y,tilt,1,1);
    ctx.save();ctx.translate(p.x,p.y);ctx.rotate(tilt);ctx.save();ctx.scale(cr,1);
    ctx.globalCompositeOperation='lighter';
    for(const[nx,ny]of pl.nozzles){const fl=7+Math.random()*7,gr=ctx.createRadialGradient(nx,ny+2,0,nx,ny+2,11);gr.addColorStop(0,pl.bolt[1]);gr.addColorStop(1,'rgba(0,0,0,0)');
      ctx.fillStyle=gr;ctx.globalAlpha=.75;ctx.beginPath();ctx.arc(nx,ny+2,11,0,7);ctx.fill();ctx.globalAlpha=1;
      ctx.fillStyle=pl.bolt[0];ctx.beginPath();ctx.moveTo(nx-1.8,ny);ctx.lineTo(nx+1.8,ny);ctx.lineTo(nx,ny+fl);ctx.closePath();ctx.fill()}
    ctx.globalCompositeOperation='source-over';ctx.restore();
    ctx.globalAlpha=.45;ctx.drawImage(hs.edge,-26,-26,52,52);ctx.globalAlpha=1;ctx.drawImage(hs.dark,-26,-26,52,52);ctx.drawImage(hs.c,-26,-26,52,52);
    ctx.restore();return;
  }
  ctx.save();ctx.translate(p.x,p.y);ctx.rotate(tilt);ctx.scale(b,1);ctx.fillStyle=pl.accent;pathFrom(JET,1);ctx.fill();ctx.strokeStyle='#111';ctx.lineWidth=1;ctx.stroke();ctx.restore();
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
function drawJet2D(e){
  drawShadow(JET,e.x,e.y,.85,Math.PI);
  ctx.save();ctx.translate(e.x,e.y);ctx.rotate(Math.PI);
  const g=ctx.createLinearGradient(-14,0,14,0);g.addColorStop(0,'#7f241d');g.addColorStop(.5,'#e65a4a');g.addColorStop(1,'#7f241d');
  ctx.fillStyle=e.flash>0?'#fff':g;pathFrom(JET,.85);ctx.fill();ctx.strokeStyle='rgba(12,14,20,.8)';ctx.lineWidth=1.1;ctx.stroke();
  ctx.fillStyle='rgba(255,240,220,.85)';ctx.fillRect(-11,3,3,2);ctx.fillRect(8,3,3,2);
  ctx.fillStyle='#2a1210';ctx.beginPath();ctx.ellipse(0,-7,1.8,3.6,0,0,7);ctx.fill();ctx.restore();
}
function drawDart2D(e){
  if(e.st==='lock'&&Math.floor(e.t*14)%2){ctx.strokeStyle='rgba(255,60,60,.55)';ctx.lineWidth=1.2;ctx.setLineDash([6,6]);ctx.beginPath();ctx.moveTo(e.x,e.y+16);ctx.lineTo(e.x,H);ctx.stroke();ctx.setLineDash([])}
  drawShadow(DART,e.x,e.y,1,Math.PI);
  ctx.save();ctx.translate(e.x,e.y);ctx.rotate(Math.PI);
  const g=ctx.createLinearGradient(-10,0,10,0);g.addColorStop(0,'#9b3d00');g.addColorStop(.5,'#ff9a2e');g.addColorStop(1,'#9b3d00');
  ctx.fillStyle=e.flash>0?'#fff':g;pathFrom(DART,1);ctx.fill();ctx.strokeStyle='rgba(12,14,20,.8)';ctx.lineWidth=1.1;ctx.stroke();
  ctx.fillStyle='#1d1d22';ctx.fillRect(-7,6,4,2);ctx.fillRect(3,6,4,2);ctx.beginPath();ctx.ellipse(0,-5,1.6,3.2,0,0,7);ctx.fill();
  if(e.st==='dive'){ctx.globalCompositeOperation='lighter';ctx.fillStyle='rgba(255,170,60,.8)';ctx.beginPath();ctx.moveTo(-2,11);ctx.lineTo(2,11);ctx.lineTo(0,20+Math.random()*8);ctx.fill()}
  ctx.restore();
}
function drawFighter2D(e){
  drawShadow(DELTA,e.x,e.y,1.15,Math.PI);
  ctx.save();ctx.translate(e.x,e.y);ctx.rotate(Math.PI);
  const g=ctx.createLinearGradient(-20,0,20,0);g.addColorStop(0,'#3c1e52');g.addColorStop(.5,'#9a5cc6');g.addColorStop(1,'#3c1e52');
  ctx.fillStyle=e.flash>0?'#fff':g;pathFrom(DELTA,1.15);ctx.fill();ctx.strokeStyle='rgba(20,5,30,.6)';ctx.lineWidth=.8;ctx.stroke();
  ctx.fillStyle='#ffcf5a';ctx.fillRect(-17,10,4,2);ctx.fillRect(13,10,4,2);
  ctx.fillStyle='#1a0d24';ctx.beginPath();ctx.ellipse(0,-8,2.2,4.4,0,0,7);ctx.fill();ctx.restore();
}
function drawBomber2D(e){
  const f=e.flash>0;
  ctx.save();ctx.translate(e.x+18,e.y+28);ctx.fillStyle='rgba(5,15,10,.26)';ctx.fillRect(-34,-5,68,9);ctx.beginPath();ctx.ellipse(0,0,6,24,0,0,7);ctx.fill();ctx.restore();
  ctx.save();ctx.translate(e.x,e.y);
  ctx.fillStyle=f?'#fff':'#5f6a50';ctx.beginPath();ctx.moveTo(-36,-2);ctx.lineTo(36,-2);ctx.lineTo(32,6);ctx.lineTo(-32,6);ctx.closePath();ctx.fill();
  ctx.fillStyle=f?'#fff':'#4a5340';ctx.fillRect(-13,-20,26,6);
  const g=ctx.createLinearGradient(-7,0,7,0);g.addColorStop(0,'#4a5340');g.addColorStop(.5,'#8e9b7a');g.addColorStop(1,'#4a5340');
  ctx.fillStyle=f?'#fff':g;ctx.beginPath();ctx.ellipse(0,0,6.5,25,0,0,7);ctx.fill();ctx.strokeStyle='rgba(12,14,20,.8)';ctx.lineWidth=1.1;ctx.stroke();
  ctx.fillStyle='#2d3327';for(const ex of[-24,-13,13,24]){ctx.beginPath();ctx.ellipse(ex,4,3.2,6,0,0,7);ctx.fill()}
  ctx.fillStyle='rgba(200,220,255,.5)';for(const ex of[-24,-13,13,24]){ctx.beginPath();ctx.arc(ex,10.5,3.6,0,7);ctx.fill()}
  ctx.fillStyle='#1d2a33';ctx.beginPath();ctx.ellipse(0,18,3,4,0,0,7);ctx.fill();
  ctx.fillStyle='#c8473b';ctx.beginPath();ctx.arc(-26,1,2.2,0,7);ctx.arc(26,1,2.2,0,7);ctx.fill();
  ctx.fillStyle='rgba(0,0,0,.5)';ctx.fillRect(-20,-30,40,3);ctx.fillStyle='#ff7a3d';ctx.fillRect(-20,-30,40*e.hp/e.mhp,3);
  ctx.restore();
}
function drawHeli2D(e){
  const f=e.flash>0,hv=e.heavy,body=hv?'#4b5240':'#5f7040',dark=hv?'#353a2c':'#45522e';
  ctx.save();ctx.translate(e.x+20,e.y+32);ctx.fillStyle='rgba(5,15,10,.24)';ctx.beginPath();ctx.ellipse(0,0,7,12,0,0,7);ctx.fill();ctx.fillRect(-1.5,-28,3,18);
  ctx.globalAlpha=.35;ctx.beginPath();ctx.arc(0,0,22,0,7);ctx.fill();ctx.restore();
  ctx.save();ctx.translate(e.x,e.y);
  ctx.fillStyle=f?'#fff':dark;ctx.fillRect(-1.8,-28,3.6,20);rr(-6,-31,12,4,1.5);ctx.fill();
  ctx.save();ctx.translate(4.5,-28);ctx.rotate(e.rot*1.3);ctx.strokeStyle='rgba(30,30,30,.7)';ctx.lineWidth=1.2;ctx.beginPath();ctx.moveTo(-4,0);ctx.lineTo(4,0);ctx.stroke();ctx.restore();
  ctx.fillStyle=dark;ctx.fillRect(-12,-2,24,3.5);
  ctx.fillStyle='#d9d4c4';ctx.fillRect(-13,-3,3,6);ctx.fillRect(10,-3,3,6);ctx.fillStyle='#c8473b';ctx.fillRect(-13,2.5,3,1.2);ctx.fillRect(10,2.5,3,1.2);
  const g=ctx.createLinearGradient(-7,0,7,0);g.addColorStop(0,f?'#fff':dark);g.addColorStop(.5,f?'#fff':shade(body,1.25));g.addColorStop(1,f?'#fff':dark);
  ctx.fillStyle=g;ctx.beginPath();ctx.ellipse(0,0,7.5,13,0,0,7);ctx.fill();ctx.strokeStyle='rgba(12,14,20,.8)';ctx.lineWidth=1.1;ctx.stroke();
  ctx.fillStyle='#86c4df';ctx.beginPath();ctx.ellipse(0,7.5,4.8,4.2,0,0,7);ctx.fill();
  ctx.fillStyle='rgba(255,255,255,.7)';ctx.beginPath();ctx.ellipse(-1.6,6.2,1.3,1.8,.4,0,7);ctx.fill();
  if(hv){ctx.fillStyle='#2b2f24';ctx.beginPath();ctx.arc(0,-10,3,0,7);ctx.fill()}
  ctx.fillStyle='rgba(30,30,30,.16)';ctx.beginPath();ctx.arc(0,-1,24,0,7);ctx.fill();
  ctx.strokeStyle='rgba(25,25,25,.75)';ctx.lineWidth=2;ctx.lineCap='round';
  for(let i=0;i<(hv?3:2);i++){const a=e.rot+i*Math.PI/(hv?1.5:1);ctx.beginPath();ctx.moveTo(Math.cos(a)*-24,-1+Math.sin(a)*-24);ctx.lineTo(Math.cos(a)*24,-1+Math.sin(a)*24);ctx.stroke()}
  ctx.fillStyle='#222';ctx.beginPath();ctx.arc(0,-1,2.4,0,7);ctx.fill();
  if(e.mhp>8){ctx.fillStyle='rgba(0,0,0,.5)';ctx.fillRect(-14,-38,28,3);ctx.fillStyle='#ff7a3d';ctx.fillRect(-14,-38,28*e.hp/e.mhp,3)}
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
  const hex=(r,ox=0,oy=0)=>{ctx.beginPath();for(let i=0;i<6;i++){const a=i/6*6.283+Math.PI/6;ctx.lineTo(ox+Math.cos(a)*r,oy+Math.sin(a)*r)}ctx.closePath()};
  ctx.fillStyle='rgba(0,0,0,.3)';hex(14,3,4);ctx.fill();
  const g=ctx.createLinearGradient(-12,-12,12,12);g.addColorStop(0,'#c9c5ba');g.addColorStop(1,'#8b877d');
  ctx.fillStyle=f?'#fff':g;hex(13.5);ctx.fill();ctx.strokeStyle='#5f5c55';ctx.lineWidth=1;ctx.stroke();
  ctx.fillStyle='#77746b';ctx.beginPath();ctx.arc(0,0,8,0,7);ctx.fill();
  ctx.rotate(e.ang);
  ctx.fillStyle='#26282c';ctx.fillRect(4,-3.8,15,2.3);ctx.fillRect(4,1.5,15,2.3);
  ctx.fillStyle=f?'#fff':'#5d6b47';rr(-6,-6,12,12,3);ctx.fill();ctx.fillStyle='rgba(255,255,255,.2)';rr(-6,-6,12,3,2);ctx.fill();
  ctx.fillStyle='#c8473b';ctx.beginPath();ctx.arc(-2,0,1.6,0,7);ctx.fill();
  ctx.restore();
}
function drawGround2D(e){
  if(e.k==='rail'){ctx.save();ctx.translate(e.x,e.y);ctx.rotate(e.dir);ctx.fillStyle=e.flash>0?'#fff':e.car==='loco'?'#2a2e36':'#8e2a24';ctx.fillRect(-11,-5,22,10);ctx.restore();return}
  if(e.k==='tank')return drawTank(e);
  if(e.k==='turret')return drawTurret(e);
  const f=e.flash>0;
  ctx.save();ctx.translate(e.x,e.y);
  if(e.k==='truck'){
    ctx.rotate(e.dir);
    ctx.fillStyle='rgba(0,0,0,.3)';rr(-7,-3.5,19,11,2);ctx.fill();
    ctx.fillStyle=f?'#fff':'#55603a';rr(-9.5,-5,13.5,10,1.5);ctx.fill();
    ctx.strokeStyle='rgba(0,0,0,.25)';ctx.lineWidth=.6;for(let i=-7;i<4;i+=3){ctx.beginPath();ctx.moveTo(i,-5);ctx.lineTo(i,5);ctx.stroke()}
    ctx.fillStyle=f?'#fff':'#7b8752';rr(5,-4.5,6.5,9,1.8);ctx.fill();
    ctx.fillStyle='#9fd0e6';ctx.fillRect(9.8,-3.4,1.6,6.8);
  }else if(e.k==='boat'){
    const d=e.vx>0?1:-1;
    ctx.strokeStyle='rgba(235,250,252,.6)';ctx.lineWidth=1.4;ctx.beginPath();
    ctx.moveTo(-d*12,0);ctx.lineTo(-d*40,-10);ctx.moveTo(-d*12,0);ctx.lineTo(-d*40,10);ctx.stroke();
    ctx.fillStyle='rgba(235,250,252,.35)';ctx.beginPath();ctx.ellipse(-d*16,0,8,4,0,0,7);ctx.fill();
    ctx.scale(d,1);
    ctx.fillStyle='rgba(0,0,0,.25)';ctx.beginPath();ctx.moveTo(18,3);ctx.lineTo(8,-4);ctx.lineTo(-14,-4);ctx.lineTo(-14,9);ctx.lineTo(8,9);ctx.fill();
    ctx.fillStyle=f?'#fff':'#7b858e';ctx.beginPath();ctx.moveTo(17,0);ctx.lineTo(7,-6);ctx.lineTo(-15,-6);ctx.lineTo(-15,6);ctx.lineTo(7,6);ctx.closePath();ctx.fill();
    ctx.fillStyle='#5b646c';ctx.fillRect(-10,-3.5,10,7);ctx.fillStyle='#c8d0d6';ctx.fillRect(-9,-2.5,4,5);
    ctx.restore();ctx.save();ctx.translate(e.x+(e.vx>0?6:-6),e.y);ctx.rotate(e.ang);
    ctx.fillStyle='#3c444a';ctx.fillRect(2,-1.2,10,2.4);ctx.fillStyle=f?'#fff':'#9aa4ac';ctx.beginPath();ctx.arc(0,0,4,0,7);ctx.fill();
  }
  ctx.restore();
}

// --- the stage boss ---
function drawBoss2D(b){
  const {x,y,t}=b,rage=b.hp<b.mhp*.3;
  ctx.save();ctx.translate(x+34,y+70);ctx.fillStyle='rgba(5,15,10,.22)';ctx.beginPath();ctx.ellipse(0,0,110,48,0,0,7);ctx.fill();ctx.restore();
  for(let i=0;i<6;i++){const bx=x+(i-2.5)*15,by=y+28;
    for(let k=11;k>=0;k--){const px=bx+Math.sin(t*2.2+i*1.3+k*.45)*k*1.6+(i-2.5)*k*1.2,py=by+k*7.5,r=8-k*.5;
      ctx.fillStyle=k%2?b.tent:shade(b.tent,1.25);ctx.beginPath();ctx.arc(px,py,r,0,7);ctx.fill();
      if(k%3===1){ctx.fillStyle='#e9a6c8';ctx.beginPath();ctx.arc(px,py+r*.3,r*.35,0,7);ctx.fill()}}}
  for(const pd of b.pods){ctx.strokeStyle='#2f3e48';ctx.lineWidth=12;ctx.lineCap='round';ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(x+pd.ox,y+pd.oy);ctx.stroke();
    ctx.strokeStyle='#4d6372';ctx.lineWidth=5;ctx.stroke()}
  for(const pd of b.pods){const px=x+pd.ox,py=y+pd.oy;ctx.save();ctx.translate(px,py);
    if(pd.alive){ctx.save();ctx.rotate(pd.ang);ctx.fillStyle='#1e272e';ctx.fillRect(6,-4,22,8);ctx.fillStyle='#ff4d6d';ctx.fillRect(25,-3,4,6);ctx.restore();
      const g=ctx.createRadialGradient(-6,-6,2,0,0,21);g.addColorStop(0,pd.flash>0?'#fff':'#8fa4b3');g.addColorStop(1,pd.flash>0?'#fff':'#34444f');
      ctx.fillStyle=g;ctx.beginPath();ctx.arc(0,0,20,0,7);ctx.fill();ctx.strokeStyle='#1a232a';ctx.lineWidth=2;ctx.stroke();
      ctx.fillStyle='#ff4d6d';ctx.globalAlpha=.6+.4*Math.sin(t*6+pd.ox);ctx.beginPath();ctx.arc(0,0,6,0,7);ctx.fill();ctx.globalAlpha=1;
      ctx.fillStyle='rgba(0,0,0,.6)';ctx.fillRect(-16,-28,32,3);ctx.fillStyle='#ff9f43';ctx.fillRect(-16,-28,32*pd.hp/pd.mhp,3);}
    else{ctx.fillStyle='#232a2f';ctx.beginPath();ctx.arc(0,0,15,0,7);ctx.fill();ctx.fillStyle='#ff7a3d';ctx.globalAlpha=.5+.5*Math.sin(t*12);ctx.beginPath();ctx.arc(3,-2,4,0,7);ctx.fill();ctx.globalAlpha=1}
    ctx.restore()}
  let g=ctx.createRadialGradient(x-14,y-16,6,x,y,46);g.addColorStop(0,b.flash>0?'#fff':rage?'#c08080':'#9fb3c0');g.addColorStop(1,b.flash>0?'#ffd0d0':rage?'#4a2222':'#2b3a44');
  ctx.fillStyle=g;ctx.beginPath();ctx.arc(x,y,44,0,7);ctx.fill();ctx.strokeStyle='#151d22';ctx.lineWidth=3;ctx.stroke();
  ctx.strokeStyle='rgba(0,0,0,.3)';ctx.lineWidth=1.5;for(let i=0;i<8;i++){const a=i/8*6.283+t*.2;ctx.beginPath();ctx.moveTo(x+Math.cos(a)*26,y+Math.sin(a)*26);ctx.lineTo(x+Math.cos(a)*43,y+Math.sin(a)*43);ctx.stroke()}
  ctx.fillStyle='#d6dde2';for(let i=0;i<16;i++){const a=i/16*6.283;ctx.beginPath();ctx.arc(x+Math.cos(a)*38,y+Math.sin(a)*38,1.4,0,7);ctx.fill()}
  ctx.save();ctx.globalCompositeOperation='lighter';for(const sx of[-30,30]){const gg=ctx.createRadialGradient(x+sx,y-30,0,x+sx,y-30,16);gg.addColorStop(0,'rgba(120,220,255,.8)');gg.addColorStop(1,'rgba(120,220,255,0)');ctx.fillStyle=gg;ctx.beginPath();ctx.arc(x+sx,y-30,16,0,7);ctx.fill()}ctx.restore();
  const eo=b.eye;ctx.save();ctx.beginPath();ctx.arc(x,y,24,0,7);ctx.fillStyle='#10161a';ctx.fill();ctx.clip();
  if(eo>.02){ctx.fillStyle='#f4efe6';ctx.beginPath();ctx.ellipse(x,y,22,20*eo,0,0,7);ctx.fill();
    const a=Math.atan2(G.p.y-y,G.p.x-x),ix=x+Math.cos(a)*7,iy=y+Math.sin(a)*7*eo;
    ctx.fillStyle=rage?'#ff2d2d':'#e0344f';ctx.beginPath();ctx.arc(ix,iy,10,0,7);ctx.fill();
    ctx.fillStyle='#120408';ctx.beginPath();ctx.ellipse(ix,iy,3.2,8,0,0,7);ctx.fill();
    ctx.fillStyle='rgba(255,255,255,.85)';ctx.beginPath();ctx.arc(ix-3.5,iy-4,2.2,0,7);ctx.fill()}
  ctx.fillStyle='#4a5e6b';ctx.fillRect(x-26,y-26,52,26*(1-eo));ctx.fillRect(x-26,y+26*eo,52,26);
  ctx.restore();
  ctx.strokeStyle='#151d22';ctx.lineWidth=3;ctx.beginPath();ctx.arc(x,y,24,0,7);ctx.stroke();
  if(b.phase!=='enter'&&b.phase!=='dying'){ctx.strokeStyle=`rgba(255,77,109,${.35+.25*Math.sin(t*5)})`;ctx.lineWidth=2;ctx.setLineDash([4,4]);ctx.beginPath();ctx.arc(x,y,30,0,7);ctx.stroke();ctx.setLineDash([])}
}

export { HAZE, MIST, drawBomber2D, drawBoss2D, drawDart2D, drawFighter2D, drawFlyby, drawGround2D, drawHaze, drawHeli2D, drawHero, drawJet2D, drawProp2D, drawTank, drawTurret, drawWeather, makeHaze, pnoise, updWeather };
