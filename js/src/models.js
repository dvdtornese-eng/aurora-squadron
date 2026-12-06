// Aurora Squadron — Modelli 3D (three.js) di aerei, nemici e boss, cotti in sprite all'avvio; disegno degli sprite.
import { THREE, rendererClassico, luce } from './tre.js';
import { clamp, ctx } from './core.js';
import { PILOTS, PILOT_KEYS } from './campaign.js';

const HAS3D=(()=>{try{if(typeof THREE==='undefined')return false;const c=document.createElement('canvas');return !!(c.getContext('webgl')||c.getContext('experimental-webgl'))}catch(e){return false}})();
let SPR=null;
const mStd=(color,o={})=>new THREE.MeshStandardMaterial(Object.assign({color,metalness:.45,roughness:.42,flatShading:false,envMapIntensity:.7},o));
const mEmi=(color,i=1.6)=>new THREE.MeshStandardMaterial({color:0x111111,emissive:color,emissiveIntensity:i,flatShading:true});
const mGlass=(tintc=0x1a4a6a)=>new THREE.MeshStandardMaterial({color:0x0c1822,metalness:.9,roughness:.12,emissive:tintc,emissiveIntensity:.55});
function shapeOf(pts){const s=new THREE.Shape();s.moveTo(pts[0][0],pts[0][1]);for(let i=1;i<pts.length;i++)s.lineTo(pts[i][0],pts[i][1]);s.closePath();return s}
const mirror=half=>half.concat(half.slice().reverse().map(p=>[-p[0],p[1]]));
function slab(sh,depth,mat,bevel=.6,z=0){const s=Array.isArray(sh)?shapeOf(sh):sh;
  const g=new THREE.ExtrudeGeometry(s,{depth,bevelEnabled:bevel>0,bevelThickness:bevel*.7,bevelSize:bevel,bevelSegments:1,curveSegments:12});g.translate(0,0,-depth/2+z);return new THREE.Mesh(g,mat)}
const lathe=(prof,mat,seg=12)=>new THREE.Mesh(new THREE.LatheGeometry(prof.map(p=>new THREE.Vector2(p[0],p[1])),seg),mat);
function fin(pts,depth,mat,x,z,cant=0){const m=slab(pts,depth,mat,.35);m.rotation.y=-Math.PI/2;const g=new THREE.Group();g.add(m);g.position.set(x,0,z);g.rotation.y=cant;return g}
function blob(r,sx,sy,sz,mat,x,y,z,det=1){const m=new THREE.Mesh(new THREE.IcosahedronGeometry(r,det),mat);m.scale.set(sx,sy,sz);m.position.set(x,y,z);return m}
function cyl(r,len,mat,x,y,z,seg=10){const m=new THREE.Mesh(new THREE.CylinderGeometry(r,r,len,seg),mat);m.position.set(x,y,z);return m}
function box(w,h,d,mat,x,y,z){const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mat);m.position.set(x,y,z);return m}
function rrShape(w,h,r){const s=new THREE.Shape(),x=-w/2,y=-h/2;s.moveTo(x+r,y);s.lineTo(x+w-r,y);s.quadraticCurveTo(x+w,y,x+w,y+r);s.lineTo(x+w,y+h-r);s.quadraticCurveTo(x+w,y+h,x+w-r,y+h);s.lineTo(x+r,y+h);s.quadraticCurveTo(x,y+h,x,y+h-r);s.lineTo(x,y+r);s.quadraticCurveTo(x,y,x+r,y);return s}
function ngon(n,r,rot=0){const p=[];for(let i=0;i<n;i++){const a=i/n*Math.PI*2+rot;p.push([Math.cos(a)*r,Math.sin(a)*r])}return p}

// ---- detail helpers (model space: nose +Y, up +Z, units = screen px) ----
function disc(r,mat,x,y,z,seg=18){const m=new THREE.Mesh(new THREE.CylinderGeometry(r,r,.2,seg),mat);m.rotation.x=Math.PI/2;m.position.set(x,y,z);return m}
function cone(r,h,mat,x,y,z,seg=8,rx=0,rz=0){const m=new THREE.Mesh(new THREE.ConeGeometry(r,h,seg),mat);m.position.set(x,y,z);m.rotation.set(rx,0,rz);return m}
function rbox(w,h,d,mat,x,y,z,rz){const m=box(w,h,d,mat,x,y,z);m.rotation.z=rz;return m}
const DK=()=>mStd(0x1c1f24,{metalness:.5,roughness:.5});
function missile(g,x,y,z,len=8,r=.55,body=0xe8e8e4,tip=0xc8302c){
  g.add(cyl(r,len,mStd(body,{metalness:.35,roughness:.4}),x,y,z,8));g.add(cone(r,1.8,mStd(tip),x,y+len/2+.9,z));
  g.add(box(2.4,.5,.18,mStd(0x55585e),x,y-len/2+.7,z));g.add(box(.18,.5,2.2,mStd(0x55585e),x,y-len/2+.7,z));g.add(box(1.6,.35,.15,mStd(0x55585e),x,y+len/2-1.2,z))}
function bomb(g,x,y,z,len=5,r=1){g.add(blob(1,r,len/2,r,mStd(0x4a5040,{metalness:.3}),x,y,z,1));g.add(box(r*2.6,.4,.15,mStd(0x33362e),x,y-len/2,z));g.add(box(.15,.4,r*2.6,mStd(0x33362e),x,y-len/2,z));g.add(box(r*2.1,.25,.1,mStd(0xd8b02a),x,y+len*.18,z+r*.95))}
function navLights(g,x,y,z){g.add(blob(.62,1,1,1,mEmi(0xff2a2a,3),-x,y,z,0));g.add(blob(.62,1,1,1,mEmi(0x2aff6a,3),x,y,z,0))}
function nozzle(g,x,y,r,len,glow,metal=0x4c5058){g.add(cyl(r*1.12,.9,mStd(metal,{metalness:.85,roughness:.3}),x,y-len/2+.3,0,12));g.add(cyl(r,len,DK(),x,y,0,12));g.add(cyl(r*.68,.7,glow,x,y-len/2-.1,0,12));
  for(let i=0;i<8;i++){const a=i/8*Math.PI*2;g.add(box(.3,.9,r*.5,mStd(metal,{metalness:.85}),x+Math.cos(a)*r*1.02,y-len/2-.2,Math.sin(a)*r*1.02).rotateY(-a))}}
function lines(g,mat,z,segs){for(const[x1,y1,x2,y2,w]of segs){const L=Math.hypot(x2-x1,y2-y1),m=box(w||.2,L,.12,mat,(x1+x2)/2,(y1+y2)/2,z);m.rotation.z=Math.atan2(x1-x2,y2-y1);g.add(m)}}
function canopy(g,x,y,z,sx,sy,sz,tint,frame){g.add(blob(1,sx,sy,sz,mGlass(tint),x,y,z,2));g.add(box(sx*2.1,.35,.5,frame,x,y+sy*.35,z+sz*.75));g.add(box(.3,sy*1.6,.4,frame,x,y-sy*.1,z+sz*.92))}

