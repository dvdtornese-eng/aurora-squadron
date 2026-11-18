// Aurora Squadron — Disegno di nemici e mezzi con gli sprite 3D, bagliori, barre della vita e proiettili.
import { FPAL, H, clamp, ctx } from './core.js';
import { PILOTS } from './campaign.js';
import { SPR, dShadow, dSpr, ebank, rollOf } from './models.js';
import { drawBomber2D, drawDart2D, drawFighter2D, drawGround2D, drawHeli2D, drawJet2D, drawProp2D } from './actors2d.js';

function drawProp(e){if(!SPR)return drawProp2D(e);const s=rollOf(SPR.drone[Math.max(0,FPAL.indexOf(e.pal))],ebank(e)),r=e.ang+Math.PI/2;dShadow(s,e.x,e.y,r,.8,1.3);dSpr(s,e.x,e.y,r,1,e.flash,1.3)}
function drawJet(e){if(!SPR)return drawJet2D(e);const r=(e.hd??Math.PI/2)+Math.PI/2,s=rollOf(SPR.jet,ebank(e));dShadow(s,e.x,e.y,r,1,1.12);dSpr(s,e.x,e.y,r,1,e.flash,1.12);engineGlow(e.x-Math.cos(r-Math.PI/2)*16,e.y-Math.sin(r-Math.PI/2)*16,'#ff5a48',.8)}
function drawDart(e){if(!SPR)return drawDart2D(e);
  if(e.st==='lock'&&Math.floor(e.t*14)%2){ctx.strokeStyle='rgba(255,60,60,.6)';ctx.lineWidth=1.4;ctx.setLineDash([6,6]);ctx.beginPath();ctx.moveTo(e.x,e.y+16);ctx.lineTo(e.x,H);ctx.stroke();ctx.setLineDash([])}
  const r=(e.hd??Math.PI/2)+Math.PI/2,s=rollOf(SPR.dart,ebank(e));dShadow(s,e.x,e.y,r,1,1.12);dSpr(s,e.x,e.y,r,1,e.flash,1.12);engineGlow(e.x-Math.cos(r-Math.PI/2)*13,e.y-Math.sin(r-Math.PI/2)*13,'#ffa040',1.2)}
function drawFighter(e){if(!SPR)return drawFighter2D(e);const r=(e.hd??Math.PI/2)+Math.PI/2,s=rollOf(SPR.fighter,ebank(e));dShadow(s,e.x,e.y,r);dSpr(s,e.x,e.y,r,1,e.flash);engineGlow(e.x-Math.cos(r-Math.PI/2)*14,e.y-Math.sin(r-Math.PI/2)*14,'#b070ff',.9)}
function drawBomber(e){if(!SPR)return drawBomber2D(e);const r=(e.hd??Math.PI/2)+Math.PI/2,s=rollOf(SPR.bomber,ebank(e));dShadow(s,e.x,e.y,r,1.1);dSpr(s,e.x,e.y,r,1,e.flash);hpBar(e.x,e.y-34,44,e.hp/e.mhp)}
function drawHeli(e){if(!SPR)return drawHeli2D(e);const s=rollOf(e.heavy?SPR.heliH:SPR.heli,-clamp((e.vx||0)/55,-1,1)),sc=e.heavy?1.25:1.1;
  dShadow(s,e.x,e.y,Math.PI,.9,sc);dSpr(s,e.x,e.y,Math.PI,1,e.flash,sc);
  ctx.save();ctx.translate(e.x,e.y+2*sc);ctx.fillStyle='rgba(20,24,28,.22)';ctx.beginPath();ctx.arc(0,0,23*sc,0,7);ctx.fill();
  ctx.strokeStyle='rgba(18,20,24,.85)';ctx.lineWidth=2.2;ctx.lineCap='round';for(let i=0;i<(e.heavy?3:2);i++){const a=e.rot+i*Math.PI/(e.heavy?1.5:1);ctx.beginPath();ctx.moveTo(-Math.cos(a)*24*sc,-Math.sin(a)*24*sc);ctx.lineTo(Math.cos(a)*24*sc,Math.sin(a)*24*sc);ctx.stroke()}
  ctx.fillStyle='#16181c';ctx.beginPath();ctx.arc(0,0,2.6,0,7);ctx.fill();ctx.restore();
  if(e.mhp>8)hpBar(e.x,e.y-34,30,e.hp/e.mhp)}
