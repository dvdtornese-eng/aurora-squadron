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
  // Velivoli storici del Pacifico 1942: fusoliera, ali, impennaggi, carrello,
  // elica, canopy e coccarde. Nessun reattore, ugello o missile futuristico.
  const P=PILOTS[key],C=P.col,g=new THREE.Group();
  const skin=mSkin(C.main,{metalness:.28,roughness:.72}),upper=mStd(C.second,{metalness:.22,roughness:.78});
  const dark=mStd(C.dark,{metalness:.38,roughness:.62}),metal=mStd(0x68747a,{metalness:.72,roughness:.42});
  const glass=mStd(0x24485b,{metalness:.55,roughness:.22,emissive:0x102a3a,emissiveIntensity:.22});
  const white=mStd(0xe4e5dc,{roughness:.72}),blue=mStd(0x244a72,{roughness:.65}),red=mStd(0xb8322e,{roughness:.65});
  const type=key==='vega'?'wildcat':key==='marco'?'warhawk':key==='kofi'?'dauntless':key==='zyx'?'lightning':key==='aiko'?'airacobra':'devastator';
  const wingShape=type==='wildcat'?[[3.2,8],[5.6,6],[17.8,-1],[18.8,-5],[16.4,-7],[5,-3],[3.1,-5]]
    :type==='warhawk'?[[3.1,8],[5.4,5],[18.8,-3],[19.4,-7],[16.2,-8],[4.8,-3],[3,-5]]
    :type==='dauntless'?[[3.8,9],[7,6],[22,-1],[23,-5],[20,-8],[6,-4],[3.8,-6]]
    :type==='lightning'?[[3.2,8],[5.8,6],[15,-1],[20,-5],[19,-8],[5,-4],[3,-6]]
    :type==='zero'?[[3,8],[5.5,5],[19,-1],[20,-4],[17,-7],[5,-3],[3,-5]]
    :[[3.6,9],[6.5,6],[21,-1],[22,-5],[19,-8],[6,-4],[3.6,-6]];
  g.add(lathe([[0,-22],[1.6,-20],[2.5,-14],[3,-5],[2.8,7],[2.4,16],[1.6,22],[.8,26],[0,27]],skin,16));
  g.add(slab(mirror(wingShape),1.75,skin,.42));
  for(const s of[-1,1]){
    lines(g,metal,1.1,[[s*6,4,s*15,-1,.16],[s*6,-1,s*16,-4,.14],[s*5,-3,s*13,-5,.12]]);
    disc(2.65,blue,s*11.4,-1.2,1.25,24);disc(1.85,white,s*11.4,-1.2,1.36,24);disc(1.02,red,s*11.4,-1.2,1.47,20);
    g.add(box(.7,3.8,.25,metal,s*17.5,-5.2,1.05));
    g.add(box(1.1,4.2,.6,dark,s*4.2,-5.8,-.25));g.add(cyl(.55,1.1,metal,s*4.2,-7.2,-.4,10));
  }
  g.add(slab(mirror([[1.5,-13],[4.2,-16],[7.8,-19],[7.5,-21],[2.8,-19],[1.4,-18]]),1.05,upper,.28));
  g.add(slab([[0,-12],[3.3,-18],[3.4,-21],[0,-19.5]],.85,dark,.2,1.0));
  g.add(blob(1,1.65,5.1,1.25,glass,0,9.3,2.4,2));g.add(box(3.5,.42,.3,dark,0,13.2,3.05));g.add(box(.28,6.8,.24,metal,0,8.7,3.25));
  g.add(disc(2.05,dark,0,23.5,.2,20));g.add(disc(1.15,metal,0,24.2,.38,16));g.add(cone(1.2,2.6,upper,0,25.8,.25,12));
  const b1=box(1.15,10.5,.34,dark,0,24.3,.82);b1.rotation.z=.08;g.add(b1);
  const b2=box(1.15,10.5,.34,dark,0,24.3,.82);b2.rotation.z=Math.PI/2+.08;g.add(b2);
  for(const s of[-1,1])for(let i=0;i<5;i++)g.add(blob(.16,.8,.8,.8,metal,s*(3.3+i*.55),-8+i*2.1,1.03,0));
  lines(g,metal,1.02,[[0,-10,0,18,.12],[2.8,5,4.2,-1,.1],[-2.8,5,-4.2,-1,.1]]);
  if(type==='lightning')for(const s of[-1,1]){g.add(blob(1,1.45,7.6,1.2,skin,s*5.6,-2,.1,1));g.add(disc(1.5,dark,s*5.6,5.8,.65,14));g.add(disc(.9,metal,s*5.6,6.1,.8,12));}
  if(type==='dauntless'||type==='devastator')for(const s of[-1,1]){g.add(box(.8,2.2,.35,dark,s*8,-3,-1.3));g.add(blob(1,.72,2.8,.72,metal,s*8,-5.2,-1.4,1));}
  if(type==='zero')g.add(box(1.1,5.2,.22,upper,0,-17,1.05));
  g.name='WWII-'+type.toUpperCase();return g;
}
// ---- enemy hardware ----
const GM=0x2b2f36;
// enemy faction colors, picked per stage to stand out against that stage's ground
const EFAM={
  fixed:{drone:[0x68735a,0x7d8267,0xa0a28e,0x303a32],jet:0x66745a,dart:0x68735a,heli:[0x6e765f,0x303a32],tank:[0x62694e,0x343c30],tankTur:[0x777d5d,0x454b38],truck:[0x77765c,0x9b9275],boat:0x66727a,aaTop:0x555e58,fighter:0x66745a,train:[0x343b3c,0x68705c],trim:0xb72d27},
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
function mkPacificEnemy(kind,v=0){
  // Formazioni Imperial Japanese Navy / Army 1942: Zero, Oscar, Kate, Betty e ricognitori idrovolanti.
  const g=new THREE.Group(),heavy=kind==='bomber',torpedo=kind==='dart',floatplane=kind==='heli'||kind==='drone';
  const base=mSkin(heavy?0x59604d:0x68735a,{metalness:.2,roughness:.78}),upper=mStd(0xa6aa98,{roughness:.8});
  const dark=mStd(0x303a32,{metalness:.28,roughness:.7}),metal=mStd(0x78827c,{metalness:.65,roughness:.5});
  const glass=mGlass(0x274657),redRoundel=mStd(0xb72d27,{roughness:.65}),white=mStd(0xe4e3d8,{roughness:.8});
  const span=heavy?43:torpedo?25:floatplane?19:21;
  const wing=heavy?[[4,14],[9,9],[42,-4],[43,-9],[38,-12],[8,-5],[4,-8]]
    :torpedo?[[3.2,9],[6,6],[24,-1],[25,-5],[21,-8],[6,-4],[3.2,-6]]
    :floatplane?[[3,8],[5,5],[19,-2],[20,-6],[16,-8],[5,-3],[3,-5]]
    :[[3,8],[5,5],[20,-1],[21,-5],[18,-8],[5,-3],[3,-5]];
  const length=heavy?42:torpedo?23:floatplane?19:21;
  g.add(lathe(heavy?[[0,-42],[2.5,-39],[4,-28],[4.4,-8],[4.1,14],[3.2,29],[1.7,39],[.5,43],[0,44]]
    :[[0,-23],[1.5,-21],[2.5,-13],[2.8,-2],[2.5,11],[1.8,19],[.7,23],[0,24]],base,14));
  g.add(slab(mirror(wing),heavy?2.2:1.55,base,.4));
  g.add(slab(mirror([[1.5,-14],[4,-17],[8,-20],[7.5,-22],[2.5,-19],[1.3,-18]]),1,dark,.25));
  for(const s of[-1,1]){
    const x=heavy?s*23:s*11.4;
    disc(heavy?3.2:2.5,white,x,heavy?1:-1,1.3,20);disc(heavy?2.35:1.85,redRoundel,x,heavy?1:-1,1.42,20);
    lines(g,metal,1.02,[[s*6,4,s*(heavy?35:17),-3,.14],[s*5,-3,s*(heavy?34:16),-6,.12]]);
    if(heavy){
      g.add(blob(1,2.4,7,2.1,base,s*10,-3,.15,1));
      g.add(disc(2,dark,s*10,3,.6,14));g.add(disc(1.2,metal,s*10,3.2,.72,12));
      const prop=box(.7,8,.28,dark,s*10,7,.8);prop.rotation.z=.12;g.add(prop);
      const prop2=box(.7,8,.28,dark,s*10,7,.8);prop2.rotation.z=Math.PI/2+.12;g.add(prop2);
    }
    if(floatplane){
      g.add(box(.8,8,.45,dark,s*4,-7,-1.7));
      g.add(blob(1,.7,7,.55,metal,s*4,-8,-2.5,1));
    }
  }
  g.add(blob(1,1.5,4.4,1.2,glass,0,10,2.2,2));
  g.add(box(3,.35,.3,dark,0,13,2.9));
  if(!heavy){
    g.add(disc(1.7,dark,0,21,.2,16));g.add(disc(.9,metal,0,22,.35,12));
    const p1=box(.8,9,.3,dark,0,21.5,.75);p1.rotation.z=.1;g.add(p1);
    const p2=box(.8,9,.3,dark,0,21.5,.75);p2.rotation.z=Math.PI/2+.1;g.add(p2);
  }else{
    g.add(disc(2.3,dark,0,43,.2,18));g.add(disc(1.1,metal,0,44,.35,14));
    const p1=box(.9,10,.3,dark,0,43,.8);p1.rotation.z=.1;g.add(p1);
    const p2=box(.9,10,.3,dark,0,43,.8);p2.rotation.z=Math.PI/2+.1;g.add(p2);
  }
  if(torpedo||kind==='drone'){
    // carico navale e galleggianti riconoscibili, non ordigni moderni
    g.add(blob(1,.8,5.6,.8,metal,0,-6,-2,1));
    for(const s of[-1,1])g.add(box(.55,4,.45,dark,s*4,-7,-1.7));
  }
  if(floatplane){g.add(box(1.1,13,.4,metal,0,-9,-2.6));}
  g.name='IJN-'+(heavy?'BETTY':torpedo?'KATE':kind==='jet'?'ZERO':kind==='fighter'?'OSCAR':floatplane?'RECON':'FIGHTER');
  return g;
}
function mkEnemy(kind,v=0){
  if(['drone','jet','dart','fighter','bomber','heli'].includes(kind))return mkPacificEnemy(kind,v);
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
  }else if(kind==='tank'){ // Type 95 / Type 97 Japanese tank: riveted hull, tracks and compact turret
    const base=mCamo(E.tank[v?1:0],{metalness:.12,roughness:.88}),edge=mStd(0x3b4434,{metalness:.3,roughness:.72}),steel=mStd(0x292f2b,{metalness:.55,roughness:.55});
    g.add(ext(rrShape(14,27,3),3.2,base,0,.7));
    for(const s of[-1,1]){g.add(ext(rrShape(4,28,1.8),2.6,steel,s*8.6,-.4,.3));for(let i=0;i<8;i++){const y=-11.5+i*3.2;g.add(disc(1.7,edge,s*8.6,y,1.4,10));g.add(disc(1.05,steel,s*8.6,y,1.55,8))}
      g.add(box(1.1,5,.7,edge,s*6.2,8,2.1));}
    g.add(ext(rrShape(9.4,13,2.2),2.6,base,0,-2.2,.25));
    g.add(box(2.2,1.1,.7,edge,0,-10,2.2));g.add(box(1.2,1.4,.6,edge,0,-12.8,2));
    }else if(kind==='tankTur'){ // compact riveted turret with a short 37 mm gun
    const base=mSkin(v?0x60694c:0x697552,{metalness:.18,roughness:.86}),edge=mStd(0x3a4434,{metalness:.35,roughness:.68}),steel=mStd(0x252d2b,{metalness:.72,roughness:.4});
    g.add(disc(v?7.4:6.5,edge,0,0,1.8,18));g.add(blob(1,v?6.6:5.7,v?7.5:6.5,2.6,base,0,0,3.8,1));
    g.add(box(3.2,2.2,1.4,base,0,-3.6,5.4));
    const barrel=cyl(v ? .78 : .62,v ? 14 : 11,steel,0,8.5,5.1,8);g.add(barrel);
    g.add(disc(1.25,edge,0,3.8,5.2,12));g.add(box(.8,2.8,.6,steel,0,-7,4.8));
    if(v)for(const x of[-4.5,4.5])g.add(box(1.4,3.2,1.1,edge,x,-2,4.6));
  }else if(kind==='truck'){ // Type 94 / 2.5-ton supply truck with canvas-covered cargo bed
    const base=mCamo(E.truck[0],{metalness:.08,roughness:.92}),canvas=mStd(0x8c8a6c,{roughness:.98}),steel=mStd(0x303632,{metalness:.35,roughness:.7}),white=mStd(0xd8d8cc,{roughness:.8});
    g.add(box(8,28,1.2,steel,0,0,.6));
    for(const s of[-1,1])for(const y of[-10,0,10]){g.add(cyl(2.1,1.5,steel,s*5,y,1.8,12).rotateZ(Math.PI/2));g.add(disc(1.1,steel,s*5,y,2.5,10))}
    g.add(ext(rrShape(8.8,7.8,1.4),4.4,base,2.3,.5).translateY(9.2));g.add(box(8.2,1.1,1.2,steel,0,13,1.8));
    g.add(box(8.2,13,1.1,base,0,-3.8,1.4));g.add(box(8.5,13.2,4.8,canvas,0,-3.8,4.1));
    for(const y of[-9,-5,-1,3])g.add(box(8.6,.25,4.9,mStd(0x6f765e,{roughness:1}),0,y,4.2));
    g.add(box(8.2,5.8,4.4,base,0,10.8,3.2));g.add(box(7.5,1.4,1.2,steel,0,14,2.2));
    for(const s of[-1,1]){g.add(box(.8,2.8,2.2,steel,s*3.5,8.6,4.4));g.add(box(1.1,.8,.8,white,s*2.7,14,2.7))}
    }else if(kind==='boat'){ // IJN coastal patrol craft: low hull, bridge, deck gun and mast
    const hull=mStd(0x56636a,{metalness:.38,roughness:.68}),deck=mStd(0x737d7d,{metalness:.2,roughness:.8}),dark=mStd(0x303a40,{metalness:.55});
    g.add(ext(mirror([[0,25],[3,18],[5.2,8],[5.5,-12],[4.4,-21],[0,-25]]),3.2,hull,0,.7));
    g.add(ext(mirror([[0,21],[2.5,15],[4.3,6],[4.5,-12],[3.5,-19],[0,-22]]),.3,deck,1.8,.15));
    g.add(ext(mirror([[0,5],[3.2,3],[3.6,-6],[2.8,-9],[0,-9]]),3.4,hull,3.2,.5));
    g.add(box(5.5,5,.7,deck,0,2,5.3));g.add(box(4.4,3.4,2.6,hull,0,2,7));
    g.add(disc(3.2,dark,0,13,5.3,14));g.add(blob(1,2.6,2.8,1.5,deck,0,13,7,1));
    const gun=cyl(.65,10,dark,0,18,7.2,8);g.add(gun);
    for(const s of[-1,1]){g.add(box(.5,8,.5,dark,s*4,-5,4));g.add(box(1.4,4,.9,deck,s*3.5,-12,3.2))}
    g.add(cyl(.18,20,dark,0,1,12,6));g.add(box(.2,9,.2,dark,0,1,17));
    g.add(blob(.7,1,1,1,red,0,-23,1.2,0));
    }else if(kind==='fac'){ // Japanese motor torpedo boat: narrow hull and exposed torpedo tubes
    const hull=mStd(0x58645e,{metalness:.25,roughness:.75}),deck=mStd(0x7a8171,{roughness:.8}),dark=mStd(0x303833,{metalness:.65});
    g.add(ext(mirror([[0,19],[2.4,12],[3.5,2],[3.2,-12],[2,-18],[0,-21]]),2.6,hull,0,.6));
    g.add(ext(mirror([[0,13],[1.8,8],[2.5,-8],[1.5,-15],[0,-17]]),.3,deck,1.6,.1));
    g.add(box(4.4,5,2.4,hull,0,2,4));g.add(blob(1,2.2,2.6,1.4,deck,0,3,5.3,1));
    for(const s of[-1,1]){const tube=cyl(.8,10,dark,s*2.6,-4,2.4,8);tube.rotation.z=Math.PI/2;g.add(tube);g.add(box(.7,8,.8,deck,s*2.5,-10,2.4))}
    g.add(disc(2,dark,0,14,2,12));g.add(cyl(.5,8,dark,0,17,2.4,8));g.add(blob(.6,1,1,1,red,0,-19,1.2,0));
    }else if(kind==='dd'){ // Fubuki-class destroyer: long steel hull, bridge and multiple gun turrets
    const hull=mStd(0x4e5b64,{metalness:.42,roughness:.66}),deck=mStd(0x737c7c,{roughness:.8}),dark=mStd(0x2d363c,{metalness:.6});
    g.add(ext(mirror([[0,42],[3.2,34],[6.5,18],[7,-20],[5.8,-34],[0,-40]]),4.4,hull,0,.8));
    g.add(ext(mirror([[0,37],[2.7,30],[5.4,16],[5.8,-19],[4.8,-32],[0,-36]]),.35,deck,2.5,.15));
    g.add(ext(mirror([[0,12],[4,9],[4.4,-5],[3.5,-11],[0,-11]]),4, hull,4,.5));g.add(box(7,7,2.4,deck,0,9,7));
    for(const y of[-27,-5,25]){g.add(disc(4.8,dark,0,y,4.8,14));g.add(blob(1,3.8,4,2,deck,0,y,6,1));const gun=cyl(.58,10,dark,0,y+7,7.4,8);g.add(gun)}
    for(const s of[-1,1]){for(const y of[-16,4,20])g.add(box(1.4,3,.8,dark,s*5.2,y,4));g.add(box(.3,22,.3,dark,s*5.6,-2,7))}
    g.add(cyl(.18,30,dark,0,2,12,6));g.add(box(.25,10,.25,dark,0,2,18));
    g.add(blob(.8,1,1,1,red,0,-38,1.2,0));
    }else if(kind==='sub'){ // Japanese I-class submarine: riveted pressure hull and compact sail
    const hull=mStd(0x37434a,{metalness:.5,roughness:.65}),upper=mStd(0x59646a,{metalness:.38,roughness:.68}),dark=mStd(0x242c31,{metalness:.55}),metal=mStd(0x89949a,{metalness:.72});
    g.add(blob(4,1,7.2,.8,hull,0,0,1.2,2));g.add(blob(3.3,1,6.1,.65,upper,0,1,2.1,2));
    g.add(ext(mirror([[0,12],[1.5,9],[1.8,1],[0,-1]]),4,dark,2.8,.4));
    g.add(box(4.8,6,3.2,upper,0,5,5.8));g.add(box(1.2,3,1.2,dark,0,8,8));
    for(const s of[-1,1]){g.add(box(5,1.2,.5,upper,s*3.2,7,5));g.add(box(.5,5,2.8,upper,s*3.1,-19,1.2))}
    g.add(box(6,.5,.5,dark,0,-22,1.4));g.add(disc(2,dark,0,-26,1.2,12));
    g.add(box(.22,.22,4,metal,0,11,9));g.add(blob(.5,1,1,1,red,0,12,7,0));
    }else if(kind==='loco'){ // steam locomotive for Pacific island supply railways
    const base=mSkin(0x343b3c,{metalness:.42,roughness:.7}),boiler=mStd(0x4b5553,{metalness:.48,roughness:.62}),dark=mStd(0x252b2a,{metalness:.62}),upper=mStd(0x788176,{roughness:.8});
    g.add(box(10,30,1.6,dark,0,0,.8));g.add(blob(1,4.2,12,3.4,boiler,0,1,2.4,1));
    g.add(box(8,7,4.6,base,0,-12,4));g.add(box(7,6,4.2,base,0,12,3.8));g.add(box(6,5,4,upper,0,13,5.5));
    g.add(cyl(1.5,5,dark,0,5,6.2,10));g.add(cyl(1.8,2,dark,0,8,6.2,10));
    for(const s of[-1,1])for(const y of[-10,-2,6,13]){g.add(disc(2.1,dark,s*5.3,y,1.6,12));g.add(disc(1.1,upper,s*5.3,y,1.8,10))}
    g.add(box(12,2,1.2,base,0,-17,2));g.add(box(12,2,1.2,base,0,18,2));
    g.add(box(7,12,3.2,upper,0,-24,2.2));for(const y of[-27,-23,-19])g.add(box(6,.3,.2,dark,0,y,4));
    g.add(blob(.7,1,1,1,red,0,18,2.2,0));
  }else if(kind==='wagon'){ // armored supply wagon with timber/steel side panels
    const base=mSkin(0x4b554d,{metalness:.28,roughness:.82}),steel=mStd(0x292f30,{metalness:.6,roughness:.62}),top=mStd(0x697365,{roughness:.9});
    g.add(box(10.5,25,1.4,steel,0,0,.7));g.add(ext(rrShape(9.8,23,1.2),4.8,base,0,.4));
    for(let i=0;i<10;i++)g.add(box(9.6,.34,2,top,0,-10.2+i*2.25,4.9));
    for(const s of[-1,1]){g.add(box(.8,23,2,steel,s*5.1,0,2.5));for(const y of[-8,0,8])g.add(disc(1.8,steel,s*5.4,y,1.6,10))}
    g.add(box(1,23,.4,steel,0,0,5.8));g.add(box(7,2,.8,top,0,11.5,5.9));g.add(box(7,2,.8,top,0,-11.5,5.9));
  }else if(kind==='bTur'){const t=mSkin(0x9aa2aa,{metalness:.55,roughness:.35});g.add(cyl(2.8,.6,blk,0,0,-.4,14).rotateX(Math.PI/2));
    g.add(ext(mirror([[0,3.6],[2.4,2.6],[3,-1],[2.4,-2.8],[0,-2.8]]),2,t,0,.5));g.add(cyl(.5,8,gun,0,6.6,.4,8));g.add(cyl(.7,1.2,gun,0,10.2,.4,8));g.add(box(.7,.6,.5,mGlass(0x3a6a8a),1.4,1.2,1.2))}
  else if(kind==='aaBase'){const con=mStd(0x8a877e,{metalness:.05,roughness:.9}),hb=mStd(0xa89a72,{roughness:1});
    g.add(slab(ngon(8,12.6,Math.PI/8),3,con,.8));for(let i=0;i<12;i++){const a=i/12*Math.PI*2,b=box(3.8,3.8,4.4,hb,Math.cos(a)*12.6,Math.sin(a)*12.6,2.6);b.rotation.z=a;g.add(b)}
    g.add(disc(9,mStd(0x5e5c55,{roughness:.9}),0,0,1.6,20));for(const[x,y]of[[-9,6],[8,-8]]){g.add(box(2.4,1.6,1.2,mStd(0x4a5236),x,y,2.4));g.add(box(2.4,.3,1.25,mStd(0xd8b030),x,y,2.6))}}
  else if(kind==='aaTop'){ // twin-barrel 1942 anti-aircraft mount, no modern radar array
    const base=mSkin(0x59604f,{metalness:.18,roughness:.88}),steel=mStd(0x303a36,{metalness:.7,roughness:.42}),sand=mStd(0x89866f,{roughness:.95});
    g.add(ext(rrShape(10,14,2),2.6,sand,0,.4));g.add(disc(6.5,base,0,0,3.2,16));g.add(blob(1,5,4.4,2.4,base,0,0,5,1));
    for(const x of[-3.4,3.4]){const gunBarrel=cyl(.62,15,steel,x,9,5.8,8);g.add(gunBarrel);g.add(disc(1.05,steel,x,16.5,5.8,10))}
    g.add(box(2.4,2.2,1.2,base,0,-7,3));g.add(box(1.4,1.1,2.6,steel,0,-8,4.6));
  }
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
  case 'dreadHull':{
    // Japanese battleship silhouette, top-down: steel hull, fore/aft turrets, bridge and deck markings.
    const hullMat=mStd(0x46535c,{metalness:.48,roughness:.62}),deck=mStd(0x68747a,{metalness:.28,roughness:.72});
    const edge=mStd(0x29343b,{metalness:.55,roughness:.55}),wood=mStd(0x7d7866,{metalness:.08,roughness:.88}),metal=mStd(0x89949a,{metalness:.72,roughness:.42}),glass=mStd(0x263e4a,{metalness:.45,roughness:.28});
    const hull=new THREE.Shape();hull.moveTo(0,-94);hull.quadraticCurveTo(22,-78,29,-48);hull.lineTo(31,52);hull.quadraticCurveTo(26,82,0,96);hull.quadraticCurveTo(-26,82,-31,52);hull.lineTo(-29,-48);hull.quadraticCurveTo(-22,-78,0,-94);
    g.add(slab(hull,8,hullMat,2,-3));
    const deckShape=new THREE.Shape();deckShape.moveTo(0,-83);deckShape.lineTo(23,-47);deckShape.lineTo(24,52);deckShape.lineTo(0,82);deckShape.lineTo(-24,52);deckShape.lineTo(-23,-47);deckShape.closePath();
    g.add(slab(deckShape,2,deck,1,2));
    // Flight/deck centreline and catwalks
    lines(g,wood,3.2,[[-19,-50,19,-50,.55],[-20,48,20,48,.55],[0,-72,0,69,.45],[-23,-24,23,-24,.3],[-23,20,23,20,.3]]);
    // Main battery: three enclosed twin-gun turrets with visible barrels
    for(const [x,y,scale] of [[0,-47,1.08],[0,4,.96],[0,52,.82]]){
      const rad=11*scale;g.add(disc(rad+2,edge,x,y,5,20));g.add(blob(1,rad,rad,3.6,deck,x,y,7,1));
      for(const side of[-1,1]){const barrel=cyl(.9*scale,17*scale,edge,x+side*3.1*scale,y+13*scale,8,8);barrel.rotation.x=Math.PI/2;g.add(barrel)}
      g.add(disc(2.2*scale,metal,x,y,9,12));
    }
    // Bridge and mast
    g.add(box(24,18,8,hullMat,0,-19,8));g.add(box(17,12,5,deck,0,-19,13));
    for(let i=0;i<5;i++)g.add(box(2.2,1.1,1,glass,-7+i*3.5,-25,16));
    g.add(cyl(.7,27,edge,0,-18,20,8));g.add(box(1,20,.8,edge,0,-18,34));
    // AA mounts, lifeboats, deck vents and wake rudder
    for(const [x,y] of[[-20,-12],[20,-12],[-20,34],[20,34],[-17,62],[17,62]]){
      g.add(disc(4.2,edge,x,y,5,12));g.add(blob(1,3.2,2.4,1.7,deck,x,y,7,1));
      const gun=cyl(.42,9,edge,x,y+5,8,7);gun.rotation.x=Math.PI/2;g.add(gun);
    }
    for(const x of[-13,13])g.add(blob(1,2.2,5,1.2,wood,x,0,4,1));
    g.add(box(2,15,3,edge,0,88,0));
    break}
  case 'carrierHull':{
    // IJN fleet carrier silhouette: flight deck, landing centreline, island, lifts and AA positions.
    const hull=mStd(0x46535b,{metalness:.44,roughness:.68}),deck=mStd(0x777e79,{metalness:.18,roughness:.84}),edge=mStd(0x29343a,{metalness:.58,roughness:.55});
    const marking=mStd(0xd6d7ce,{roughness:.78}),wood=mStd(0x77715f,{roughness:.92}),glass=mStd(0x294656,{metalness:.4,roughness:.3});
    const h=new THREE.Shape();h.moveTo(0,-116);h.quadraticCurveTo(22,-90,26,-54);h.lineTo(27,72);h.quadraticCurveTo(22,99,0,116);h.quadraticCurveTo(-22,99,-27,72);h.lineTo(-26,-54);h.quadraticCurveTo(-22,-90,0,-116);
    g.add(slab(h,8,hull,2,-2));
    const d=new THREE.Shape();d.moveTo(0,-104);d.lineTo(22,-65);d.lineTo(22,69);d.lineTo(0,100);d.lineTo(-22,69);d.lineTo(-22,-65);d.closePath();
    g.add(slab(d,2.2,deck,1,2));
    // landing strip and deck markings
    lines(g,marking,2.2,[[0,-88,0,84,.45],[-16,-60,16,-60,.35],[-16,64,16,64,.35]]);
    for(let y=-72;y<=72;y+=12)g.add(box(1.1,3.8,.12,marking,0,y,4.1));
    // elevators and hangar access panels
    for(const y of[-30,35]){g.add(box(13,17,.32,wood,0,y,4.1));g.add(box(10,13,.18,edge,0,y,4.4));}
    // island on starboard side
    g.add(box(10,22,6,hull,15,-8,7));g.add(box(8,15,4,deck,15,-8,12));
    for(let i=0;i<4;i++)g.add(box(1.3,1,.8,glass,11+i*2.6,-16,15));
    const mast=cyl(.55,32,edge,15,-8,23,8);mast.rotation.x=Math.PI/2;g.add(mast);g.add(box(.25,.25,20,edge,15,-8,40));
    // light anti-aircraft mounts around the flight deck
    for(const [x,y] of[[-20,-72],[20,-72],[-20,-35],[20,35],[-20,72],[20,72]]){
      g.add(disc(3.6,edge,x,y,4.5,12));g.add(blob(1,2.8,2.8,1.4,deck,x,y,6,1));
      const gun=cyl(.42,7,edge,x,y+4,7,7);g.add(gun);
    }
    // stern wake marker and bow identification
    g.add(box(2,13,2,edge,0,106,0));g.add(blob(.7,1,1,1,mStd(0xb72d27),0,-108,2,0));
    break}
  case 'dTur':{
    const base=mStd(0x46525a,{metalness:.52,roughness:.62}),top=mStd(0x707b80,{metalness:.5,roughness:.58}),barrel=mStd(0x303a40,{metalness:.75,roughness:.4});
    g.add(disc(13,base,0,0,2,18));g.add(blob(1,10.5,10.5,4.2,top,0,0,5,1));
    for(const x of[-3.4,3.4]){const gun=cyl(.82,18,barrel,x,11,7,9);gun.rotation.x=Math.PI/2;g.add(gun);g.add(disc(1.05,top,x,20,7,10))}
    g.add(box(5,2,1.2,glass,0,-1,8));break}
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
  case 'nwBody':{
    // G4M Betty: twin-engine medium bomber, long fuselage and tapered wings.
    const skin=mSkin(0x5d684f,{metalness:.18,roughness:.82}),under=mStd(0x9ca394,{roughness:.8}),dark=mStd(0x303a32,{metalness:.4});
    g.add(lathe([[0,-56],[2.5,-52],[4,-34],[4.4,-5],[4,24],[3,43],[1.5,53],[0,56]],skin,14));
    g.add(slab(mirror([[4,15],[8,11],[66,-6],[72,-12],[68,-17],[8,-5],[4,-9]]),3.2,skin,1));
    g.add(slab(mirror([[1.7,-30],[4.5,-34],[13,-43],[12,-47],[4,-41],[1.7,-40]]),1.8,under,.4));
    g.add(blob(1,2.4,6.5,1.8,mGlass(0x244456),0,29,4.2,2));
    g.add(box(3,.5,.3,dark,0,35,5.6));
    for(const s of[-1,1]){disc(3,white,s*43,-2,2.1,18);disc(2.1,mStd(0xb72d27),s*43,-2,2.3,18);
      lines(g,dark,2.1,[[s*8,6,s*60,-8,.18],[s*7,-6,s*62,-14,.16]])}
    break}
  case 'nwEng':{
    const c=mStd(0x515b53,{metalness:.42,roughness:.66}),dark=mStd(0x20272a,{metalness:.72,roughness:.42}),hub=mStd(0x8c9690,{metalness:.72});
    g.add(blob(1,6.5,12,4.8,c,0,0,0,1));g.add(disc(5.2,dark,0,11,1,16));g.add(disc(2.1,hub,0,12,2,12));
    const a=box(.85,12,.32,dark,0,12,2.4);a.rotation.z=.08;g.add(a);
    const q=box(.85,12,.32,dark,0,12,2.4);q.rotation.z=Math.PI/2+.08;g.add(q);
    break}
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
  case 'rpBody':{
    // Twin Japanese naval fighter escorts: single-engine propeller fighter silhouette.
    const skin=mSkin(0x667052,{metalness:.2,roughness:.8}),upper=mStd(0xb0b29f,{roughness:.82}),dark=mStd(0x29352f,{metalness:.42});
    g.add(lathe([[0,-27],[1.4,-24],[2.4,-14],[2.7,2],[2.4,15],[1.6,23],[.5,28],[0,29]],skin,14));
    g.add(slab(mirror([[3,8],[5.5,5],[20,-2],[21,-6],[18,-9],[5,-3],[3,-5]]),2.1,skin,.6));
    g.add(slab(mirror([[1.5,-17],[4,-20],[8,-24],[7.5,-26],[2.5,-22],[1.3,-21]]),1,upper,.3));
    g.add(blob(1,1.5,4.6,1.3,mGlass(0x27495a),0,11,3,2));
    g.add(disc(2,dark,0,26,.2,16));g.add(disc(1,upper,0,27,.4,12));
    const a=box(.8,9,.3,dark,0,26,.8);a.rotation.z=.1;g.add(a);const q=box(.8,9,.3,dark,0,26,.8);q.rotation.z=Math.PI/2+.1;g.add(q);
    for(const s of[-1,1]){disc(2.2,upper,s*11,-1,1.4,18);disc(1.55,mStd(0xb72d27),s*11,-1,1.6,18);lines(g,dark,1.3,[[s*5,3,s*16,-4,.15]])}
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
    for(const[k,sz]of[['dreadHull',180],['carrierHull',230],['dTur',52],['scBody',140],['scLeg',48],['scClaw',60],['scTail',26],['scSting',40],['thPod',34],['thGun',30],['nwEng',44],['spHead',60],['spSeg',44],['hvDisc',200],['hvBay',34],['glCore',90],['glShard',46],['lvHull',250],['ctRing',240]])S2.bs[k]=bake(mkBossModel(k),sz,null);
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
