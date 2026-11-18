// Aurora Squadron — Nuvole e sagome 2D di riserva per gli aerei.
import { ctx } from './core.js';
import { h2 } from './terrain.js';

function mkCloud(seed){
  const c=document.createElement('canvas');c.width=220;c.height=130;const g=c.getContext('2d');
  const blobs=[];for(let i=0;i<9;i++){const a=h2(seed,i),b=h2(i,seed+3);blobs.push([50+a*120,45+b*40,22+h2(seed+i,i*2)*26])}
  const sh=document.createElement('canvas');sh.width=220;sh.height=130;const s=sh.getContext('2d');
  for(const[x,y,r]of blobs){const gr=g.createRadialGradient(x,y-r*.3,r*.1,x,y,r);gr.addColorStop(0,'rgba(255,255,255,.95)');gr.addColorStop(.7,'rgba(240,246,250,.8)');gr.addColorStop(1,'rgba(220,232,240,0)');
    g.fillStyle=gr;g.beginPath();g.arc(x,y,r,0,7);g.fill();
    const sr=s.createRadialGradient(x,y,r*.1,x,y,r);sr.addColorStop(0,'rgba(0,15,25,.45)');sr.addColorStop(1,'rgba(0,15,25,0)');s.fillStyle=sr;s.beginPath();s.arc(x,y,r,0,7);s.fill()}
  return {c,sh};
}
const CLOUDS=[0,1,2,3,4].map(i=>mkCloud(i*11+3));

function pathFrom(pts,s){ctx.beginPath();ctx.moveTo(pts[0][0]*s,pts[0][1]*s);for(const q of pts.slice(1))ctx.lineTo(q[0]*s,q[1]*s);
  for(const q of pts.slice(0,-1).reverse())ctx.lineTo(-q[0]*s,q[1]*s);ctx.closePath()}
function rr(x,y,w,h,r){ctx.beginPath();ctx.moveTo(x+r,y);ctx.arcTo(x+w,y,x+w,y+h,r);ctx.arcTo(x+w,y+h,x,y+h,r);ctx.arcTo(x,y+h,x,y,r);ctx.arcTo(x,y,x+w,y,r);ctx.closePath()}
const JET=[[0,-18],[2.4,-12],[3.2,-5],[16,3],[16,7.5],[3.2,5],[3,11],[8.5,15],[8.5,17.5],[0,16]];
const DELTA=[[0,-17],[2.5,-9],[4,-4],[17,9],[17,12],[5,10],[6,15],[6,17],[0,15]];
const DART=[[0,-16],[2.5,-6],[10,8],[10,10],[3,8],[3.5,13],[0,11]];
function drawShadow(path,x,y,s,rot){ctx.save();ctx.translate(x+14,y+22);if(rot)ctx.rotate(rot);ctx.fillStyle='rgba(5,15,10,.26)';pathFrom(path,s*.9);ctx.fill();ctx.restore()}

export { CLOUDS, DART, DELTA, JET, drawShadow, mkCloud, pathFrom, rr };