// ---- player aircraft ----
function mkHeroModel(key){
  const C=PILOTS[key].col,g=new THREE.Group(),main=mStd(C.main),sec=mStd(C.second),dark=mStd(C.dark,{metalness:.6}),glow=mEmi(C.glow,2.2),pl=mStd(0x0e1014,{metalness:.2,roughness:.7});
  if(key==='vega'){
    g.add(lathe([[0,-17],[2.4,-15.6],[3.6,-9],[4.2,0],[3.9,8],[2.8,13],[1.4,18],[.4,21.5],[0,22]],sec,12));
    g.add(slab(mirror([[2.6,15],[5.6,6],[5.6,0],[2.6,0]]),1.5,main,.4));
    g.add(slab(mirror([[3.6,6.5],[18.5,-6],[18.5,-9.6],[3.6,-9]]),1.8,main,.5));
    g.add(slab(mirror([[13.2,-2.6],[18.5,-6],[18.5,-9.6],[13.2,-8.9]]),.5,sec,.2,1.35));
    g.add(slab(mirror([[3,-11],[10.5,-15.5],[10.5,-18.2],[3,-17.4]]),1.2,main,.4));
    for(const s of[-1,1]){g.add(box(2.6,7,2.8,dark,s*5,5.5,.2));g.add(box(2.2,.5,2.2,mStd(0x050608),s*5,9.1,.3));
      g.add(fin([[0,-7],[7,-13],[7.4,-16.6],[0,-15]],1,dark,s*3.7,1.6,s*.35));
      missile(g,s*18.9,-6.5,.5,9,.5);missile(g,s*10.5,-1.5,-1.6,9,.6);missile(g,s*14,-3,-1.6,8,.55);
      g.add(disc(2.3,mStd(0x1f7a3a),s*11.5,-4.8,1.32));g.add(disc(1.55,mStd(0xf2f2ee),s*11.5,-4.8,1.42));g.add(disc(.8,mStd(0xd0242c),s*11.5,-4.8,1.52));
      nozzle(g,s*1.9,-17.5,1.6,3,glow)}
    lines(g,pl,1.3,[[4,-8.2,17,-8.8,.18],[6,-1,6,6,.15],[-6,-1,-6,6,.15],[-4,-8.2,-17,-8.8,.18],[0,-14,0,10,.15]]);
    canopy(g,0,9,3.2,2.2,5.2,1.9,0x1a4a6a,dark);navLights(g,18.4,-7.2,1.2);
    g.add(cyl(.16,4,dark,0,23.6,0,6));g.add(box(.6,12,.4,mEmi(C.glow,1.4),0,-2,4.25));
  }else if(key==='marco'){
    g.add(lathe([[0,-16],[2.4,-14.5],[3.4,-5],[3.5,6],[2.6,13],[1.2,20],[.3,23],[0,23.5]],main,12));
    g.add(slab(mirror([[2.8,16],[4.6,6],[4.6,2],[2.8,2]]),1.2,main,.4));
    g.add(slab(mirror([[3,5],[16,-9],[15.6,-12.6],[3,-11]]),1.6,main,.5));
    g.add(slab(mirror([[11.5,-5],[16,-9],[15.6,-12.6],[11.5,-11.3]]),.5,sec,.2,1.25));
    g.add(slab(mirror([[2.5,13.5],[8.2,9],[8.2,7.5],[2.5,9]]),1,sec,.3));
    g.add(slab(mirror([[2.5,-11],[8.5,-15],[8.5,-17],[2.5,-16.5]]),1,main,.3));
    g.add(fin([[0,-3],[8,-11],[8.6,-14.8],[0,-13]],1.1,sec,0,2.4,0));
    const fl=mStd(0xd8302c);for(const s of[-1,1]){g.add(slab([[s*3.4,3],[s*7.5,-1],[s*6.2,-2],[s*9.6,-4.8],[s*7.6,-5.6],[s*3.4,-3]],.4,fl,.15,1.25));
      missile(g,s*16.4,-7.5,.4,8,.48,0xe8e8e4,0x1a1a1a);missile(g,s*9.5,-2.5,-1.5,7,.55)}
    g.add(box(1.1,30,.5,mStd(0xd4302c),0,0,3.55));g.add(box(.5,30,.55,mStd(0x111111),.9,0,3.5));g.add(box(.5,30,.55,mStd(0x111111),-.9,0,3.5));
    lines(g,pl,1.2,[[3.5,-10.2,15,-11.8,.18],[-3.5,-10.2,-15,-11.8,.18]]);
    canopy(g,0,10.5,2.7,1.8,4.8,1.7,0x2a3a5a,sec);navLights(g,15.8,-11.2,1);
    g.add(cyl(.15,4,mStd(0x111111),0,25.5,0,6));nozzle(g,0,-17.6,2.1,3.2,glow,0x3a3d44);
  }else if(key==='kofi'){
    g.add(lathe([[0,-15],[3.6,-13],[5.2,-3],[5,8],[3.6,14],[1.2,18],[0,18.6]],main,12));
    g.add(slab(mirror([[4.5,5.5],[22.5,2.5],[22.5,-4],[4.5,-4.5]]),2,main,.6));
    g.add(slab(mirror([[17.5,2.7],[22.5,2.5],[22.5,-4],[17.5,-3.8]]),.5,mStd(0xf0b52a),.2,1.4));
    for(const s of[-1,1]){for(let i=0;i<4;i++)g.add(box(.9,6.2,.3,mStd(0x15171a),s*(18.4+i*1.1),-.7,1.55));
      const p=lathe([[0,-9],[2.4,-8],[3,2],[2.4,7],[0,8]],dark,10);p.position.set(s*12,0,1);g.add(p);g.add(disc(2.65,mStd(0xf0b52a),s*12,6.6,1));g.add(disc(1.8,mStd(0x101214),s*12,7.1,1.2));
      nozzle(g,s*12,-9.4,1.7,1.2,glow);
      bomb(g,s*7.2,2.5,-1.8);bomb(g,s*16,2,-1.8,4.6,.9);bomb(g,s*20,1.4,-1.6,3.8,.75);
      g.add(fin([[0,-9],[6,-12],[6.5,-15.5],[0,-15]],1,sec,s*10.6,1,0));
      g.add(box(2.6,10,1.4,mStd(0x3a4a48,{metalness:.5}),s*4.2,4,1.6))}
    g.add(slab(mirror([[3,-10],[11,-11],[11,-14.2],[3,-13.6]]),1.2,main,.4));
    for(let i=0;i<6;i++){const a=i/6*Math.PI*2;g.add(cyl(.32,6,mStd(0x3a3f45,{metalness:.85}),Math.cos(a)*.9,20.6,Math.sin(a)*.9,6))}
    g.add(cyl(1.4,1,mStd(0x23272c,{metalness:.8}),0,18.4,0,10));
    lines(g,pl,1.55,[[5,-4.3,22,-3.8,.18],[-5,-4.3,-22,-3.8,.18],[0,-12,0,14,.15]]);
    canopy(g,0,8,3.8,3,5,2.2,0x1a6a5a,dark);navLights(g,22.6,-.5,1.3);g.add(cyl(.12,5,dark,1.6,-6,5.2,5));
  }else if(key==='aiko'){
    // KITSUNE — compact twin-engine stealth interceptor with swept cranked wings.
    const steel=mStd(0x26394d,{metalness:.72,roughness:.28}),edge=mStd(0xa8c6d8,{metalness:.8,roughness:.24});
    g.add(lathe([[0,-19],[1.8,-17],[2.8,-9],[3.1,2],[2.6,12],[1.5,20],[.4,25],[0,26]],main,14));
    g.add(slab(mirror([[2.2,13],[5.8,5],[6.8,-1],[22,-10],[21,-13],[7,-8],[4,-4]]),1.6,main,.4));
    g.add(slab(mirror([[3,-3],[9,-11],[10,-15],[3,-12]]),1.1,sec,.3));
    g.add(slab(mirror([[2.2,-12],[7,-17],[7,-19],[2.2,-17.5]]),1,steel,.35));
    for(const s of[-1,1]){
      g.add(fin([[0,-7],[6,-13],[6.5,-17],[0,-15]],1.2,steel,s*4.2,1.8,s*.38));
      g.add(box(2.4,7,2.4,steel,s*5.2,5.2,.1));
      nozzle(g,s*2.8,-17.2,1.15,2.8,glow,0x35485a);
      missile(g,s*18,-9,.2,9,.42,0xdce7ed,0x26394d);
      missile(g,s*11,-3,-1.2,7,.38,0xcbd8e2,0x26394d);
      g.add(disc(1.3,mEmi(0x73dfff,1.7),s*21,-11.2,1.1));
      g.add(disc(1.1,mStd(0x172b3b),s*5,7,1.3));
    }
    canopy(g,0,11,3.2,1.55,4.6,1.5,0x2a607c,steel);
    lines(g,edge,1.5,[[3,-8,19,-11,.16],[-3,-8,-19,-11,.16],[0,-15,0,17,.14]]);
    g.add(box(.55,10,.5,glow,0,-1,4.2));
    navLights(g,21.5,-11,1.1);
  }else if(key==='rafael'){
    // MANTA — broad naval strike wing, twin turbofans and visible external stores.
    const hull=mStd(0x174c55,{metalness:.68,roughness:.32}),trim=mStd(0xd0e4dc,{metalness:.55});
    g.add(lathe([[0,-18],[2.8,-16],[4.4,-8],[4.8,3],[4,12],[2.3,19],[.6,23],[0,24]],main,14));
    g.add(slab(mirror([[3.2,8],[8,4],[25,-1],[29,-5],[27,-9],[9,-5],[4,-4]]),2.2,main,.7));
    g.add(slab(mirror([[4,-4],[12,-9],[14,-14],[4,-12]]),1.3,sec,.35));
    g.add(slab(mirror([[2.8,-12],[9,-16],[9,-18],[3,-16.5]]),1.1,hull,.35));
    for(const s of[-1,1]){
      g.add(box(4.6,8,3.2,hull,s*8,-2,1.2));
      g.add(disc(2.6,mStd(0x11191e,{metalness:.85}),s*8,-7,1.4));
      nozzle(g,s*8,-9,2,2.2,glow,0x35464a);
      g.add(fin([[0,-9],[6,-14],[6.5,-18],[0,-16]],1.2,hull,s*9,1.3,0));
      pylonStore(g,s*19,-3,-1.4,'bomb');
      bomb(g,s*24,-4,-1.5,4.8,.85);
      missile(g,s*13,-7,-1.6,7.8,.52,0xd8e2df,0x214c54);
      lines(g,trim,1.9,[[s*6,2,s*25,-4,.18],[s*7,-7,s*12,-12,.14]]);
      g.add(disc(1.4,mEmi(s<0?0xff5548:0x55ff9a,2),s*27,-6,1.1));
    }
    canopy(g,0,11,4,2.1,5.2,2.2,0x1b6870,hull);
    lines(g,trim,2.2,[[0,-15,0,18,.16],[4,-4,25,-6,.12],[-4,-4,-25,-6,.12]]);
    g.add(box(.8,8,.5,glow,0,-2,5.2));
  }else{
    const s1=new THREE.Shape();s1.moveTo(0,18);s1.quadraticCurveTo(15,11,22,-9);s1.quadraticCurveTo(13,-3,6,-7);s1.quadraticCurveTo(0,-3,-6,-7);s1.quadraticCurveTo(-13,-3,-22,-9);s1.quadraticCurveTo(-15,11,0,18);
    g.add(slab(s1,2.6,main,1));
    const s2=new THREE.Shape();s2.moveTo(0,14);s2.quadraticCurveTo(11,8,16,-5);s2.quadraticCurveTo(10,-1,5,-4);s2.quadraticCurveTo(0,-1,-5,-4);s2.quadraticCurveTo(-10,-1,-16,-5);s2.quadraticCurveTo(-11,8,0,14);
    g.add(slab(s2,.6,mStd(C.second),.3,2));
    for(const s of[-1,1]){lines(g,glow,2.95,[[s*2,11,s*8,6,.35],[s*8,6,s*13,-1,.35],[s*13,-1,s*18,-6,.35],[s*5,0,s*11,-3,.3]]);
      g.add(cone(1,4.6,mStd(0xa8f0ff,{metalness:.3,roughness:.15,emissive:0x3ef0e0,emissiveIntensity:.6}),s*21.6,-11.4,.6,5,0,s*-.5));
      g.add(blob(1.5,1,1,1,glow,s*13,-3.4,1.6));g.add(new THREE.Mesh(new THREE.TorusGeometry(2.1,.25,5,14),mStd(0x2a1e48,{metalness:.8})).translateX(s*13).translateY(-3.4).translateZ(1.6));
      g.add(box(2.4,1.2,1.2,glow,s*5,-7,0))}
    g.add(blob(1,4.2,9,3.6,mStd(C.second,{metalness:.75,roughness:.25}),0,1,1.4,2));
    g.add(blob(1,3,4.6,2.4,mGlass(0x4a2a8a),0,4,3.6,2));g.add(blob(1.6,1,1,1,glow,0,4,3.8,1));
    g.add(new THREE.Mesh(new THREE.TorusGeometry(4.6,.4,6,24),mStd(0x2a1e48,{metalness:.8})).translateY(1).translateZ(3));
    for(const s of[-1,1])g.add(blob(1.1,1,1,1,glow,s*21.5,-8.6,.6));
  }
  return g;
}
// ---- enemy hardware ----
const GM=0x2b2f36;
// enemy faction colors, picked per stage to stand out against that stage's ground
const EFAM={
  fixed:{drone:[0xc8303a,0xe0b020,0xe8e4dc,0x24272e],jet:0x4a5a70,dart:0xe8701c,heli:[0x3c5a3a,0x22252a],tank:[0x5a6068,0x2a2c30],tankTur:[0x6a7078,0x34363c],truck:[0x4a5236,0x6a6a4a],boat:0x6a7480,aaTop:0xb03040,fighter:0x5a3a98,train:[0x2a2e36,0x9a2a24],trim:0xf2c230},
  red:{drone:[0xc8303a,0xe8701c,0xe0b020,0x262a32],jet:0x9a2030,dart:0xe8701c,heli:[0xd8a020,0x8e1e28],tank:[0x8a3a2a,0x3a3e48],tankTur:[0xb05030,0x50545e],truck:[0x7a2a24,0x3c4048],train:[0x2a2e36,0x9a2a24],boat:0xd8d4cc,aaTop:0xb03040,fighter:0x4a3078,trim:0xf4ecd0},
  navy:{drone:[0x2c4c9c,0x1f8a8a,0x6a3ab0,0x262a32],jet:0x1c3a7a,dart:0x16a0a0,heli:[0x4a5a74,0x1c2e64],tank:[0x3a4a5e,0x2a2e48],tankTur:[0x4a6a8a,0x3a3e5a],truck:[0x2a3a5a,0x4a5a6a],train:[0x2a2e36,0x2c4c9c],boat:0x3a5a8a,aaTop:0x2c4c9c,fighter:0x2a1c5a,trim:0xf2c230},
  orange:{drone:[0xf07a1c,0xf2c230,0xe8e4dc,0xd83a3a],jet:0xe8e4dc,dart:0xf2c230,heli:[0xf07a1c,0xb44c12],tank:[0xc8a040,0x8a6a3a],tankTur:[0xd8b060,0xa08050],truck:[0xe0dcd0,0xa8a090],train:[0x2a2e36,0xe0701c],boat:0xf07a1c,aaTop:0xf2c230,fighter:0xb070ff,trim:0x1c1e24}};
const PALFAM={spring:'fixed',alpine:'fixed',ice:'fixed',day:'fixed',tropic:'fixed',storm:'fixed',abyss:'fixed',autumn:'fixed',gold:'fixed',red:'fixed',dusk:'fixed'};
let EC=EFAM.fixed;const ALTFAM={red:'navy',navy:'red',orange:'navy',fixed:'fixed'};
const sh3=(hex,k)=>new THREE.Color(hex).multiplyScalar(k).getHex(),cd3=hex=>mStd(sh3(hex,.7));
// ---- enemy hardware: modern, detailed models (nose +Y, up +Z, 1 unit = 1 screen px) ----
// Shared procedural textures: panel lines with rivets for airframes and hulls, and a disruptive camouflage
// for ground vehicles. Both are greyscale multipliers, so every enemy type keeps its own identity color.
const TX={};
function texCanvas(n,draw){const c=document.createElement('canvas');c.width=c.height=n;draw(c.getContext('2d'),n);const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.anisotropy=4;return t}
function txPanel(rep=1/30){const k='p'+rep;if(TX[k])return TX[k];
  const base=TX.pbase||(TX.pbase=texCanvas(256,(g,n)=>{g.fillStyle='#fff';g.fillRect(0,0,n,n);
    for(let i=0;i<900;i++){const v=225+Math.floor(Math.random()*30);g.fillStyle=`rgb(${v},${v},${v})`;g.fillRect(Math.random()*n,Math.random()*n,2+Math.random()*10,1+Math.random()*3)}
    g.strokeStyle='rgba(40,44,52,.42)';g.lineWidth=1.1;const cells=[0,46,92,150,198,256];
    for(const y of cells){g.beginPath();g.moveTo(0,y);g.lineTo(n,y);g.stroke()}
    for(let r=0;r<cells.length-1;r++){let x=(r*37)%70;while(x<n){g.beginPath();g.moveTo(x,cells[r]);g.lineTo(x,cells[r+1]);g.stroke();x+=48+((x*7+r*13)%40)}}
    g.fillStyle='rgba(30,32,38,.35)';for(const y of cells)for(let x=4;x<n;x+=9){g.beginPath();g.arc(x,y+4,.8,0,7);g.fill()}
    g.fillStyle='rgba(255,255,255,.18)';for(let i=0;i<10;i++)g.fillRect(Math.random()*n,Math.random()*n,18+Math.random()*30,6+Math.random()*16)}));
  const t=base.clone();t.needsUpdate=true;t.repeat.set(rep,rep);return TX[k]=t}