const HALO=[[1,0],[-1,0],[0,1],[0,-1],[.7,.7],[-.7,.7],[.7,-.7],[-.7,-.7]];
function dSprG(s,x,y,rot,flash,sc,light,noHalo){if(!s)return;ctx.save();ctx.translate(x,y);if(rot)ctx.rotate(rot);ctx.scale(sc,sc);const w=s.w;
  if(!noHalo){const img=light?s.softW:s.soft;if(img){ctx.globalAlpha=light?.55:.7;ctx.drawImage(img,-w/2,-w/2,w,w);ctx.globalAlpha=1}}
  ctx.drawImage(s.c,-w/2,-w/2,w,w);
  if(flash>0){ctx.globalAlpha=.85;ctx.drawImage(s.white,-w/2,-w/2,w,w)}ctx.restore()}
function drawGround(e){
  if(!SPR)return drawGround2D(e);
  {const S=e.alt&&SPR.alt?SPR.alt:SPR,L=!!e.light;
  if(e.k==='rail'){const sp=S[e.car];dShadow(sp,e.x,e.y,e.dir+Math.PI/2,.22,1.12);dSprG(sp,e.x,e.y,e.dir+Math.PI/2,e.flash,1.12,L);
    if(e.car==='flak')dSprG(S.aaTop,e.x,e.y,e.ang+Math.PI/2,e.flash,.82,L,1);if(e.car==='loco'&&e.hp<e.mhp)hpBar(e.x,e.y-20,22,e.hp/e.mhp);return}
  if(e.k==='tank'){const sc=e.heavy?1.3:1.12;dShadow(e.heavy?S.tankH:S.tank,e.x,e.y,e.dir+Math.PI/2,.3,sc);dSprG(e.heavy?S.tankH:S.tank,e.x,e.y,e.dir+Math.PI/2,e.flash,sc,L);
    {const ts=e.heavy?S.tankTurH:S.tankTur;ctx.save();ctx.globalAlpha=.45;ctx.translate(e.x+2,e.y+3);ctx.rotate(e.ang+Math.PI/2);ctx.scale(sc,sc);ctx.drawImage(ts.shadow,-ts.w/2,-ts.w/2,ts.w,ts.w);ctx.restore();
    dSprG(ts,e.x,e.y,e.ang+Math.PI/2,e.flash,sc,L,1)}if(e.heavy)hpBar(e.x,e.y-24,24,e.hp/e.mhp);return}
  if(e.k==='turret'){dShadow(S.aaBase,e.x,e.y,0,e.roof?.5:.2,1.12);dSprG(S.aaBase,e.x,e.y,0,e.flash,1.12,L);dSprG(S.aaTop,e.x,e.y,e.ang+Math.PI/2,e.flash,1.12,L,1);return}
  if(e.k==='truck'){dShadow(S.truck,e.x,e.y,e.dir+Math.PI/2,.25,1.12);dSprG(S.truck,e.x,e.y,e.dir+Math.PI/2,e.flash,1.12,L);return}
  if(e.k==='boat'&&e.cls){const a=e.dir,cx=Math.cos(a),cy=Math.sin(a),sp=e.cls==='gun'?S.boat:S[e.cls],L2=e.cls==='dd'?36:e.cls==='sub'?22:12,wk=e.cls==='fac'?44:e.cls==='dd'?70:30;
    if(!e.under){ctx.strokeStyle='rgba(235,248,252,.55)';ctx.lineWidth=e.cls==='dd'?2.2:1.4;ctx.beginPath();ctx.moveTo(e.x-cx*L2,e.y-cy*L2);ctx.lineTo(e.x-cx*(L2+wk)-cy*wk*.28,e.y-cy*(L2+wk)+cx*wk*.28);ctx.moveTo(e.x-cx*L2,e.y-cy*L2);ctx.lineTo(e.x-cx*(L2+wk)+cy*wk*.28,e.y-cy*(L2+wk)-cx*wk*.28);ctx.stroke();
      ctx.fillStyle='rgba(235,248,252,.35)';ctx.beginPath();ctx.ellipse(e.x+cx*L2*.9,e.y+cy*L2*.9,4,4,0,0,7);ctx.fill()}
    if(e.cls==='sub'){const k=e.under?0:e.rise;if(e.under||k<1){ctx.save();ctx.globalAlpha=.28+.5*k;dSprG(sp,e.x,e.y,a+Math.PI/2,0,1,L,1);ctx.restore();
        ctx.strokeStyle='rgba(235,248,252,.6)';ctx.lineWidth=1;ctx.beginPath();ctx.moveTo(e.x+cx*6,e.y+cy*6);ctx.lineTo(e.x-cx*18,e.y-cy*18);ctx.stroke();
        if(k>0){ctx.strokeStyle=`rgba(255,255,255,${.7*(1-k)})`;ctx.lineWidth=2;ctx.beginPath();ctx.ellipse(e.x,e.y,22+k*10,10+k*6,a,0,7);ctx.stroke()}}
      else{dShadow(sp,e.x,e.y,a+Math.PI/2,.12,1);dSprG(sp,e.x,e.y,a+Math.PI/2,e.flash,1,L)}
      if(!e.under&&e.hp<e.mhp)hpBar(e.x,e.y-24,26,e.hp/e.mhp);return}
    dShadow(sp,e.x,e.y,a+Math.PI/2,.14,1);dSprG(sp,e.x,e.y,a+Math.PI/2,e.flash,1,L);
    if(e.cls==='dd'){for(const o of[24,-24])dSprG(S.bTur,e.x+cx*o,e.y+cy*o,e.ang+Math.PI/2,e.flash,1.15,L,1);hpBar(e.x,e.y-44,40,e.hp/e.mhp)}
    if(e.cls==='gun')dSprG(S.bTur,e.x+cx*9,e.y+cy*9,e.ang+Math.PI/2,e.flash,1.12,L,1);
    return}
  if(e.k==='boat'&&e.river){const a=e.dir,cx=Math.cos(a),cy=Math.sin(a);ctx.strokeStyle='rgba(220,240,255,.45)';ctx.lineWidth=1.4;ctx.beginPath();ctx.moveTo(e.x-cx*14,e.y-cy*14);ctx.lineTo(e.x-cx*40-cy*9,e.y-cy*40+cx*9);ctx.moveTo(e.x-cx*14,e.y-cy*14);ctx.lineTo(e.x-cx*40+cy*9,e.y-cy*40-cx*9);ctx.stroke();
    dSprG(S.boat,e.x,e.y,a+Math.PI/2,e.flash,1.12,L);dSprG(S.bTur,e.x+cx*9,e.y+cy*9,e.ang+Math.PI/2,e.flash,1.12,L,1);return}
  if(e.k==='boat'){const d=e.vx>0?1:-1;ctx.strokeStyle='rgba(220,240,255,.45)';ctx.lineWidth=1.4;ctx.beginPath();ctx.moveTo(e.x-d*14,e.y);ctx.lineTo(e.x-d*44,e.y-11);ctx.moveTo(e.x-d*14,e.y);ctx.lineTo(e.x-d*44,e.y+11);ctx.stroke();
    dSprG(S.boat,e.x,e.y,d*Math.PI/2,e.flash,1.12,L);dSprG(S.bTur,e.x+d*9,e.y,e.ang+Math.PI/2,e.flash,1.12,L,1);return}}
  if(e.k==='tank'){const sc=e.heavy?1.3:1.12;dShadow(e.heavy?SPR.tankH:SPR.tank,e.x,e.y,e.dir+Math.PI/2,.18,sc);dSpr(e.heavy?SPR.tankH:SPR.tank,e.x,e.y,e.dir+Math.PI/2,1,e.flash,sc);
    dSpr(e.heavy?SPR.tankTurH:SPR.tankTur,e.x,e.y,e.ang+Math.PI/2,1,e.flash,sc);if(e.heavy)hpBar(e.x,e.y-24,24,e.hp/e.mhp);return}
  if(e.k==='turret'){dShadow(SPR.aaBase,e.x,e.y,0,.12,1.12);dSpr(SPR.aaBase,e.x,e.y,0,1,e.flash,1.12);dSpr(SPR.aaTop,e.x,e.y,e.ang+Math.PI/2,1,e.flash,1.12);return}
  if(e.k==='truck'){dShadow(SPR.truck,e.x,e.y,e.dir+Math.PI/2,.15,1.12);dSpr(SPR.truck,e.x,e.y,e.dir+Math.PI/2,1,e.flash,1.12);return}
  if(e.k==='boat'){const d=e.vx>0?1:-1;ctx.strokeStyle='rgba(220,240,255,.45)';ctx.lineWidth=1.4;ctx.beginPath();ctx.moveTo(e.x-d*14,e.y);ctx.lineTo(e.x-d*44,e.y-11);ctx.moveTo(e.x-d*14,e.y);ctx.lineTo(e.x-d*44,e.y+11);ctx.stroke();
    dSpr(SPR.boat,e.x,e.y,d*Math.PI/2,1,e.flash,1.12);dSpr(SPR.bTur,e.x+d*5,e.y,e.ang+Math.PI/2,1,e.flash,1.12)}
}
const GLOW={};
function glowSpr(col){if(GLOW[col])return GLOW[col];const c=document.createElement('canvas');c.width=c.height=64;const g=c.getContext('2d'),gr=g.createRadialGradient(32,32,0,32,32,32);gr.addColorStop(0,col);gr.addColorStop(1,'rgba(0,0,0,0)');g.fillStyle=gr;g.fillRect(0,0,64,64);return GLOW[col]=c}
let EBSP=null;
function ebSprites(){if(EBSP)return EBSP;EBSP=[0,1].map(boss=>{const c=document.createElement('canvas');c.width=c.height=48;const g=c.getContext('2d'),gr=g.createRadialGradient(24,24,0,24,24,24);
  if(boss){gr.addColorStop(0,'rgba(255,240,250,1)');gr.addColorStop(.3,'rgba(255,50,170,.95)');gr.addColorStop(1,'rgba(200,20,140,0)')}else{gr.addColorStop(0,'rgba(255,245,220,1)');gr.addColorStop(.3,'rgba(255,80,40,.95)');gr.addColorStop(1,'rgba(255,40,20,0)')}
  g.fillStyle=gr;g.fillRect(0,0,48,48);return c});return EBSP}