function txCamo(rep=1/26){const k='c'+rep;if(TX[k])return TX[k];
  const base=TX.cbase||(TX.cbase=texCanvas(256,(g,n)=>{g.fillStyle='rgb(232,232,232)';g.fillRect(0,0,n,n);
    const blot=(col,cnt,sz)=>{g.fillStyle=col;for(let i=0;i<cnt;i++){const x=Math.random()*n,y=Math.random()*n;g.beginPath();for(let a=0;a<6.28;a+=.7){const r=sz*(.5+Math.random()*.6);g.lineTo(x+Math.cos(a)*r*1.5,y+Math.sin(a)*r)}g.closePath();g.fill();
      for(const[dx,dy]of[[n,0],[-n,0],[0,n],[0,-n]]){g.save();g.translate(dx,dy);g.fill();g.restore()}}};
    blot('rgb(200,200,200)',26,22);blot('rgb(156,156,156)',22,15);blot('rgb(250,250,250)',10,8);
    g.fillStyle='rgba(60,60,60,.25)';for(let i=0;i<500;i++)g.fillRect(Math.random()*n,Math.random()*n,1.5,1.5)}));
  const t=base.clone();t.needsUpdate=true;t.repeat.set(rep,rep);return TX[k]=t}
const mSkin=(color,o={})=>mStd(color,Object.assign({map:txPanel(),metalness:.5,roughness:.42},o));
const mCamo=(color,o={})=>mStd(sh3(color,.8),Object.assign({map:txCamo(),metalness:.05,roughness:.86,envMapIntensity:.15},o));
function ext(pts,depth,mat,z=0,bevel=.35){return slab(pts,depth,mat,bevel,z)}
function chev(g,mat,x,y,z,w=1){lines(g,mat,z,[[x-w,y,x,y+w*.8,.35],[x,y+w*.8,x+w,y,.35]])}
function pylonStore(g,x,y,z,kind){if(kind==='bomb')bomb(g,x,y,z,4.4,.8);else if(kind==='pod'){g.add(cyl(.9,4.6,mStd(0x3a3e44,{metalness:.6}),x,y,z,10));g.add(disc(.85,mStd(0x111111),x,y+2.35,z,10))}else missile(g,x,y,z,6.4,.42)}
function mkEnemy(kind,v=0){
  const g=new THREE.Group(),red=mEmi(0xff3344,2.4),dark=mStd(GM,{metalness:.6}),pl=mStd(0x101216,{roughness:.7}),E=EC;
  const blk=mStd(0x16181c,{metalness:.5,roughness:.6}),gun=mStd(0x22252b,{metalness:.8,roughness:.3});
  const insig=(x,y,z,r=1.6)=>{g.add(disc(r,mStd(0x15161a),x,y,z));g.add(disc(r*.72,mStd(E.trim),x,y,z+.1));g.add(disc(r*.32,mStd(0x15161a),x,y,z+.2))};
  if(kind==='drone'){const C=E.drone[v],c=mSkin(C,{metalness:.45}),c2=mStd(sh3(C,.7),{metalness:.5}),eye=v===3?mEmi(0xffc040,2.6):red;
    if(v===0){ // Hornet: light propeller UCAV with straight wing and V-tail
      g.add(lathe([[0,-9],[1.2,-8],[1.9,-3],[2,3],[1.5,7],[.6,9.6],[0,10]],c,12));
      g.add(ext(mirror([[1.6,2.6],[11.5,1.4],[11.8,-.4],[1.6,-1.2]]),.8,c,0,.3));
      for(const s of[-1,1]){g.add(ext([[s*1,-6],[s*5.2,-9.4],[s*5.6,-8.4],[s*1.4,-4.6]],.5,c2,.6,.2));g.add(box(.7,1,.3,eye,s*11.4,.4,.5))}
      g.add(cyl(.9,1.2,blk,0,-9.4,0,10));for(let i=0;i<2;i++)g.add(rbox(.6,6.4,.2,mStd(0x202020),0,-10.1,0,i*Math.PI/2+.4).rotateX(Math.PI/2));
      g.add(blob(1,1.1,1.6,.9,mGlass(0x2a2410),0,6.8,-.4,1));lines(g,pl,.45,[[1.6,.2,11.6,-.2,.15],[-1.6,.2,-11.6,-.2,.15]]);insig(6.4,.2,.45,1.1);insig(-6.4,.2,.45,1.1)}
    else if(v===1){ // Yellowjacket: armored twin-boom drone
      g.add(ext(rrShape(5.4,13,2),3,c,0,.5).translateY(1.5));g.add(ext(mirror([[2.4,4],[12,3],[12.4,.6],[2.4,-.4]]),1,c,.4,.35));
      g.add(ext([[-7,-8.4],[7,-8.4],[7,-10],[-7,-10]],.6,c,.6,.2));
      for(const s of[-1,1]){g.add(cyl(.95,11,c2,s*5.4,-3.6,0,10));g.add(box(.4,2.6,2.8,c2,s*5.4,-9,1.2));
        g.add(box(2,4,.6,mStd(sh3(C,.85),{metalness:.6}),s*1.6,3.4,1.8));g.add(box(.8,1,.3,eye,s*12.2,1.8,.6))}
      g.add(disc(2.4,blk,0,-6.8,.2,14));g.add(disc(1.2,mStd(0x4a4a4a,{metalness:.8}),0,-6.8,.4,10));g.add(blob(1,1.6,1.8,1,mGlass(0x302810),0,7.4,.6,1));chev(g,pl,0,-1,1.6,1.6)}
    else if(v===2){ // Ghost: stealth flying wing
      const sh=new THREE.Shape();sh.moveTo(0,9);sh.lineTo(13,-3);sh.lineTo(11,-5.4);sh.lineTo(7,-3.4);sh.lineTo(4,-6.2);sh.lineTo(0,-3.6);sh.lineTo(-4,-6.2);sh.lineTo(-7,-3.4);sh.lineTo(-11,-5.4);sh.lineTo(-13,-3);sh.lineTo(0,9);
      g.add(slab(sh,1.4,c,.5));g.add(blob(1,3,6,1.1,mStd(sh3(C,.92),{metalness:.6,roughness:.3}),0,2,.9,2));
      for(const s of[-1,1]){g.add(box(1.6,.8,.5,blk,s*2.6,3.6,1.3));g.add(box(1.8,.6,.3,mEmi(0x6ad8ff,1.6),s*2.3,-3.2,.8))}
      lines(g,mStd(sh3(C,.78)),.95,[[0,8.2,12,-2.8,.2],[0,8.2,-12,-2.8,.2]]);g.add(box(.8,.8,.3,eye,12.4,-3.4,.5));g.add(box(.8,.8,.3,eye,-12.4,-3.4,.5))}
    else{ // Reaper: forward-swept elite drone in black and gold
      g.add(lathe([[0,-9],[1.4,-8],[2.2,-2],[2,4],[1.2,8],[0,10.4]],c,12));
      g.add(ext(mirror([[1.8,-1.6],[11.6,3.2],[12,1.4],[2,-4.2]]),.9,c,.1,.35));g.add(ext(mirror([[1.6,7],[4.6,5.6],[4.6,4.6],[1.6,4.8]]),.6,c,.2,.2));
      const gold=mStd(0xd8a830,{metalness:.9,roughness:.25});lines(g,gold,.6,[[2,-2,11.4,2.6,.35],[-2,-2,-11.4,2.6,.35]]);
      for(const s of[-1,1]){g.add(fin([[0,-4],[3,-7.4],[3.2,-9],[0,-8.4]],.5,c2,s*1.6,.8,s*.4));nozzle(g,s*1,-9.4,.7,1.2,mEmi(0xffc040,2.2),0x3a3a3a);g.add(box(.8,.8,.3,eye,s*11.8,2.2,.5))}
      g.add(blob(1,1.2,2.6,1,mGlass(0x3a2a00),0,5,1.2,1))}
  }else if(kind==='jet'){ // Raptor: twin-engine strike fighter
    const c=mSkin(E.jet),c2=mStd(sh3(E.jet,.82),{metalness:.55,roughness:.4}),rad=mStd(sh3(E.jet,.6),{metalness:.3,roughness:.5});
    g.add(lathe([[0,-15],[1.8,-14.4],[2.8,-9],[3.2,0],[3,6],[2.2,11],[1.1,14.6],[0,16.4]],c,14));
    g.add(ext(mirror([[1.8,12.2],[4.2,6.8],[5,0],[5.2,-9],[3.6,-14.2]]),2.2,c,.2,.5));
    g.add(ext(mirror([[4.6,3.4],[14.6,-6.4],[14.6,-8.8],[5,-7.6]]),1,c,.1,.35));
    g.add(ext(mirror([[3.2,-9.6],[8.8,-13.6],[8.8,-15.6],[3.2,-15]]),.7,c2,.3,.25));
    for(const s of[-1,1]){g.add(box(2.4,6.4,2.6,c2,s*4.4,4.2,.2));g.add(box(2,.5,2.2,blk,s*4.4,7.5,.4));
      g.add(fin([[0,-6],[5,-11],[5.4,-14.2],[0,-13.4]],.8,c2,s*3.1,1.6,s*.42));
      nozzle(g,s*1.7,-15.4,1.35,2.4,mEmi(0xff7a30,1.8),0x5a5e66);
      g.add(box(.5,4.6,.5,blk,s*14.6,-7.4,.3));missile(g,s*14.6,-7.4,.75,6.8,.4,0xdcdcd4);
      pylonStore(g,s*10.2,-4.6,-1.2,'bomb');pylonStore(g,s*7.4,-2.4,-1.2,'msl');insig(s*9.6,-5.6,.68,1.25);
      g.add(box(.6,.6,.4,s<0?mEmi(0xff2a2a,3):mEmi(0x2aff6a,3),s*14.6,-9.6,.6))}
    g.add(cone(1.2,3.2,rad,0,17.4,0,12,0,0));g.add(cyl(.12,2.2,blk,0,19.6,0,5));
    canopy(g,0,7.2,2.6,1.35,3.6,1.25,0x14304a,c2);g.add(box(.3,9,.25,mStd(E.trim),0,-3,3.3));
    lines(g,pl,1.12,[[5,-7.3,14.4,-8.6,.16],[-5,-7.3,-14.4,-8.6,.16],[2.2,-1,5,-1,.14],[-2.2,-1,-5,-1,.14]]);
  }else if(kind==='dart'){ // Lancer: high-speed interceptor with huge intakes and missiles
    const c=mSkin(E.dart,{metalness:.4,roughness:.38}),c2=mStd(0x2a2c32,{metalness:.6}),nose=mStd(0xd8d4cc,{roughness:.5});
    g.add(lathe([[0,-12],[1.6,-11],[2.4,-4],[2.4,6],[1.4,11],[0,14]],c,12));
    g.add(ext(mirror([[2.2,7],[5.2,4],[5.4,-9],[3.4,-12]]),2.6,c,.1,.5));
    g.add(ext(mirror([[5,1],[11.6,-7],[11.6,-9.4],[5,-7.6]]),.8,c,.2,.3));
    g.add(ext(mirror([[4,-8.6],[8.4,-11.4],[8.4,-12.8],[4,-12.4]]),.6,c2,.4,.2));
    for(const s of[-1,1]){g.add(box(3.2,4.4,2.8,c2,s*4.3,5.2,.4));g.add(box(2.8,.4,2.4,blk,s*4.3,7.5,.4));
      g.add(fin([[0,-3],[5.4,-9],[5.8,-12.6],[0,-11.6]],.7,c2,s*4.2,1.6,s*.18));
      nozzle(g,s*2.1,-12.4,1.7,2.4,mEmi(0xffa040,2),0x4a4c52);missile(g,s*8.6,-3.4,-1.2,8.6,.6,0xe8e8e2,0xc8302c);
      g.add(rbox(1.2,3,.2,blk,s*7.2,-5.6,.75,s*-.85))}
    g.add(cone(1.4,3.2,nose,0,15.6,0,10));canopy(g,0,7.8,2.2,1.2,3,1.1,0x3a2a10,c2);g.add(box(.6,10,.3,mEmi(0xff9a30,2.2),0,-2,2.7));
    lines(g,pl,1,[[5,-7.4,11.4,-9.2,.15],[-5,-7.4,-11.4,-9.2,.15]]);
  }else if(kind==='fighter'){ // Viper: stealth air-superiority fighter
    const c=mSkin(E.fighter,{metalness:.55,roughness:.35}),c2=mStd(0x221c2e,{metalness:.6}),vio=mEmi(0xb070ff,2.4),tr=mStd(sh3(E.fighter,1.3),{metalness:.6});
    g.add(ext(mirror([[0,18],[2.2,14],[3.8,9],[6.8,4],[18.6,-8.6],[18.6,-11.2],[9,-10],[7.6,-14.6],[3,-13],[0,-14]]),2.4,c,0,.7));
    g.add(blob(1,3.2,10,1.6,mStd(sh3(E.fighter,.9),{metalness:.6,roughness:.3}),0,2,1.6,2));
    for(const s of[-1,1]){g.add(fin([[0,-4],[6,-10],[6.6,-13.6],[0,-12]],.8,c2,s*4.6,1.8,s*.5));
      g.add(box(3,.5,1.6,blk,s*4.2,8.6,.8));g.add(box(3.6,2,.6,c2,s*1.8,-14.2,.3));g.add(box(3,.5,.4,vio,s*1.8,-15.2,.4));
      lines(g,tr,1.25,[[s*7,3.4,s*18.2,-8.2,.3],[s*3.4,-13.2,s*7.4,-14.2,.25]]);
      insig(s*11,-6,1.3,1.5);g.add(box(.8,.6,.4,vio,s*18.6,-9.8,1.3));
      lines(g,mStd(sh3(E.fighter,.65)),1.3,[[s*6,-3,s*9,-5,.18],[s*9,-5,s*6,-7,.18],[s*6,-7,s*9,-9,.18]])}
    canopy(g,0,9.6,2.8,1.6,4.4,1.5,0x4a2a10,c2);g.add(box(.3,5,.3,tr,0,-6,2.8));
  }else if(kind==='bomber'){ // Titan: swing-wing heavy bomber with four engines
    const c=mSkin(0x3a3f47,{metalness:.55,roughness:.45}),c2=mStd(0x2a2e34,{metalness:.6}),light=mStd(0x4c525c,{metalness:.5});
    g.add(lathe([[0,-38],[3,-36],[5,-24],[5.6,0],[5.4,20],[4,32],[2,38],[0,40]],c,16));
    g.add(ext(mirror([[4,24],[10,12],[13,0],[12,-6],[5,-6]]),3.4,c,.4,.8));
    g.add(ext(mirror([[11,4],[42,-14],[42,-18],[11,-6]]),1.6,c,.8,.5));
    g.add(ext(mirror([[4,-26],[16,-34],[16,-37],[4,-35]]),1.2,c2,1.6,.4));
    g.add(fin([[0,-22],[9,-33],[9.6,-38],[0,-37]],1.2,c2,0,3.4,0));
    for(const s of[-1,1]){const nx=s*8.4;g.add(ext(rrShape(7.4,15,2),3.4,light,-1.4,.6).translateX(nx).translateY(-8));
      for(const ex of[-1.8,1.8]){nozzle(g,nx+ex,-16.6,1.4,2,mEmi(0xff7a30,1.6),0x5a5e66);g.add(disc(1.3,blk,nx+ex,1,0,12))}
      g.add(blob(1.2,1,1,1,red,s*42,-16,1.6,0));insig(s*28,-10,2,2.2);
      for(let i=0;i<4;i++)g.add(box(.5,1.6,.3,mStd(E.trim),s*(20+i*5),-8.6-i*2,2.2));
      lines(g,pl,2.5,[[s*12,-5.4,s*41,-17,.25],[s*12,2,s*40,-13.4,.2]])}
    for(let i=0;i<5;i++)g.add(box(.9,.6,.4,mGlass(0x5a1a1a),-2.2+i*1.1,31,5));
    g.add(box(4,9,.3,mStd(0x15171a),0,8,6.8));g.add(box(4,6,.3,mStd(0x15171a),0,-12,6.4));
  }else if(kind==='heli'){
    if(!v){ // Wasp: tandem-seat attack helicopter
      const c=mCamo(E.heli[0],{metalness:.35,roughness:.55}),c2=mStd(sh3(E.heli[0],.75),{metalness:.4});
      g.add(lathe([[0,-9],[3.4,-7],[4.2,0],[3.6,6],[2.6,10],[1.2,13],[0,13.6]],c,12));
      g.add(cyl(1.1,22,c,0,-19,1.2,10));g.add(ext([[-.6,-27],[.6,-27],[.6,-33],[-.6,-33]],4,c2,1.6,.3));
      g.add(ext(mirror([[.6,-28.6],[5.4,-29.6],[5.4,-31.4],[.6,-31]]),.6,c2,1.2,.2));g.add(disc(3,mStd(0x202020,{transparent:true,opacity:.6}),1.4,-31,3.2,16).rotateY(Math.PI/2));
      g.add(ext(mirror([[3.4,1.6],[11.6,1.2],[11.6,-2],[3.4,-2.4]]),1,c2,.2,.3));
      for(const s of[-1,1]){g.add(cyl(1.7,7,mStd(0x3a3e36,{metalness:.5}),s*3.8,-2.4,3,10));g.add(disc(1.6,blk,s*3.8,1.1,3,10));g.add(disc(1.2,mEmi(0xff6a30,1.2),s*3.8,-6,3,10));
        g.add(cyl(1.4,6,mStd(0x4a4e44,{metalness:.5}),s*9.2,-.2,-1,10));for(let i=0;i<5;i++)g.add(disc(.3,blk,s*9.2+Math.cos(i*1.26)*.75,2.85,-1+Math.sin(i*1.26)*.75,6));
        for(const dx of[-.8,.8])missile(g,s*6.4+dx,-.6,-1.6,5,.4,0x4a5040,0xc8302c);g.add(box(.6,.6,.4,s<0?mEmi(0xff2a2a,3):mEmi(0x2aff6a,3),s*11.8,-.4,.6))}
      g.add(blob(1,1.6,2.4,1.4,mGlass(0x203018),0,9.6,1.6,1));g.add(blob(1,1.8,2.6,1.6,mGlass(0x203018),0,5,2.4,1));
      g.add(blob(1.4,1,1,1,mStd(0x202428,{metalness:.7}),0,13.4,-1,1));g.add(cyl(.3,4,gun,0,14.6,-1.4,6));
      g.add(cyl(1.3,1.6,blk,0,-1,5.6,12));insig(0,-14,2.2,1.2);for(const y of[-22,-25])g.add(box(2.4,1,.3,mStd(E.trim),0,y,2.4));
    }else{ // Hammer: heavy assault gunship
      const c=mCamo(E.heli[1],{metalness:.4,roughness:.5}),c2=mStd(0x2c3036,{metalness:.5});
      g.add(lathe([[0,-12],[5,-9],[6.4,0],[5.6,8],[4,13],[1.6,16],[0,16.6]],c,14));
      g.add(cyl(1.5,24,c,0,-22,1.6,10));g.add(ext([[-.8,-31],[.8,-31],[.8,-38],[-.8,-38]],5,c2,2,.3));
      g.add(ext(mirror([[.8,-33],[7,-34],[7,-36],[.8,-35.6]]),.7,c2,1.6,.2));g.add(disc(3.6,mStd(0x202020,{transparent:true,opacity:.6}),1.6,-36,3.6,16).rotateY(Math.PI/2));
      g.add(ext(mirror([[5.6,3],[15.6,1],[15.6,-2.6],[5.6,-3]]),1.2,c2,.4,.35));
      for(const s of[-1,1]){g.add(cyl(2.2,10,mStd(0x34383e,{metalness:.5}),s*4.6,-1,4.4,12));g.add(disc(2.1,blk,s*4.6,4,4.4,12));g.add(disc(1.6,mEmi(0xff6a30,1.3),s*4.6,-6,4.4,12));
        for(const px of[9,13]){g.add(cyl(1.5,6,mStd(0x3a3e42,{metalness:.5}),s*px,-.6,-1,10));for(let i=0;i<6;i++)g.add(disc(.3,blk,s*px+Math.cos(i*1.05)*.85,2.45,-1+Math.sin(i*1.05)*.85,6))}
        for(let i=0;i<4;i++)g.add(box(1.2,1.2,.3,mGlass(0x203040),s*5.2,4-i*2.4,3))}
      g.add(blob(1,2.6,3,2,mGlass(0x203040),0,11,2,1));g.add(blob(1,2.2,2.4,1.8,mGlass(0x203040),0,14,.6,1));
      g.add(blob(1.8,1,1,1,mStd(0x202428,{metalness:.7}),0,16.4,-1.4,1));for(const dx of[-.6,.6])g.add(cyl(.32,6,gun,dx,18.4,-1.6,6));
      g.add(cyl(1.6,2,blk,0,-1,6.6,12));insig(0,-17,2.4,1.6);for(const y of[-25,-28])g.add(box(3,1.1,.3,mStd(E.trim),0,y,3))}
  }else if(kind==='tank'){ // hull of a modern main battle tank
    const base=E.tank[v?1:0],c=mCamo(base),cd=mStd(sh3(base,.7),{metalness:.4,roughness:.6}),tk=mStd(0x1c1e20,{metalness:.5,roughness:.75});
    for(const s of[-1,1]){g.add(ext(rrShape(4.8,28,1.8),3,tk,-.6,.3).translateX(s*9.6));for(let i=0;i<15;i++)g.add(box(5,.45,.3,mStd(0x34363a),s*9.6,-13.2+i*1.9,1));
      for(let i=0;i<5;i++){const sk=box(2.2,4.9,1.6,i%2?c:mCamo(sh3(base,.92)),s*10.9,-9.8+i*5.1,2.4);g.add(sk);g.add(box(2.3,.2,1.7,cd,s*10.9,-12.3+i*5.1,2.45))}
      g.add(box(1.8,1,1,mStd(0xfff2c0,{emissive:0xfff2c0,emissiveIntensity:.6}),s*6,13.4,2.2));g.add(box(2.4,1.6,1.4,cd,s*5.4,-12.8,2.8));
      g.add(box(2.6,3.4,1.4,mStd(0x4a4e3a),s*6.6,-3,3.6));g.add(cyl(.9,3.2,mStd(0x3a3e30),s*6.6,-9.4,3.6,8).rotateZ(Math.PI/2))}
    g.add(ext(rrShape(15,27,2.2),3.4,c,0,.5));const gl=box(14,4,1.4,c,0,11.6,2.6);gl.rotation.x=-.42;g.add(gl);
    for(let i=0;i<6;i++)g.add(box(10,.5,.3,tk,0,-6.4-i*1.25,3.6));g.add(box(11,7.4,.25,mStd(sh3(base,.8)),0,-9.6,3.45));
    for(let i=0;i<3;i++)g.add(box(3.6,1.2,.6,mStd(0x2c2e30),-4.4+i*4.4,13.8,1.6));
    g.add(disc(1.2,cd,-3.6,9,3.5,10));g.add(box(2.6,.5,.5,mGlass(0x2a4a5a),-3.6,10.4,3.7));
    if(v)for(let i=0;i<4;i++)for(const s of[-1,1])g.add(box(2.2,2.6,1.2,mStd(sh3(base,1.1),{metalness:.3}),s*5.4,8.4-i*3,4.1));
  }else if(kind==='tankTur'){ // angular wedge turret, long gun with thermal sleeve and muzzle brake
    const base=sh3(E.tankTur[v?1:0],.86),c=mCamo(base),cl=mCamo(sh3(base,1.06)),cd=mStd(sh3(base,.62),{metalness:.3,roughness:.7});
    g.add(ext(mirror([[0,11.6],[2.4,10.8],[6.2,5],[6.8,3],[6.8,-6.4],[5.2,-8.6],[0,-8.6]]),3.4,c,2.6,.25));
    g.add(ext(mirror([[0,3.4],[5.4,3.4],[5.4,-5.6],[4.2,-7],[0,-7]]),.4,cl,4.6,.15));
    for(const s of[-1,1]){g.add(ext([[0,11.4],[s*2.3,10.7],[s*6,5.1],[s*5,4.2],[0,9.2]],.5,cd,4.5,.1));
      g.add(box(.3,8.6,.5,mStd(0x1a1c1e),s*6.6,-1.4,4.4));
      for(let i=0;i<4;i++)g.add(cyl(.38,1.5,gun,s*6.9,2.4-i*.95,4.4,6).rotateZ(s*1.2))}
    const r1=v?.95:.75;g.add(box(3.8,2.4,2.4,cd,0,10.4,3.4));g.add(cyl(r1*1.35,6,gun,0,14,3.4,10));
    for(let i=0;i<3;i++)g.add(cyl(r1*1.18,1,mStd(0x3a3d34,{metalness:.5}),0,13+i*2.4,3.4,10));
    g.add(cyl(r1,13,gun,0,22,3.4,10));g.add(box(r1*3.4,2.2,r1*2.6,gun,0,28.6,3.4));for(const s of[-1,1])g.add(box(.3,1.4,r1*2,blk,s*r1*1.7,28.6,3.4));
    g.add(box(2.4,2,1.6,blk,-3.4,1.4,5.6));g.add(box(2,.6,1.2,mGlass(0x3a6a8a),-3.4,2.5,5.8));
    g.add(disc(1.5,cd,2.8,-1.4,5,12));g.add(box(1.4,1.4,1.2,blk,2.8,-1.4,5.8));g.add(cyl(.18,4,gun,2.8,1.2,6.2,5));
    const bk=mStd(0x2e3028,{metalness:.4});g.add(box(11,3.6,1.4,bk,0,-10,3.6));for(let i=0;i<5;i++)g.add(box(.25,3.6,1.5,blk,-4.6+i*2.3,-10,3.65));
    g.add(box(2.6,2,1.2,mStd(0x5a5a3a),-2.6,-10,4.6));g.add(box(2.2,2,1.1,mStd(0x4a5236),2.4,-10,4.5));
    g.add(cyl(.09,10,blk,-5.4,-7,9,4).rotateX(Math.PI/2.3));g.add(cyl(.09,8,blk,5.4,-7,8,4).rotateX(Math.PI/2.3));
    if(v){g.add(cyl(r1*.5,10,gun,2.2,16,3.6,8));for(let i=0;i<3;i++)for(const s of[-1,1])g.add(box(2,2,1,mStd(sh3(base,1.1)),s*(3.2+i*1.3),6.6-i*2.2,5.2))}
  }else if(kind==='truck'){ // Mule: 8x8 military cargo truck
    const c=mCamo(E.truck[0],{metalness:.3,roughness:.6}),cv=mStd(E.truck[1],{roughness:.95,map:txCamo(1/14)}),tk=mStd(0x161616,{roughness:.85});
    g.add(box(8.6,27,1.2,tk,0,0,.6));for(const s of[-1,1])for(const y of[10.2,6.6,-4.8,-8.6])g.add(cyl(1.7,1.6,tk,s*4.6,y,1.2,12).rotateZ(Math.PI/2));
    g.add(ext(rrShape(8.8,7.4,1.4),4.4,c,2.6,.5).translateY(9.4));g.add(box(8,2.4,1.6,c,0,13.4,1.9));g.add(box(7.4,1.1,1.4,mGlass(0x2a3a4a),0,12.6,4.2));
    g.add(box(6.6,4,.4,mStd(sh3(E.truck[0],1.15)),0,9.2,5.1));g.add(disc(1.1,tk,1.8,8.6,5.3,10));
    for(const s of[-1,1]){g.add(box(.6,.8,.8,tk,s*4.8,12,3.8));g.add(box(1.6,.8,.8,mStd(0xfff2c0,{emissive:0xfff2c0,emissiveIntensity:.5}),s*2.8,14.6,1.8));g.add(box(1.2,3,1.6,mStd(0x3a3e30),s*4.6,5,2.4))}
    const cvm=new THREE.Mesh(new THREE.CylinderGeometry(4.7,4.7,16.4,10,1,false,-Math.PI/2,Math.PI),cv);cvm.position.set(0,-3.8,1.6);g.add(cvm);
    for(let i=0;i<6;i++)g.add(box(9.6,.4,.5,mStd(0x2a3020),0,-11.2+i*3,6.25));g.add(box(.5,16,.3,mStd(0x2a2a20),0,-3.8,6.3));
    g.add(box(8.6,.9,2.2,mStd(sh3(E.truck[0],.7)),0,-12.4,1.8));
  }else if(kind==='boat'){ // Pike: stealth corvette with VLS, mast and helideck
    const hc=mSkin(0x5a646e,{metalness:.45,roughness:.45}),dkc=mStd(0x3c4248,{roughness:.9,map:txCamo(1/6)}),sc=mSkin(E.boat,{metalness:.45,roughness:.4}),dk=mStd(0x22262c);
    g.add(ext(mirror([[0,19],[2.6,14],[5.4,6],[5.8,-10],[5.4,-16],[0,-16.4]]),3.4,hc,0,.6));
    g.add(ext(mirror([[0,17.4],[2.2,13.6],[4.7,6],[5,-9.6],[4.6,-15.4],[0,-15.6]]),.3,dkc,1.9,.1));
    g.add(ext(mirror([[0,4],[3.6,2.4],[4,-6],[3.4,-8.6],[0,-8.6]]),3.4,sc,3.4,.5));g.add(ext(mirror([[0,2.4],[2.4,1.4],[2.6,-4.4],[0,-5.4]]),2.6,sc,6.4,.4));
    g.add(box(4.8,.7,.6,mGlass(0x203a5a),0,2.6,5.6));for(const s of[-1,1])g.add(box(.5,4.4,.8,mGlass(0x203a5a),s*3.7,-1.4,5.2));
    g.add(cone(1.8,4.4,sc,0,-1.4,9.6,4,Math.PI/2,0));g.add(box(.3,3,.3,dk,0,-1.4,12.4));for(let i=0;i<4;i++){const p=box(1.4,.2,1.2,mStd(0x8a929c),Math.cos(i*1.57+.78)*1.2,-1.4+Math.sin(i*1.57+.78)*1.2,9.8);p.rotation.z=i*1.57+.78;g.add(p)}
    for(let r=0;r<2;r++)for(let i=0;i<4;i++)g.add(box(1.1,1.1,.3,dk,-1.8+i*1.2,12.4-r*1.4,2.15));
    g.add(blob(1.1,1,1,1,mStd(0xe8e8e4),0,-8,7.4,1));
    for(const s of[-1,1]){const m=box(1.4,4.4,1.2,mStd(0x7a8086),s*2.6,-7.2,4.4);m.rotation.x=.4;g.add(m);g.add(ext(rrShape(1.6,4.4,.6),1,mStd(0xff7a30),2.4,.2).translateX(s*4.8).translateY(-3.4))}
    g.add(disc(3.6,mStd(0x2a2e34),0,-12.4,2.2,20));const hr=new THREE.Mesh(new THREE.TorusGeometry(2.8,.18,4,20),mStd(0xf2c230));hr.position.set(0,-12.4,2.35);g.add(hr);
    lines(g,mStd(0xf2f2f2),2.4,[[-1,-11.4,-1,-13.4,.25],[1,-11.4,1,-13.4,.25],[-1,-12.4,1,-12.4,.25]]);
    g.add(blob(.6,1,1,1,red,0,-16,2.2,0));lines(g,dk,2.1,[[4.8,6,5,-9],[-4.8,6,-5,-9]]);
  }else if(kind==='fac'){ // Stingray: fast attack craft, twin cannon forward, missile canisters aft
    const hc=mSkin(0x6a747e,{metalness:.45,roughness:.45}),dk=mStd(0x2e3238,{roughness:.9}),sc=mSkin(E.boat,{metalness:.45,roughness:.4});
    g.add(ext(mirror([[0,15],[1.6,11],[3.4,4],[3.6,-9],[3.2,-13],[0,-13.2]]),2.4,hc,0,.5));
    g.add(ext(mirror([[0,13.6],[1.2,10.6],[2.8,4],[3,-8.6],[2.6,-12.4],[0,-12.5]]),.3,dk,1.6,.1));
    g.add(ext(mirror([[0,3],[2.2,1.6],[2.4,-4],[0,-4.6]]),2.2,sc,1.9,.4));g.add(box(3.6,.6,.5,mGlass(0x203a5a),0,2.2,4));
    g.add(blob(1.3,1,1,.8,mStd(0x9aa2aa,{metalness:.5}),0,8,2.6,1));for(const x of[-.5,.5])g.add(cyl(.28,5,gun,x,11,2.8,6));
    for(const s of[-1,1]){const m=box(1.3,5,1.2,mStd(0x7a8086),s*1.9,-8,2.6);m.rotation.x=.3;g.add(m)}
    g.add(box(.25,2.4,.25,dk,0,-1,6));g.add(blob(.5,1,1,1,red,0,-13,1.6,0));
  }else if(kind==='dd'){ // Trident: guided-missile destroyer, two gun mounts (drawn separately), VLS, mast, helideck
    const hc=mSkin(0x5e6872,{metalness:.45,roughness:.45}),dkc=mStd(0x3a4046,{roughness:.9,map:txCamo(1/6)}),sc=mSkin(E.boat,{metalness:.45,roughness:.4}),dk=mStd(0x22262c);
    g.add(ext(mirror([[0,40],[3,32],[7,20],[8,0],[7.6,-28],[6.6,-35],[0,-35.4]]),5,hc,0,.8));
    g.add(ext(mirror([[0,38],[2.6,31],[6.2,19.6],[7,0],[6.6,-27],[5.8,-34],[0,-34.4]]),.3,dkc,2.9,.1));
    g.add(ext(mirror([[0,9],[5,7],[5.4,-12],[4.6,-15],[0,-15]]),4.4,sc,3.2,.6));g.add(ext(mirror([[0,6],[3.6,4.6],[3.8,-6],[0,-7]]),3.4,sc,7.6,.5));
    g.add(box(8,1,.8,mGlass(0x203a5a),0,5.8,8.6));g.add(cone(2.4,6,sc,0,-2,12.6,4,Math.PI/2,0));g.add(box(.4,4,.4,dk,0,-2,16));
    const ant=box(7,1,2,mStd(0xc8ccd2,{metalness:.4}),0,-2,14.5);g.add(ant);
    for(let r=0;r<3;r++)for(let i=0;i<4;i++)g.add(box(1.6,1.6,.3,dk,-2.7+i*1.8,17-r*2,3.05));
    for(let r=0;r<2;r++)for(let i=0;i<4;i++)g.add(box(1.6,1.6,.3,dk,-2.7+i*1.8,-17-r*2,3.05));
    g.add(blob(1.6,1,1,1,mStd(0xe8e8e4),0,-9,10,1));g.add(cyl(1.6,4,dk,0,-6,10,10).rotateX(Math.PI/2));
    g.add(disc(5.2,mStd(0x2a2e34),0,-29.5,3.1,22));lines(g,mStd(0xf2f2f2),3.25,[[-1.4,-28,-1.4,-31,.3],[1.4,-28,1.4,-31,.3],[-1.4,-29.5,1.4,-29.5,.3]]);
    for(const s of[-1,1]){g.add(ext(rrShape(2,5,.8),1.4,mStd(0xff7a30),3.2,.2).translateX(s*6.6).translateY(-6));g.add(blob(.6,1,1,1,red,s*7.6,30,1.4,0))}
    lines(g,dk,2.95,[[7.4,18,7.8,-26],[-7.4,18,-7.8,-26]]);
  }else if(kind==='sub'){ // Barracuda: attack submarine with sail, dive planes and cross rudders
    const hc=mStd(0x23272c,{metalness:.35,roughness:.6}),hc2=mStd(0x30353b,{metalness:.35,roughness:.55}),dk=mStd(0x14161a);
    g.add(blob(4,1,6.2,.8,hc,0,0,1.2,2));g.add(blob(3.4,1,5.6,.6,hc2,0,1,2.6,2));
    g.add(ext(mirror([[0,9],[1.3,7.6],[1.4,1],[0,0]]),5,hc,2.4,.4));for(const s of[-1,1]){g.add(box(5,1.4,.4,hc,s*3,6.4,6.4))}
    for(const s of[-1,1]){g.add(box(.5,4,3.6,hc,s*3,-22,1.4));g.add(box(6,.5,.6,hc,0,-22.4,1.4))}
    for(let i=0;i<6;i++)g.add(box(1.2,1.2,.2,dk,(i%2?1:-1)*1.1,-4-Math.floor(i/2)*2.6,3.3));
    g.add(box(.25,.25,3,mStd(0x9aa2aa),0,8,8.6));g.add(blob(.5,1,1,1,red,0,9,6.6,0));
  }else if(kind==='bTur'){const t=mSkin(0x9aa2aa,{metalness:.55,roughness:.35});g.add(cyl(2.8,.6,blk,0,0,-.4,14).rotateX(Math.PI/2));
    g.add(ext(mirror([[0,3.6],[2.4,2.6],[3,-1],[2.4,-2.8],[0,-2.8]]),2,t,0,.5));g.add(cyl(.5,8,gun,0,6.6,.4,8));g.add(cyl(.7,1.2,gun,0,10.2,.4,8));g.add(box(.7,.6,.5,mGlass(0x3a6a8a),1.4,1.2,1.2))}
  else if(kind==='aaBase'){const con=mStd(0x8a877e,{metalness:.05,roughness:.9}),hb=mStd(0xa89a72,{roughness:1});
    g.add(slab(ngon(8,12.6,Math.PI/8),3,con,.8));for(let i=0;i<12;i++){const a=i/12*Math.PI*2,b=box(3.8,3.8,4.4,hb,Math.cos(a)*12.6,Math.sin(a)*12.6,2.6);b.rotation.z=a;g.add(b)}
    g.add(disc(9,mStd(0x5e5c55,{roughness:.9}),0,0,1.6,20));for(const[x,y]of[[-9,6],[8,-8]]){g.add(box(2.4,1.6,1.2,mStd(0x4a5236),x,y,2.4));g.add(box(2.4,.3,1.25,mStd(0xd8b030),x,y,2.6))}}
  else if(kind==='aaTop'){ // twin-cannon anti-aircraft turret with search and tracking radars
    const c=mSkin(E.aaTop,{metalness:.4,roughness:.45});g.add(ext(mirror([[0,6.2],[4.4,5.4],[6,1],[6,-5],[4,-6.6],[0,-6.6]]),4,c,3,.7));
    for(const x of[-5.4,5.4]){g.add(box(2.2,5,2.8,mStd(sh3(E.aaTop,.75)),x,2,4.4));g.add(cyl(.62,14,gun,x,11,4.6,8));g.add(cyl(.9,2.4,gun,x,18.2,4.6,8));g.add(cyl(1,2,gun,x,5,4.6,8))}
    const ant=box(8,1.2,2.6,mStd(0xc8ccd2,{metalness:.4}),0,-6.8,8.2);ant.rotation.x=-.5;g.add(ant);for(let i=0;i<5;i++)g.add(box(.25,1.3,2.7,blk,-3.2+i*1.6,-6.8,8.25).rotateX(-.5));g.add(box(.6,.6,3,blk,0,-6,6.6));
    g.add(blob(1.6,1,1,.8,mStd(0x30343a,{metalness:.6}),0,4.6,6.8,1));g.add(blob(1.1,1,1,1,red,0,-2.4,7.2,0));g.add(box(2.6,2,.4,mStd(E.trim),-2.6,-3.4,7))}
  else if(kind==='loco'){ // armored diesel locomotive
    const c=mSkin(E.train[0],{metalness:.55}),tr=mStd(E.train[1]);
    g.add(ext(rrShape(10.4,26,2.2),5.2,c,0,.6));g.add(ext(mirror([[0,13],[4.4,12],[5,9],[5,-12],[0,-12]]),.4,mStd(sh3(E.train[0],1.2),{metalness:.5}),5.4,.2));
    for(let i=0;i<3;i++){g.add(disc(2.1,blk,0,-6.4+i*4.8,5.9,14));g.add(disc(1.6,mStd(0x3a3e44,{metalness:.8}),0,-6.4+i*4.8,6,12));for(let k=0;k<3;k++){const b2=box(4,.35,.2,mStd(0x5a5e66),0,-6.4+i*4.8,6.1);b2.rotation.z=k*1.05;g.add(b2)}}
    g.add(box(8.6,4.6,1.4,c,0,9.6,6.4));g.add(box(7.4,1,.5,mGlass(),0,11.6,6.9));for(const s of[-1,1])g.add(box(.5,2.6,.6,mGlass(),s*4.2,9.6,6.6));
    for(const y of[5,-1])g.add(box(10.8,1.2,.5,tr,0,y,3));g.add(box(1.8,1,1,mStd(0xfff2c0,{emissive:0xfff2c0,emissiveIntensity:.9}),0,13.2,2));g.add(box(10,1.2,1.2,mStd(E.trim),0,12.8,.6))}
  else if(kind==='wagon'){const c=mSkin(E.train[1],{roughness:.6}),fr=mStd(0x2a2c30,{metalness:.5});g.add(box(10.4,23.6,1.2,fr,0,0,.6));
    g.add(ext(rrShape(9.6,22,.8),5,c,1.2,.3));for(let i=-10;i<=10;i+=1.4)g.add(box(9.8,.3,.2,mStd(sh3(E.train[1],.7)),0,i,6.3));
    g.add(box(1.2,22,.25,mStd(E.trim),0,0,6.5));g.add(box(3,4,.3,mStd(0x2a2e34),2.6,0,6.6))}
  else if(kind==='flak'){const fr=mSkin(0x34383e,{metalness:.5});g.add(ext(rrShape(10,23,1),2,fr,0,.3));
    for(let i=0;i<14;i++){const a=i/14*Math.PI*2;g.add(blob(1.4,1.1,.8,.7,mStd(0xa89a72,{roughness:1}),Math.cos(a)*4.6,Math.sin(a)*4.6,1.6,0).rotateZ(a))}
    for(const y of[-9,9]){g.add(box(7,3,2.2,mCamo(0x4a5236),0,y,2));g.add(box(7.4,.6,.3,mStd(E.trim),0,y,3.2))}}
  else if(kind==='core'){const c=mStd(0x36414c,{metalness:.65,roughness:.35});
    const d=new THREE.Mesh(new THREE.CylinderGeometry(42,46,14,24),c);d.rotation.x=Math.PI/2;g.add(d);
    g.add(new THREE.Mesh(new THREE.TorusGeometry(40,3,6,32),mStd(0x55636e,{metalness:.7})).translateZ(7));
    for(let i=0;i<8;i++){const a=i/8*Math.PI*2+.2,p=box(14,9,4,mStd(0x46525c,{metalness:.6}),Math.cos(a)*33,Math.sin(a)*33,8);p.rotation.z=a+Math.PI/2;g.add(p);
      const vnt=box(10,1,.6,mStd(0x15191d),Math.cos(a)*33,Math.sin(a)*33,10.2);vnt.rotation.z=a+Math.PI/2;g.add(vnt);g.add(blob(.9,1,1,1,red,Math.cos(a+.4)*40,Math.sin(a+.4)*40,8,0))}
    const s=new THREE.Mesh(new THREE.CylinderGeometry(27,27,4,24),mStd(0x0a0d10));s.rotation.x=Math.PI/2;s.position.z=8;g.add(s);
    for(const x of[-30,30])g.add(blob(5,1,1,.6,mEmi(0x68d8ff,1.8),x,-30,4));
  }else if(kind==='pod'){g.add(new THREE.Mesh(new THREE.IcosahedronGeometry(18,1),mStd(0x48565f,{metalness:.65})));g.add(new THREE.Mesh(new THREE.TorusGeometry(12,1.8,6,20),mEmi(0xff3355,1.6)).translateZ(12))}
  else if(kind==='podGun'){const gn=mStd(0x1e252b,{metalness:.8});g.add(cyl(3.2,22,gn,0,13,0));g.add(box(8,4,6,gn,0,24,0))}
  else if(kind==='tent'){g.add(new THREE.Mesh(new THREE.IcosahedronGeometry(8,1),mStd(0x3a3446,{metalness:.7,roughness:.3})))}
  return g;
}
// ---- boss hardware (bodies face DOWN the screen = model -Y; turrets/aimed parts point model +Y) ----
function mkBossModel(kind){
  const g=new THREE.Group(),red=mEmi(0xff3344,2.4),dk=mStd(0x1e2228,{metalness:.6}),pl=mStd(0x101216,{roughness:.7});
  const ring=(r,t,mat,x,y,z)=>{const m=new THREE.Mesh(new THREE.TorusGeometry(r,t,6,Math.max(12,r|0)),mat);m.position.set(x,y,z);return m};
  const plate=(r,h,mat,x,y,z,seg=24)=>{const m=new THREE.Mesh(new THREE.CylinderGeometry(r,r*1.04,h,seg),mat);m.rotation.x=Math.PI/2;m.position.set(x,y,z);return m};
  switch(kind){
  case 'dreadHull':{const c=mStd(0x4a5560,{metalness:.55}),c2=mStd(0x5e6a74,{metalness:.5}),c3=mStd(0x3a444e,{metalness:.6});
    g.add(slab(rrShape(118,150,28),8,mStd(0x1c2024,{metalness:.4}),3,-3));g.add(slab(rrShape(104,136,22),10,c,2,2));g.add(slab(rrShape(82,100,12),2,c2,1,8));
    lines(g,pl,9.4,[[-41,-20,41,-20,.6],[-41,10,41,10,.6],[0,-50,0,30,.6],[-20,-50,-20,30,.4],[20,-50,20,30,.4]]);
    for(let i=0;i<7;i++)g.add(box(8,4,1,mStd(i%2?0x15161a:0xe0b030),-24+i*8,-62,7.5));
    g.add(box(50,30,16,c3,0,46,14));for(let i=0;i<7;i++)g.add(box(5,1,3,mGlass(0x2a4a6a),-18+i*6,30.6,18));
    g.add(box(1.4,1.4,18,dk,16,54,30));g.add(plate(6,1,c2,-14,54,23));g.add(disc(9,mEmi(0xff6a3a,1.8),0,46,22.5));g.add(ring(10,1.2,dk,0,46,22.5));
    for(const s of[-1,1]){g.add(disc(15,mStd(0x15171a),s*30,70,5));g.add(ring(15,2.4,c3,s*30,70,6));g.add(blob(3,1,1,1,dk,s*30,70,7,0));
      for(let i=0;i<4;i++)g.add(box(4,22,6,c3,s*52,-45+i*28,4));g.add(blob(1.4,1,1,1,red,s*54,-66,6,0))}
    break}
  case 'dTur':{g.add(plate(13,5,mStd(0x55606a,{metalness:.6}),0,0,2,10));g.add(blob(1,10,10,5,mStd(0x66727c,{metalness:.6}),0,0,5,1));
    for(const x of[-4,4]){g.add(cyl(1.6,18,dk,x,12,6,8));g.add(box(4,4,3,dk,x,21,6))}g.add(blob(2.6,1,1,1,red,0,-5,9,0));break}
  case 'scBody':{const c=mStd(0xb87e3a,{metalness:.3,roughness:.45}),c2=mStd(0x6a4220,{metalness:.3});
    g.add(blob(1,24,18,10,c,0,-36,6,1));g.add(slab(mirror([[0,-56],[14,-54],[24,-44],[22,-34],[0,-30]]),2,c2,.6,14));
    for(let i=0;i<5;i++){g.add(blob(1,30-i*3,10,11-i,c,0,-14+i*14,6,1));g.add(box(52-i*6,1.6,2,c2,0,-8+i*14,15-i))}
    for(const s of[-1,1]){for(let i=0;i<3;i++)g.add(blob(1.7,1,1,1,red,s*(4+i*4),-50+i*2,12,0));g.add(cone(2.2,9,c2,s*8,-58,8,6,0,0).rotateX(Math.PI))}
    break}
  case 'scLeg':{const c=mStd(0x9a6630,{metalness:.3});g.add(slab(rrShape(8,40,3),6,c,1));g.add(blob(5,1,1,1,mStd(0x6a4220),0,-20,1,1));g.add(cone(3,8,mStd(0x3a2410),0,23,0,5));break}
  case 'scClaw':{const c=mStd(0xc88a40,{metalness:.35});g.add(blob(1,12,16,8,c,0,10,4,1));
    g.add(slab([[-11,4],[-15,-14],[-9,-30],[-4,-27],[-7,-13],[-2,-2]],6,c,1,4));g.add(slab([[11,4],[15,-14],[9,-30],[4,-27],[7,-13],[2,-2]],6,c,1,4));
    for(let i=0;i<3;i++){g.add(box(1.4,3,2,mStd(0xf0e0c0),-5,-8-i*6,6));g.add(box(1.4,3,2,mStd(0xf0e0c0),5,-8-i*6,6))}break}
  case 'scTail':{g.add(blob(1,10,9,7,mStd(0xa87034,{metalness:.3}),0,0,0,1));g.add(box(16,1.4,2,mStd(0x5a3818),0,0,6));break}
  case 'scSting':{g.add(blob(1,9,11,8,mStd(0xb87e3a,{metalness:.3}),0,-4,0,1));g.add(cone(3.2,16,mStd(0x2a1a10,{metalness:.5}),0,12,2,6));g.add(blob(2.4,1,1,1,red,0,4,6,0));break}
  case 'thBody':{const c=mStd(0x5a6044,{metalness:.4}),c2=mStd(0x48503a,{metalness:.4});
    g.add(lathe([[0,-92],[12,-88],[18,-72],[19,-40],[19,70],[15,86],[0,90]],c,12));
    for(const s of[-1,1]){g.add(blob(1,8,42,8,c2,s*21,6,-2,1));for(let i=0;i<7;i++)g.add(box(1,4,3,mGlass(0x2a3a3a),s*18.6,-40+i*12,6));
      g.add(blob(1.3,1,1,1,red,s*22,-30,4,0));g.add(box(1,30,1,mStd(0xd0b040),s*12,10,17.5))}
    g.add(box(16,20,10,c2,0,-64,16));g.add(box(16,26,26,c2,0,64,18));g.add(blob(1,10,8,6,mGlass(0x2a3a3a),0,-80,8,1));
    for(const y of[-64,64])g.add(plate(6,4,dk,0,y,y>0?31:22,10));
    lines(g,pl,19.2,[[0,-40,0,52,.5],[-8,-40,-8,52,.3],[8,-40,8,52,.3]]);break}
  case 'thPod':{g.add(cyl(7,22,mStd(0x3e4434,{metalness:.5}),0,0,0,10));for(let i=0;i<6;i++){const a=i/6*6.283;g.add(disc(1.5,red,Math.cos(a)*4,11.2,Math.sin(a)*4,8).rotateX(-Math.PI/2+Math.PI/2))}
    g.add(disc(2,dk,0,11.2,0,8));g.add(box(3,8,3,dk,0,-12,3));break}
  case 'thGun':{for(let i=0;i<6;i++){const a=i/6*6.283;g.add(cyl(.9,18,mStd(0x30343a,{metalness:.85}),Math.cos(a)*2.4,8,Math.sin(a)*2.4,6))}g.add(cyl(4.4,6,dk,0,-2,0,10));g.add(blob(1.6,1,1,1,red,0,-6,3,0));break}
  case 'nwBody':{const c=mStd(0x24282e,{metalness:.65,roughness:.3}),c2=mStd(0x30353c,{metalness:.6});
    g.add(slab(mirror([[0,-52],[140,8],[140,22],[112,26],[86,12],[60,30],[30,18],[0,36]]),9,c,2.4));
    g.add(slab(mirror([[0,-40],[40,-16],[36,6],[0,12]]),2,c2,.6,5.4));
    for(let i=0;i<7;i++)g.add(box(4,1.4,1.2,mGlass(0x5a1a1a),-12+i*4,-40,6.6));
    for(const s of[-1,1]){lines(g,mEmi(0xff3344,2),6,[[s*4,-50,s*70,-12,.7],[s*70,-12,s*138,10,.7]]);g.add(blob(2,1,1,1,red,s*139,16,3,0));
      lines(g,pl,6,[[s*10,-6,s*30,-6,.4],[s*10,14,s*30,14,.4],[s*10,-6,s*10,14,.4],[s*30,-6,s*30,14,.4],[s*50,0,s*120,18,.3]])}
    break}
  case 'nwEng':{g.add(blob(1,9,17,6,mStd(0x1a1d22,{metalness:.7}),0,0,0,1));g.add(disc(5,mStd(0x050608),0,-14,1));g.add(cyl(5,3,mStd(0x4c5058,{metalness:.85}),0,15,0,10));g.add(disc(3.6,mEmi(0xff8a3a,2.4),0,16.6,0).rotateX(0));break}
  case 'spHead':{const c=mStd(0x8a4a2a,{metalness:.5,roughness:.35}),c2=mStd(0x5a2e18,{metalness:.5});
    g.add(blob(1,14,18,10,c,0,-2,4,1));g.add(slab(mirror([[0,22],[9,14],[11,2],[6,-4],[0,-2]]),4,c2,1,2));
    for(const s of[-1,1]){g.add(cone(2.6,14,mStd(0x2a1a10),s*9,-18,10,5,0,s*-.4).rotateX(-Math.PI/2+.3));g.add(blob(2.4,1,1,1,red,s*7,6,11,0));
      for(let i=0;i<4;i++)g.add(cone(1,3.4,mStd(0xe8e0d0),s*(3+i*1.6),20-i*2.4,0,4,Math.PI/2,0))}
    break}
  case 'spSeg':{const c=mStd(0x7a4226,{metalness:.5,roughness:.4});g.add(blob(1,15,11,9,c,0,0,0,1));g.add(ring(11,2,mStd(0x3a2010,{metalness:.6}),0,0,2));
    for(const s of[-1,1])g.add(cone(2,8,mStd(0x2a1a10),s*14,0,2,5,0,s*-Math.PI/2));g.add(cone(2.2,7,mStd(0x2a1a10),0,0,10,5,Math.PI/2,0));break}
  case 'hvDisc':{const c=mStd(0x4a2a2a,{metalness:.6,roughness:.35}),c2=mStd(0x6a3a36,{metalness:.55});
    g.add(plate(92,10,c,0,0,0,40));g.add(plate(78,4,c2,0,0,6,40));g.add(plate(42,10,mStd(0x3a2020,{metalness:.6}),0,0,8,24));
    for(let i=0;i<12;i++){const a=i/12*6.283,m=box(34,4,3,mStd(0x2a1818,{metalness:.6}),Math.cos(a)*58,Math.sin(a)*58,9);m.rotation.z=a;g.add(m)}
    for(let i=0;i<24;i++){const a=i/24*6.283;g.add(blob(1.6,1,1,1,red,Math.cos(a)*88,Math.sin(a)*88,5,0))}
    g.add(ring(42,2,mEmi(0xff4a3a,1.4),0,0,13));break}
  case 'hvBay':{g.add(slab(rrShape(26,22,4),6,mStd(0x5a3430,{metalness:.55}),1));g.add(slab(rrShape(16,10,2),2,mEmi(0xff6a3a,1.6),.3,3.4).translateY(3));g.add(box(18,2,2,dk,0,-8,4));break}
  case 'glCore':{const ice=new THREE.MeshStandardMaterial({color:0x9ad8f0,metalness:.1,roughness:.08,emissive:0x2a7aa0,emissiveIntensity:.55,flatShading:true});
    g.add(new THREE.Mesh(new THREE.IcosahedronGeometry(30,0),ice));
    for(let i=0;i<10;i++){const a=i/10*6.283,m=cone(4,18,ice,Math.cos(a)*30,Math.sin(a)*30,0,5,0,a-Math.PI/2);g.add(m)}
    g.add(new THREE.Mesh(new THREE.IcosahedronGeometry(14,0),mEmi(0x9af0ff,2)).translateZ(18));break}
  case 'glShard':{const m=new THREE.Mesh(new THREE.OctahedronGeometry(10,0),new THREE.MeshStandardMaterial({color:0xb8e8ff,metalness:.1,roughness:.1,emissive:0x3a8ab0,emissiveIntensity:.5,flatShading:true}));m.scale.set(.6,1.9,.6);g.add(m);g.add(blob(2.2,1,1,1,mEmi(0xd8ffff,2.2),0,8,4,0));break}
  case 'lvHull':{const c=mStd(0x6a6458,{metalness:.35,roughness:.55}),c2=mStd(0x4e4a40,{metalness:.45});
    g.add(lathe([[0,-112],[16,-106],[34,-80],[42,-40],[44,0],[42,50],[34,86],[18,106],[0,112]],c,14));
    for(let i=-4;i<=4;i++)g.add(ring(Math.sqrt(Math.max(0,44*44-(i*24)*(i*24)*.6)),1.4,c2,0,i*24,0).rotateX(Math.PI/2));
    for(const s of[-1,1]){g.add(slab([[s*30,80],[s*58,110],[s*56,118],[s*24,104]],3,c2,.8));g.add(blob(1.4,1,1,1,red,s*57,114,1,0))}
    g.add(slab([[-3,80],[3,80],[3,120],[-3,120]],1,c2,.5,30));
    g.add(box(30,56,10,mStd(0x3e3a32,{metalness:.5}),0,10,40));for(let i=0;i<8;i++)g.add(box(1,4,3,mGlass(0x2a3a4a),-15.6,-12+i*6,43));
    for(const s of[-1,1])g.add(disc(9,dk,s*16,116,8));break}
  case 'rpBody':{const c=mStd(0x16171c,{metalness:.7,roughness:.25});
    g.add(slab(mirror([[0,-44],[20,-20],[60,10],[56,16],[34,10],[24,26],[10,18],[0,24]]),6,c,1.6));
    g.add(slab(mirror([[0,-34],[10,-16],[8,6],[0,8]]),2,mStd(0x2a2c34,{metalness:.7}),.5,4));g.add(blob(1,4,9,3,mGlass(0x6a0a1a),0,-22,5.4,1));
    for(const s of[-1,1]){lines(g,mEmi(0xff2a4a,2.4),4.4,[[s*3,-40,s*20,-20,.8],[s*20,-20,s*58,10,.8],[s*24,24,s*34,10,.6]]);g.add(disc(4,mEmi(0xff4a6a,2.2),s*10,18,1))}
    break}
  case 'ctRing':{const c=mStd(0x2a2436,{metalness:.7,roughness:.3});g.add(ring(96,9,c,0,0,0));g.add(ring(80,3,mEmi(0xff2a6a,1.4),0,0,5));
    for(let i=0;i<12;i++){const a=i/12*6.283;g.add(cone(5,22,mStd(0x3a3446,{metalness:.7}),Math.cos(a)*108,Math.sin(a)*108,0,5,0,a-Math.PI/2));g.add(blob(1.8,1,1,1,red,Math.cos(a+.26)*96,Math.sin(a+.26)*96,8,0))}
    for(const a of[.6,2.55,3.75,5.7])g.add(box(26,20,10,mStd(0x3a3446,{metalness:.6}),Math.cos(a)*86,Math.sin(a)*86,4).rotateZ(a));break}
  }
  return g;
}
function initSprites(){
  if(!HAS3D)return;
  try{
    const r=rendererClassico({alpha:true,antialias:true,preserveDrawingBuffer:true});r.setPixelRatio(1);r.setClearColor(0x000000,0);
    const sc=new THREE.Scene(),cam=new THREE.OrthographicCamera(-1,1,1,-1,.1,1000);cam.position.set(0,0,300);cam.lookAt(0,0,0);
    sc.add(new THREE.HemisphereLight(0xdfeaff,0x101418,luce(.34)));
    const key=new THREE.DirectionalLight(0xfff2e0,luce(1.35));key.position.set(-90,115,150);sc.add(key);
    const rim=new THREE.DirectionalLight(0x9fc4ff,luce(.55));rim.position.set(120,-100,35);sc.add(rim);
    // a simple studio environment (sky dome, warm horizon, dark ground, two soft boxes) for metallic reflections
    try{const pm=new THREE.PMREMGenerator(r),es=new THREE.Scene(),geo=new THREE.SphereGeometry(50,32,16),col=[],P=geo.attributes.position;
      for(let i=0;i<P.count;i++){const z=P.getZ(i)/50,sky=[.62,.74,.95],hor=[1,.9,.76],gnd=[.16,.15,.14],t=z>0?Math.pow(z,.55):0;
        col.push(...(z>0?sky.map((v,k)=>hor[k]+(v-hor[k])*t):hor.map((v,k)=>v+(gnd[k]-v)*Math.min(1,-z*3))))}
      geo.setAttribute('color',new THREE.Float32BufferAttribute(col,3));es.add(new THREE.Mesh(geo,new THREE.MeshBasicMaterial({vertexColors:true,side:THREE.BackSide})));
      const lb=(x,y,z,sz,k)=>{const m=new THREE.Mesh(new THREE.PlaneGeometry(sz,sz),new THREE.MeshBasicMaterial({color:new THREE.Color(k,k,k),side:THREE.DoubleSide}));m.position.set(x,y,z);m.lookAt(0,0,0);es.add(m)};
      lb(-22,26,32,18,3.2);lb(26,-18,16,12,1.3);sc.environment=pm.fromScene(es,.02).texture;pm.dispose()}catch(e){}
    const RES=3;
    const bake=(obj,size,edgeCol='#fff2d6')=>{const RES=size>=150?2:size<=60?4:3,px=Math.ceil(size*RES);r.setSize(px,px,false);cam.left=-size/2;cam.right=size/2;cam.top=size/2;cam.bottom=-size/2;cam.updateProjectionMatrix();
      sc.add(obj);r.render(sc,cam);sc.remove(obj);const c=document.createElement('canvas');c.width=px;c.height=px;c.getContext('2d').drawImage(r.domElement,0,0);
      const sil=col=>{const s=document.createElement('canvas');s.width=px;s.height=px;const g=s.getContext('2d');g.drawImage(c,0,0);g.globalCompositeOperation='source-in';g.fillStyle=col;g.fillRect(0,0,px,px);return s};
      let edge=null;if(edgeCol){edge=document.createElement('canvas');edge.width=px;edge.height=px;const eg=edge.getContext('2d'),so=sil(edgeCol),d=1.5*RES;
        for(const[dx,dy]of[[1,0],[-1,0],[0,1],[0,-1],[.7,.7],[-.7,.7],[.7,-.7],[-.7,-.7]])eg.drawImage(so,dx*d,dy*d);eg.globalCompositeOperation='destination-out';eg.drawImage(c,0,0)}
      const dark=document.createElement('canvas');dark.width=px;dark.height=px;{const dg=dark.getContext('2d'),so=sil('#05070b'),d=1.1*RES;for(const[dx,dy]of[[1,0],[-1,0],[0,1],[0,-1],[.7,.7],[-.7,.7],[.7,-.7],[-.7,-.7]])dg.drawImage(so,dx*d,dy*d);dg.globalCompositeOperation='destination-out';dg.drawImage(c,0,0)}
      const soft=col=>{const b=document.createElement('canvas');b.width=px;b.height=px;const g=b.getContext('2d'),so=sil(col);
        if('filter' in g){g.filter=`blur(${1.4*RES}px)`;g.drawImage(so,0,0);g.drawImage(so,0,0)}else{g.globalAlpha=.25;for(const[dx,dy]of[[1,0],[-1,0],[0,1],[0,-1]])g.drawImage(so,dx*RES,dy*RES)}return b};
      return{c,w:size,white:sil('#ffffff'),shadow:sil('#000000'),edge,dark,soft:soft('#000000'),softW:soft('#fff6e0')}};
    const ROLLS=[-.78,-.42,0,.42,.78];
    const R=(mk,size,edge)=>{const base=bake(mk(),size,edge);base.rolls=ROLLS.map(a=>{if(a===0)return base;const w=new THREE.Group();w.add(mk());w.rotation.y=a;return bake(w,size,edge)});return base};
    const S2={hero:{}};
    for(const k of PILOT_KEYS){S2.hero[k]=R(()=>mkHeroModel(k),52,PILOTS[k].accent);for(const f of S2.hero[k].rolls)f.hero=1}
    const enemies=S=>{
    S.drone=[0,1,2,3].map(v=>R(()=>mkEnemy('drone',v),26));
    S.jet=R(()=>mkEnemy('jet'),34);S.dart=R(()=>mkEnemy('dart'),30);S.fighter=R(()=>mkEnemy('fighter'),42);S.bomber=R(()=>mkEnemy('bomber'),88);
    S.heli=R(()=>mkEnemy('heli'),68);S.heliH=R(()=>mkEnemy('heli',1),68);
    S.tank=bake(mkEnemy('tank'),34);S.tankH=bake(mkEnemy('tank',1),34);S.tankTur=bake(mkEnemy('tankTur'),64);S.tankTurH=bake(mkEnemy('tankTur',1),64);
    S.truck=bake(mkEnemy('truck'),30);S.boat=bake(mkEnemy('boat'),38);S.bTur=bake(mkEnemy('bTur'),22);S.fac=bake(mkEnemy('fac'),32);S.dd=bake(mkEnemy('dd'),82);S.sub=bake(mkEnemy('sub'),56);
    S.aaBase=bake(mkEnemy('aaBase'),32);S.aaTop=bake(mkEnemy('aaTop'),36);
    S.loco=bake(mkEnemy('loco'),32);S.wagon=bake(mkEnemy('wagon'),30);S.flak=bake(mkEnemy('flak'),30);
    // the same ground hardware in the opposite color family, used when a unit would blend into the ground under it
    if(ALTFAM[S.fam]===S.fam){S.alt=null;return}
    const keep=EC;EC=EFAM[ALTFAM[S.fam||'red']];const A={};
    A.tank=bake(mkEnemy('tank'),34);A.tankH=bake(mkEnemy('tank',1),34);A.tankTur=bake(mkEnemy('tankTur'),64);A.tankTurH=bake(mkEnemy('tankTur',1),64);
    A.truck=bake(mkEnemy('truck'),30);A.boat=bake(mkEnemy('boat'),38);A.bTur=bake(mkEnemy('bTur'),22);A.fac=S.fac;A.dd=S.dd;A.sub=S.sub;A.aaBase=S.aaBase;A.aaTop=bake(mkEnemy('aaTop'),36);
    A.loco=bake(mkEnemy('loco'),32);A.wagon=bake(mkEnemy('wagon'),30);A.flak=S.flak;S.alt=A;EC=keep};
    S2.fam='fixed';enemies(S2);S2.rebake=fam=>{if(S2.fam===fam)return;S2.fam=fam;EC=EFAM[fam]||EFAM.red;try{enemies(S2)}catch(e){}};
    S2.core=bake(mkEnemy('core'),106,null);S2.pod=bake(mkEnemy('pod'),42,null);S2.podGun=bake(mkEnemy('podGun'),56,null);S2.tent=bake(mkEnemy('tent'),20,null);
    S2.bs={};for(const[k,sz]of[['nwBody',300],['rpBody',130],['thBody',200]])S2.bs[k]=R(()=>mkBossModel(k),sz,null);
    for(const[k,sz]of[['dreadHull',180],['dTur',52],['scBody',140],['scLeg',48],['scClaw',60],['scTail',26],['scSting',40],['thPod',34],['thGun',30],['nwEng',44],['spHead',60],['spSeg',44],['hvDisc',200],['hvBay',34],['glCore',90],['glShard',46],['lvHull',250],['ctRing',240]])S2.bs[k]=bake(mkBossModel(k),sz,null);
    SPR=S2;
  }catch(e){SPR=null}
}
function rollOf(s,b){if(!s||!s.rolls)return s;return s.rolls[Math.max(0,Math.min(4,Math.round((clamp(b,-1,1)+1)*2)))]}
const ebank=e=>clamp((e.bank||0)/.36,-1,1);
function dSpr(s,x,y,rot=0,sx=1,flash=0,sc=1,alpha=1){ctx.save();ctx.translate(x,y);if(rot)ctx.rotate(rot);ctx.scale(sx*sc,sc);if(alpha<1)ctx.globalAlpha=alpha;
  if(s.hero){if(s.edge){const a=ctx.globalAlpha;ctx.globalAlpha=a*.7;ctx.drawImage(s.edge,-s.w/2,-s.w/2,s.w,s.w);ctx.globalAlpha=a}if(s.dark)ctx.drawImage(s.dark,-s.w/2,-s.w/2,s.w,s.w)}
  else if(s.soft){const a=ctx.globalAlpha;ctx.globalAlpha=a*.55;ctx.drawImage(s.soft,-s.w/2,-s.w/2,s.w,s.w);ctx.globalAlpha=a}
  ctx.drawImage(s.c,-s.w/2,-s.w/2,s.w,s.w);if(flash>0){ctx.globalAlpha=.85;ctx.drawImage(s.white,-s.w/2,-s.w/2,s.w,s.w)}ctx.restore()}
function dShadow(s,x,y,rot=0,alt=1,sc=1){ctx.save();ctx.globalAlpha=.42;ctx.translate(x+13*alt,y+20*alt);if(rot)ctx.rotate(rot);ctx.scale(sc*.92,sc*.92);ctx.drawImage(s.shadow,-s.w/2,-s.w/2,s.w,s.w);ctx.restore()}

export { ALTFAM, DK, EC, EFAM, GM, HAS3D, PALFAM, SPR, TX, blob, bomb, box, canopy, cd3, chev, cone, cyl, dShadow, dSpr, disc, ebank, ext, fin, initSprites, lathe, lines, mCamo, mEmi, mGlass, mSkin, mStd, mirror, missile, mkBossModel, mkEnemy, mkHeroModel, navLights, ngon, nozzle, pylonStore, rbox, rollOf, rrShape, sh3, shapeOf, slab, texCanvas, txCamo, txPanel };