function engineGlow(x,y,col,k=1){const r=7*k,a=ctx.globalAlpha,o=ctx.globalCompositeOperation;ctx.globalCompositeOperation='lighter';ctx.globalAlpha=a*.8;ctx.drawImage(glowSpr(col),x-r,y-r,r*2,r*2);ctx.globalAlpha=a;ctx.globalCompositeOperation=o}
function hpBar(x,y,w,f){ctx.fillStyle='rgba(0,0,0,.55)';ctx.fillRect(x-w/2-1,y-1,w+2,4);ctx.fillStyle=f>.35?'#ff9f43':'#ff4d6d';ctx.fillRect(x-w/2,y,w*clamp(f),2)}
// ---- player tracer rounds: white-hot core, yellow to orange to red tail, tinted glow in the pilot's color ----
const BOLTS={};
function boltSprites(key){if(BOLTS[key])return BOLTS[key];
  const acc=PILOTS[key].accent,K=3,mk=(lvl,fl)=>{const c=document.createElement('canvas');c.width=14*K;c.height=34*K;const g=c.getContext('2d');g.scale(K,K);
    const glow=g.createRadialGradient(7,8,0,7,8,8);glow.addColorStop(0,acc);glow.addColorStop(1,'rgba(0,0,0,0)');g.globalAlpha=.35+lvl*.12;g.fillStyle=glow;g.beginPath();g.ellipse(7,9,7,10,0,0,7);g.fill();g.globalAlpha=1;
    const tl=g.createLinearGradient(0,10,0,34);tl.addColorStop(0,'rgba(255,90,30,.9)');tl.addColorStop(.45,'rgba(220,30,30,.55)');tl.addColorStop(1,'rgba(160,0,40,0)');
    g.fillStyle=tl;g.beginPath();g.moveTo(7-2.6-lvl*.3,11);g.lineTo(7+2.6+lvl*.3,11);g.lineTo(7+(fl?.6:-.6),30+(fl?2:0));g.closePath();g.fill();
    const bd=g.createLinearGradient(0,0,0,18);bd.addColorStop(0,'#ffffff');bd.addColorStop(.25,'#fff59a');bd.addColorStop(.55,'#ffb22e');bd.addColorStop(.85,'#ff4a1e');bd.addColorStop(1,'rgba(200,20,20,.0)');
    g.fillStyle=bd;g.beginPath();g.ellipse(7,8,2.5+lvl*.35,8,0,0,7);g.fill();
    g.strokeStyle='rgba(120,20,10,.55)';g.lineWidth=.6;g.stroke();
    g.fillStyle='#fff';g.beginPath();g.ellipse(7,5,1.1+lvl*.15,3.4,0,0,7);g.fill();return c};
  return BOLTS[key]=[0,1,2].map(l=>[mk(l,0),mk(l,1)])}

export { BOLTS, EBSP, GLOW, HALO, boltSprites, dSprG, drawBomber, drawDart, drawFighter, drawGround, drawHeli, drawJet, drawProp, ebSprites, engineGlow, glowSpr, hpBar };
