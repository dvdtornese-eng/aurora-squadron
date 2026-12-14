// Aurora Squadron — Scelta del pilota: hangar, ritratti animati e aereo da ruotare.
import { THREE, rendererClassico, luce } from './tre.js';
import { clamp, ov } from './core.js';
import { h2 } from './terrain.js';
import { PILOTS, PILOT_KEYS } from './campaign.js';
import { HAS3D, SPR, mkHeroModel } from './models.js';

const MPW=230,MPH=168,MPX=236,MPY=292,PADY=336;
const mkC=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c};
const MS={run:false,raf:0,t:0,last:0,sel:0,greet:0,slide:0,yaw:-.7,pitch:0,spin:0,drag:null,hold:0,r:null,scene:null,cam:null,models:{},bg:{},cv:null,mask:null,k:2,cur:null};
function msScale(){let w=360;try{w=document.getElementById('stage').clientWidth||360}catch(e){}return clamp((window.devicePixelRatio||1)*w/360,1,3)}
function msInit(){
  if(MS.cv)return;
  const cv=document.createElement('canvas');cv.id='msel';try{document.getElementById('stage').insertBefore(cv,ov)}catch(e){}MS.cv=cv;
  msResize();
  if(typeof HAS3D!=='undefined'&&HAS3D){try{
    const r=rendererClassico({alpha:true,antialias:true,preserveDrawingBuffer:true});r.setPixelRatio(1);r.setClearColor(0x000000,0);MS.r=r;
    const sc=new THREE.Scene();sc.add(new THREE.HemisphereLight(0xfff4e0,0x584870,luce(.55)));
    const k=new THREE.DirectionalLight(0xffffff,luce(1.0));k.position.set(-50,-70,110);sc.add(k);const rim=new THREE.DirectionalLight(0xffc890,luce(.6));rim.position.set(80,60,20);sc.add(rim);
    MS.scene=sc;MS.cam=new THREE.PerspectiveCamera(30,MPW/MPH,1,600);MS.cam.up.set(0,0,1);MS.cam.position.set(0,-96,52);MS.cam.lookAt(0,0,2);
    const d=new Uint8Array([90,170,255]);const gt=new THREE.DataTexture(d,3,1,THREE.RedFormat);gt.minFilter=gt.magFilter=THREE.NearestFilter;gt.needsUpdate=true;MS.grad=gt;
    r.setSize(Math.round(MPW*MS.k),Math.round(MPH*MS.k),false);
  }catch(e){MS.r=null}}
}
function msResize(){
  const k=msScale();if(MS.cv&&MS.cv.width===Math.round(360*k))return;MS.k=k;MS.bg={};
  if(MS.cv){MS.cv.width=Math.round(360*k);MS.cv.height=Math.round(640*k)}
  MS.mask=mkC(Math.round(MPW*k),Math.round(MPH*k));
  if(MS.r)MS.r.setSize(Math.round(MPW*k),Math.round(MPH*k),false);
}
function msModel(key){
  if(MS.models[key])return MS.models[key];
  const m=mkHeroModel(key);
  m.traverse(o=>{if(!o.isMesh)return;const s=o.material,glow=s.emissive&&s.emissiveIntensity>1.2;
    const col=s.color.clone();const hsl={};col.getHSL(hsl);col.setHSL(hsl.h,Math.min(1,hsl.s*1.2),Math.min(.9,hsl.l*1.06+.04));
    o.material=new THREE.MeshToonMaterial({color:glow?new THREE.Color(0x111111):col,gradientMap:MS.grad,emissive:glow?s.emissive.clone():new THREE.Color(0),emissiveIntensity:glow?1.4:0})});
  const yaw=new THREE.Group();yaw.add(m);const pitch=new THREE.Group();pitch.add(yaw);
  return MS.models[key]={pitch,yaw};
}
// ---------- cartoon hangar background ----------
function msBg(key){
  if(MS.bg[key])return MS.bg[key];
  const k=MS.k,c=mkC(Math.round(360*k),Math.round(640*k)),g=c.getContext('2d'),acc=PILOTS[key].accent;g.scale(k,k);
  const lg=(y0,y1,stops)=>{const gr=g.createLinearGradient(0,y0,0,y1);stops.forEach(([o,col])=>gr.addColorStop(o,col));return gr};
  // back wall
  g.fillStyle=lg(0,640,[[0,'#1a2036'],[.5,'#232a44'],[1,'#141826']]);g.fillRect(0,0,360,640);
  // open hangar door: sunset sky
  const dx=34,dw=292,dy=70,dh=212;
  g.save();g.beginPath();g.rect(dx,dy,dw,dh);g.clip();
  g.fillStyle=lg(dy,dy+dh,[[0,'#3a3a7a'],[.35,'#8a4f8c'],[.62,'#e0786a'],[.82,'#ffb46a'],[1,'#ffe0a0']]);g.fillRect(dx,dy,dw,dh);
  const sg=g.createRadialGradient(250,214,4,250,214,90);sg.addColorStop(0,'rgba(255,250,210,1)');sg.addColorStop(.18,'rgba(255,236,170,.95)');sg.addColorStop(.2,'rgba(255,220,150,.5)');sg.addColorStop(1,'rgba(255,200,140,0)');
  g.fillStyle=sg;g.fillRect(dx,dy,dw,dh);
  const cloud=(x,y,s,col)=>{g.fillStyle=col;g.beginPath();g.ellipse(x,y,26*s,7*s,0,0,7);g.ellipse(x-12*s,y-4*s,12*s,8*s,0,0,7);g.ellipse(x+8*s,y-6*s,14*s,10*s,0,0,7);g.fill()};
  cloud(100,120,1.2,'rgba(255,190,190,.55)');cloud(286,104,1,'rgba(255,200,200,.5)');cloud(170,160,.8,'rgba(255,214,190,.55)');
  const hills=(base,amp,f,ph,col)=>{g.fillStyle=col;g.beginPath();g.moveTo(dx,dy+dh);for(let x=dx;x<=dx+dw;x+=4)g.lineTo(x,base-Math.abs(Math.sin(x*f+ph))*amp-Math.sin(x*f*2.3+ph)*amp*.25);g.lineTo(dx+dw,dy+dh);g.fill()};
  hills(238,34,.018,1,'#9a5a86');hills(254,24,.026,3,'#6e3e70');hills(268,14,.04,2,'#4a2c56');
  // runway with lights
  g.fillStyle='#3a3048';g.fillRect(dx,268,dw,14);for(let x=dx+6;x<dx+dw;x+=22){g.fillStyle='#ffd27a';g.fillRect(x,274,10,2)}
  g.restore();
  // door frame and girders
  g.fillStyle='#2c3552';g.fillRect(0,0,360,dy);g.fillRect(0,0,dx,300);g.fillRect(dx+dw,0,360-dx-dw,300);
  g.strokeStyle='#11141f';g.lineWidth=3;g.strokeRect(dx,dy,dw,dh);
  g.strokeStyle='#3a4568';g.lineWidth=2;for(let x=0;x<360;x+=40){g.beginPath();g.moveTo(x,0);g.lineTo(x+20,dy-10);g.lineTo(x+40,0);g.stroke()}
  g.fillStyle='#3a4568';g.fillRect(0,dy-12,360,8);
  for(const x of[12,348]){for(let y=dy+10;y<290;y+=26){g.fillStyle='#46527a';g.beginPath();g.arc(x,y,2.4,0,7);g.fill()}}
  // ceiling lamps and soft light cones
  for(const x of[70,180,290]){g.fillStyle='#11141f';g.fillRect(x-16,dy-6,32,7);g.fillStyle='#fff3c8';g.fillRect(x-13,dy-1,26,3);
    const cg=g.createLinearGradient(0,dy,0,PADY+30);cg.addColorStop(0,'rgba(255,240,200,.22)');cg.addColorStop(1,'rgba(255,240,200,0)');
    g.fillStyle=cg;g.beginPath();g.moveTo(x-13,dy+2);g.lineTo(x+13,dy+2);g.lineTo(x+70,PADY+30);g.lineTo(x-70,PADY+30);g.fill()}
  // floor
  g.fillStyle=lg(282,640,[[0,'#3c4560'],[.25,'#2c3348'],[1,'#151a28']]);g.fillRect(0,282,360,358);
  g.strokeStyle='rgba(160,180,220,.12)';g.lineWidth=1;
  for(let i=-8;i<=8;i++){g.beginPath();g.moveTo(180+i*24,282);g.lineTo(180+i*90,640);g.stroke()}
  for(let y=290,s=6;y<640;y+=s,s*=1.35){g.beginPath();g.moveTo(0,y);g.lineTo(360,y);g.stroke()}
  // glossy reflection of the door glow
  const rg=g.createLinearGradient(0,282,0,380);rg.addColorStop(0,'rgba(255,170,110,.28)');rg.addColorStop(1,'rgba(255,170,110,0)');g.fillStyle=rg;g.fillRect(dx,282,dw,100);
  // hazard stripe
  g.save();g.beginPath();g.rect(0,282,360,9);g.clip();g.fillStyle='#1a1a1a';g.fillRect(0,282,360,9);g.fillStyle='#f2c230';
  for(let x=-12;x<370;x+=18){g.beginPath();g.moveTo(x,282);g.lineTo(x+9,282);g.lineTo(x+18,291);g.lineTo(x+9,291);g.fill()}g.restore();
  g.fillStyle=acc;g.globalAlpha=.8;g.fillRect(0,291,360,2);g.globalAlpha=1;
  // lift pad
  g.fillStyle='rgba(0,0,0,.35)';g.beginPath();g.ellipse(MPX,PADY+6,96,24,0,0,7);g.fill();
  g.fillStyle='#262e44';g.beginPath();g.ellipse(MPX,PADY+3,92,22,0,0,7);g.fill();g.strokeStyle='#0f121c';g.lineWidth=2.5;g.stroke();
  const pg=g.createLinearGradient(0,PADY-20,0,PADY+20);pg.addColorStop(0,'#4c5880');pg.addColorStop(1,'#323a58');
  g.fillStyle=pg;g.beginPath();g.ellipse(MPX,PADY,86,19,0,0,7);g.fill();
  g.save();g.shadowColor=acc;g.shadowBlur=12;g.strokeStyle=acc;g.lineWidth=2;g.beginPath();g.ellipse(MPX,PADY,70,14,0,0,7);g.stroke();g.restore();
  for(let i=0;i<14;i++){const a=i/14*6.283;g.fillStyle='#ffe68a';g.beginPath();g.arc(MPX+Math.cos(a)*79,PADY+Math.sin(a)*17,1.6,0,7);g.fill()}
  // props: crates, drums, tool cart
  const OL='#11141f';
  const crate=(x,y,w,h)=>{g.fillStyle='#b07840';g.strokeStyle=OL;g.lineWidth=2;g.beginPath();g.rect(x,y,w,h);g.fill();g.stroke();
    g.fillStyle='#8a5a2c';g.fillRect(x+2,y+h-6,w-4,4);g.strokeStyle='#7a4e26';g.lineWidth=2;g.beginPath();g.moveTo(x+3,y+3);g.lineTo(x+w-3,y+h-3);g.stroke();g.fillStyle='rgba(255,230,180,.35)';g.fillRect(x+2,y+2,w-4,2)};
  crate(300,246,40,36);crate(310,214,28,32);
  const drum=(x,y,col)=>{g.fillStyle=col;g.strokeStyle=OL;g.lineWidth=2;g.beginPath();g.rect(x,y,20,32);g.fill();g.stroke();g.fillStyle='rgba(255,255,255,.3)';g.fillRect(x+4,y+2,4,28);g.fillStyle='rgba(0,0,0,.35)';g.fillRect(x,y+9,20,2);g.fillRect(x,y+22,20,2)};
  drum(318,290,'#c8483a');
  return MS.bg[key]=c;
}
// ---------- stylized cartoon portraits ----------
const POL='#1d1522';
function pF(g,col,path,lw=2.2){g.beginPath();path();g.fillStyle=col;g.fill();if(lw){g.lineWidth=lw;g.lineJoin='round';g.lineCap='round';g.strokeStyle=POL;g.stroke()}}
function pClipShade(g,path,col,shadow){g.save();g.beginPath();path();g.clip();g.beginPath();shadow();g.fillStyle=col;g.fill();g.restore()}
function pHead(g,cx,cy,w,h,top=1){g.moveTo(cx,cy-h);g.bezierCurveTo(cx+w*top,cy-h,cx+w*1.04,cy-h*.25,cx+w*.97,cy+h*.12);g.bezierCurveTo(cx+w*.88,cy+h*.6,cx+w*.42,cy+h*.98,cx,cy+h);
  g.bezierCurveTo(cx-w*.42,cy+h*.98,cx-w*.88,cy+h*.6,cx-w*.97,cy+h*.12);g.bezierCurveTo(cx-w*1.04,cy-h*.25,cx-w*top,cy-h,cx,cy-h);g.closePath()}
function pEye(g,x,y,s,iris,blink,look,lash,flip){
  if(blink){g.strokeStyle=POL;g.lineWidth=2.4;g.lineCap='round';g.beginPath();g.moveTo(x-6.5*s,y);g.quadraticCurveTo(x,y+3*s,x+6.5*s,y);g.stroke();return}
  pF(g,'#fffaf2',()=>g.ellipse(x,y,6.6*s,7.4*s,0,0,7),1.6);
  g.save();g.beginPath();g.ellipse(x,y,6.6*s,7.4*s,0,0,7);g.clip();
  const ix=x+look*2*s,iy=y+.8*s;g.fillStyle=iris;g.beginPath();g.arc(ix,iy,4.7*s,0,7);g.fill();
  g.fillStyle='rgba(0,0,0,.25)';g.beginPath();g.arc(ix,iy-1.8*s,4.7*s,Math.PI*1.05,Math.PI*1.95);g.fill();
  g.fillStyle='#120c10';g.beginPath();g.arc(ix,iy,2.3*s,0,7);g.fill();
  g.fillStyle='#fff';g.beginPath();g.arc(ix-1.6*s,iy-1.9*s,1.4*s,0,7);g.fill();g.beginPath();g.arc(ix+1.6*s,iy+1.6*s,.7*s,0,7);g.fill();
  g.fillStyle='rgba(60,40,60,.18)';g.fillRect(x-8*s,y-8*s,16*s,3*s);g.restore();
  g.strokeStyle=POL;g.lineWidth=2.8;g.lineCap='round';g.beginPath();g.ellipse(x,y,6.6*s,7.4*s,0,Math.PI*1.08,Math.PI*1.92);g.stroke();
  if(lash){const d=flip?-1:1;g.lineWidth=2.2;g.beginPath();g.moveTo(x+d*5.8*s,y-3.6*s);g.lineTo(x+d*9*s,y-6*s);g.moveTo(x+d*4*s,y-5.6*s);g.lineTo(x+d*6.4*s,y-8.6*s);g.stroke()}
}
function pBrow(g,x,y,w,lift,col,th=3.2,flip){g.strokeStyle=col;g.lineWidth=th;g.lineCap='round';g.beginPath();const d=flip?-1:1;g.moveTo(x-d*w,y+1.5-lift*.4);g.quadraticCurveTo(x,y-3-lift,x+d*w,y-lift*.8);g.stroke()}
function pBody(g,cx,top,col,col2){
  const path=()=>{g.moveTo(cx-96,214);g.bezierCurveTo(cx-94,top+26,cx-74,top+2,cx-30,top-2);g.lineTo(cx+30,top-2);g.bezierCurveTo(cx+74,top+2,cx+94,top+26,cx+96,214);g.closePath()};
  pF(g,col,path);pClipShade(g,path,col2,()=>{g.moveTo(cx+18,top-10);g.bezierCurveTo(cx+60,top,cx+90,top+20,cx+100,214);g.lineTo(cx+10,214);g.closePath()});
}
function pNeck(g,cx,y0,y1,skin,skin2,w=12){const path=()=>{g.moveTo(cx-w,y0);g.lineTo(cx-w-1,y1);g.lineTo(cx+w+1,y1);g.lineTo(cx+w,y0);g.closePath()};pF(g,skin,path);
  pClipShade(g,path,skin2,()=>{g.ellipse(cx,y0+2,w+4,9,0,0,7)})}
const PORT={
  vega:{bg:['#8fd0ff','#2a4a9a'],skin:'#f6caa6',skin2:'#e0a07e',hair:'#c8462a',hair2:'#8e2c18',hairHi:'#ec7a4a',iris:'#2f8ab0',label:'CAPT. MORETTI'},
  marco:{bg:['#ffd060','#c0701a'],skin:'#eab48a',skin2:'#c88a62',hair:'#2a1c16',hair2:'#120a06',hairHi:'#5a4030',iris:'#5a3418',label:'"DIAVOLO"'},
  kofi:{bg:['#6af0d0','#14706a'],skin:'#86523a',skin2:'#643826',hair:'#1a110c',hair2:'#0a0604',hairHi:'#3a2a20',iris:'#3a2010',label:'ENG. MENSAH'},
  zyx:{bg:['#b48aff','#3a1c8a'],skin:'#8ad8a0',skin2:'#5aac76',hair:null,iris:'#06060c',label:'ZYX'},
  aiko:{bg:['#b4e8ff','#244a72'],skin:'#e8bd9f',skin2:'#c99078',hair:'#17202c',hair2:'#090f18',hairHi:'#526c84',iris:'#3c9fcb',label:'LT. KATO'},
  rafael:{bg:['#78d8c8','#174b54'],skin:'#c98761',skin2:'#9d6044',hair:'#241a16',hair2:'#0e0908',hairHi:'#5b4032',iris:'#3a765c',label:'LT. COSTA'}
};
function drawPortrait(g,key,t,greet){
  const Q=PORT[key],cx=80,br=Math.sin(t*1.8)*1.2,gr=Math.max(0,Math.min(1,greet)),smile=gr>0?1:0;
  const blink=(t%3.4)<.12||((t+1.3)%7.1)<.1,look=Math.sin(t*.6)*.6;
  // photo backdrop
  const bgG=g.createRadialGradient(cx,70,8,cx,90,130);bgG.addColorStop(0,Q.bg[0]);bgG.addColorStop(1,Q.bg[1]);g.fillStyle=bgG;g.fillRect(0,0,160,170);
  g.save();g.globalAlpha=.16;g.fillStyle='#fff';for(let y=4;y<170;y+=7)for(let x=(y%14?3:0);x<160;x+=7){const r=1.6*(1-y/200);g.beginPath();g.arc(x,y,r,0,7);g.fill()}g.restore();
  g.save();g.globalAlpha=.14;g.strokeStyle='#fff';g.lineWidth=10;for(let i=-4;i<8;i++){g.beginPath();g.moveTo(i*34,0);g.lineTo(i*34+120,170);g.stroke()}g.restore();
  g.save();g.translate(0,br);
  const hy=78,tilt=Math.sin(t*.9)*.03+gr*.07*(key==='marco'?-1:1);
  g.save();g.translate(0,-10);
  if(key==='vega'){
    // back hair
    pF(g,Q.hair,()=>{g.moveTo(cx-34,hy-30);g.bezierCurveTo(cx-60,hy-8,cx-52,hy+56,cx-62,hy+80);g.bezierCurveTo(cx-40,hy+90,cx-20,hy+60,cx-12,hy+40);g.lineTo(cx+12,hy+40);g.bezierCurveTo(cx+24,hy+64,cx+44,hy+92,cx+64,hy+80);g.bezierCurveTo(cx+54,hy+50,cx+62,hy-6,cx+34,hy-30);g.closePath()});
    pBody(g,cx,140,'#7a4a30','#5a321e');
    pNeck(g,cx,hy+30,146,Q.skin,Q.skin2,11);
    // shearling collar and scarf
    pF(g,'#f4e8d0',()=>{g.moveTo(cx-14,140);g.bezierCurveTo(cx-40,138,cx-64,150,cx-70,172);g.lineTo(cx-36,176);g.bezierCurveTo(cx-30,160,cx-22,150,cx-10,148);g.closePath()});
    pF(g,'#f4e8d0',()=>{g.moveTo(cx+14,140);g.bezierCurveTo(cx+40,138,cx+64,150,cx+70,172);g.lineTo(cx+36,176);g.bezierCurveTo(cx+30,160,cx+22,150,cx+10,148);g.closePath()});
    pF(g,'#e8344a',()=>{g.moveTo(cx-14,142);g.quadraticCurveTo(cx,152,cx+14,142);g.lineTo(cx+10,158);g.quadraticCurveTo(cx,164,cx-10,158);g.closePath()});
    pF(g,'#e8344a',()=>{g.moveTo(cx+2,156);g.lineTo(cx+16,182);g.lineTo(cx+4,186);g.lineTo(cx-4,160);g.closePath()});
    g.fillStyle='#c2283c';g.fillRect(cx+4,162,4,14);
  }else if(key==='marco'){
    pBody(g,cx,138,'#2c3a52','#1c2434');
    pNeck(g,cx,hy+30,144,Q.skin,Q.skin2,12);
    pF(g,'#ffb53d',()=>{g.moveTo(cx-16,136);g.quadraticCurveTo(cx,150,cx+16,136);g.lineTo(cx+14,152);g.quadraticCurveTo(cx,160,cx-14,152);g.closePath()});
    pF(g,'#3a4a66',()=>{g.moveTo(cx-16,140);g.lineTo(cx-46,140);g.lineTo(cx-30,178);g.lineTo(cx-14,156);g.closePath()});
    pF(g,'#3a4a66',()=>{g.moveTo(cx+16,140);g.lineTo(cx+46,140);g.lineTo(cx+30,178);g.lineTo(cx+14,156);g.closePath()});
    pF(g,'#ffb53d',()=>{g.moveTo(cx-56,168);g.lineTo(cx-38,162);g.lineTo(cx-36,180);g.lineTo(cx-54,186);g.closePath()},1.6);
    g.fillStyle='#c0301a';g.beginPath();g.moveTo(cx-47,166);g.lineTo(cx-43,178);g.lineTo(cx-51,176);g.fill();
  }else if(key==='aiko'){
    pBody(g,cx,140,'#26384d','#172330');
    pNeck(g,cx,hy+30,146,Q.skin,Q.skin2,11);
    pF(g,'#526c84',()=>{g.moveTo(cx-18,140);g.lineTo(cx-46,142);g.lineTo(cx-30,180);g.lineTo(cx-10,158);g.closePath()});
    pF(g,'#526c84',()=>{g.moveTo(cx+18,140);g.lineTo(cx+46,142);g.lineTo(cx+30,180);g.lineTo(cx+10,158);g.closePath()});
    pF(g,'#73dfff',()=>{g.moveTo(cx-3,148);g.lineTo(cx+3,148);g.lineTo(cx+2,188);g.lineTo(cx-2,188);g.closePath()},1.4);
  }else if(key==='rafael'){
    pBody(g,cx,140,'#23616a','#153e46');
    pNeck(g,cx,hy+30,146,Q.skin,Q.skin2,13);
    pF(g,'#e1e6dc',()=>{g.moveTo(cx-16,140);g.quadraticCurveTo(cx,150,cx+16,140);g.lineTo(cx+10,164);g.lineTo(cx-10,164);g.closePath()});
    pF(g,'#247f88',()=>{g.moveTo(cx-18,145);g.lineTo(cx-48,150);g.lineTo(cx-28,180);g.lineTo(cx-8,160);g.closePath()});
    pF(g,'#247f88',()=>{g.moveTo(cx+18,145);g.lineTo(cx+48,150);g.lineTo(cx+28,180);g.lineTo(cx+8,160);g.closePath()});
  }else if(key==='kofi'){
    pBody(g,cx,140,'#2f7058','#1f4a3a');
    pNeck(g,cx,hy+30,146,Q.skin,Q.skin2,13);
    pF(g,'#3c8a6c',()=>{g.moveTo(cx-14,142);g.lineTo(cx-40,140);g.lineTo(cx-26,170);g.lineTo(cx-8,154);g.closePath()});
    pF(g,'#3c8a6c',()=>{g.moveTo(cx+14,142);g.lineTo(cx+40,140);g.lineTo(cx+26,170);g.lineTo(cx+8,154);g.closePath()});
    g.fillStyle='#3fe0c0';g.fillRect(cx-2,152,4,40);
    pF(g,'#e8e2d0',()=>{g.rect(cx+30,166,28,14)},1.6);g.fillStyle='#2f7058';g.fillRect(cx+33,171,22,2);g.fillRect(cx+33,175,14,2);
  }else{
    pBody(g,cx,142,'#4c36a0','#2e2068');
    pNeck(g,cx,hy+30,148,Q.skin,Q.skin2,9);
    pF(g,'#3a2880',()=>{g.moveTo(cx-30,150);g.lineTo(cx-24,126);g.quadraticCurveTo(cx,134,cx+24,126);g.lineTo(cx+30,150);g.quadraticCurveTo(cx,160,cx-30,150);g.closePath()});
    g.save();g.shadowColor='#3ef0e0';g.shadowBlur=8;g.strokeStyle='#3ef0e0';g.lineWidth=2;g.beginPath();g.moveTo(cx-26,148);g.quadraticCurveTo(cx,157,cx+26,148);g.moveTo(cx,157);g.lineTo(cx,200);g.moveTo(cx-60,170);g.lineTo(cx-34,190);g.moveTo(cx+60,170);g.lineTo(cx+34,190);g.stroke();g.restore();
  }
  g.restore();
  // ---- head (tilts around the neck) ----
  g.save();g.translate(cx,hy+36);g.rotate(tilt);g.translate(-cx,-(hy+36));
  const isZ=key==='zyx',isA=key==='aiko',isR=key==='rafael',hw=isZ?33:30,hh=isZ?40:36,top=isZ?1.35:1;
  const head=()=>pHead(g,cx,hy,hw,hh,top);
  if(key==='marco'||key==='kofi'||isR){for(const s of[-1,1]){pF(g,Q.skin,()=>g.ellipse(cx+s*30,hy+6,6,8.5,0,0,7));g.fillStyle=Q.skin2;g.beginPath();g.ellipse(cx+s*30.5,hy+6,2.6,4.5,0,0,7);g.fill()}}
  if(isZ){ // antennae behind the head
    for(const s of[-1,1]){const sw=Math.sin(t*2.2+s)*4,tx=cx+s*30+sw,ty=hy-66;g.strokeStyle=POL;g.lineWidth=5;g.lineCap='round';g.beginPath();g.moveTo(cx+s*12,hy-34);g.quadraticCurveTo(cx+s*16,hy-58,tx,ty);g.stroke();
      g.strokeStyle=Q.skin;g.lineWidth=2.6;g.stroke();g.save();g.shadowColor='#3ef0e0';g.shadowBlur=12;pF(g,'#7ffff0',()=>g.arc(tx,ty,5.5,0,7),2);g.restore();g.fillStyle='#fff';g.beginPath();g.arc(tx-1.6,ty-1.6,1.6,0,7);g.fill()}}
  pF(g,Q.skin,head,2.4);
  pClipShade(g,head,Q.skin2,()=>{g.ellipse(cx+hw*1.05,hy+8,hw*.42,hh*1.2,0,0,7);g.ellipse(cx,hy+hh*1.12,hw*.9,hh*.24,0,0,7)});
  pClipShade(g,head,'rgba(255,255,255,.22)',()=>{g.ellipse(cx-hw*.42,hy-hh*.5,hw*.32,hh*.2,-.4,0,7)});
  // cheeks
  g.fillStyle=isZ?'rgba(62,240,224,.0)':'rgba(240,96,96,.28)';for(const s of[-1,1]){g.beginPath();g.ellipse(cx+s*18,hy+15,6,3.6,0,0,7);g.fill()}
  const ey=hy+4;
  if(key==='vega'){
    g.fillStyle='rgba(176,96,60,.55)';for(const[x,y]of[[-20,12],[-16,14],[-22,15],[16,12],[20,14],[14,15],[19,10]]){g.beginPath();g.arc(cx+x,hy+y,.9,0,7);g.fill()}
    pEye(g,cx-13,ey,1,Q.iris,blink,look,1,true);pEye(g,cx+13,ey,1,Q.iris,blink,look,1,false);
    pBrow(g,cx-13,ey-12,7,smile*2,Q.hair2,3,true);pBrow(g,cx+13,ey-12,7,smile*2+1,Q.hair2,3);
    g.strokeStyle=Q.skin2;g.lineWidth=2;g.beginPath();g.moveTo(cx+1,hy+10);g.quadraticCurveTo(cx+4,hy+16,cx,hy+17);g.stroke();
    if(smile)pF(g,'#7a1c26',()=>{g.moveTo(cx-10,hy+23);g.quadraticCurveTo(cx,hy+25,cx+10,hy+22);g.quadraticCurveTo(cx+2,hy+34,cx-10,hy+23);g.closePath()},2),g.fillStyle='#fff',g.fillRect(cx-7,hy+23.5,14,2.6);
    else{g.strokeStyle=POL;g.lineWidth=2.4;g.beginPath();g.moveTo(cx-9,hy+24);g.quadraticCurveTo(cx+1,hy+29,cx+10,hy+22);g.stroke();g.fillStyle='rgba(200,80,90,.5)';g.beginPath();g.ellipse(cx+1,hy+28,4,1.4,0,0,7);g.fill()}
    // bangs and goggles
    pF(g,Q.hair,()=>{g.moveTo(cx-32,hy-6);g.bezierCurveTo(cx-38,hy-40,cx-8,hy-46,cx+10,hy-42);g.bezierCurveTo(cx+34,hy-40,cx+40,hy-18,cx+32,hy+6);g.bezierCurveTo(cx+26,hy-14,cx+12,hy-22,cx-4,hy-24);g.bezierCurveTo(cx-14,hy-12,cx-24,hy-12,cx-32,hy-6);g.closePath()});
    g.strokeStyle=Q.hairHi;g.lineWidth=2;g.beginPath();g.moveTo(cx-18,hy-34);g.quadraticCurveTo(cx,hy-40,cx+16,hy-34);g.stroke();
    pF(g,'#6a4428',()=>{g.moveTo(cx-34,hy-24);g.quadraticCurveTo(cx,hy-36,cx+34,hy-24);g.lineTo(cx+34,hy-18);g.quadraticCurveTo(cx,hy-30,cx-34,hy-18);g.closePath()},1.8);
    for(const s of[-1,1]){pF(g,'#d8a848',()=>g.arc(cx+s*12,hy-28,10,0,7),2.2);const lg2=g.createLinearGradient(0,hy-36,0,hy-20);lg2.addColorStop(0,'#bff4ff');lg2.addColorStop(1,'#2a7a9a');
      pF(g,lg2,()=>g.arc(cx+s*12,hy-28,7,0,7),1.4);g.fillStyle='rgba(255,255,255,.8)';g.beginPath();g.ellipse(cx+s*12-2.5,hy-31,2.6,1.6,-.5,0,7);g.fill()}
  }else if(key==='marco'){
    pClipShade(g,head,'rgba(50,30,24,.2)',()=>{g.moveTo(cx-hw,hy+8);g.quadraticCurveTo(cx,hy+20,cx+hw,hy+8);g.lineTo(cx+hw,hy+hh);g.lineTo(cx-hw,hy+hh);g.closePath()});
    g.fillStyle='rgba(40,24,20,.35)';for(let i=0;i<26;i++){const a=h2(i,3)*Math.PI-.0,r=20+h2(i,7)*8;g.beginPath();g.arc(cx+Math.cos(a)*r*.9,hy+16+Math.sin(a)*r*.7,.7,0,7);g.fill()}
    pBrow(g,cx-13,ey-14,8,smile*3+2,Q.hair,3.6,true);pBrow(g,cx+13,ey-14,8,smile*1,Q.hair,3.6);
    // aviators
    const lens=s=>()=>{g.moveTo(cx+s*3,ey-6);g.lineTo(cx+s*22,ey-7);g.quadraticCurveTo(cx+s*24,ey+8,cx+s*14,ey+9);g.quadraticCurveTo(cx+s*4,ey+8,cx+s*3,ey-6);g.closePath()};
    for(const s of[-1,1]){const lg2=g.createLinearGradient(0,ey-7,0,ey+9);lg2.addColorStop(0,'#2a1c30');lg2.addColorStop(.55,'#6a3a40');lg2.addColorStop(1,'#ffb050');pF(g,lg2,lens(s),2.2);
      g.strokeStyle='#e8c060';g.lineWidth=1.4;g.beginPath();lens(s)();g.stroke();g.fillStyle='rgba(255,255,255,.6)';g.beginPath();g.moveTo(cx+s*8,ey-4);g.lineTo(cx+s*12,ey-4);g.lineTo(cx+s*7,ey+4);g.lineTo(cx+s*5,ey+3);g.fill()}
    g.strokeStyle='#e8c060';g.lineWidth=1.6;g.beginPath();g.moveTo(cx-3,ey-5);g.quadraticCurveTo(cx,ey-7,cx+3,ey-5);g.moveTo(cx-22,ey-6);g.lineTo(cx-30,ey-2);g.moveTo(cx+22,ey-6);g.lineTo(cx+30,ey-2);g.stroke();
    g.strokeStyle=Q.skin2;g.lineWidth=2.2;g.beginPath();g.moveTo(cx+1,hy+10);g.quadraticCurveTo(cx+5,hy+17,cx,hy+18);g.stroke();
    // big grin
    pF(g,'#5a1a1a',()=>{g.moveTo(cx-14,hy+22);g.quadraticCurveTo(cx,hy+25,cx+15,hy+20);g.quadraticCurveTo(cx+10,hy+36+smile*3,cx-1,hy+36+smile*3);g.quadraticCurveTo(cx-12,hy+34,cx-14,hy+22);g.closePath()},2.2);
    g.save();g.beginPath();g.moveTo(cx-14,hy+22);g.quadraticCurveTo(cx,hy+25,cx+15,hy+20);g.quadraticCurveTo(cx+10,hy+36+smile*3,cx-1,hy+36+smile*3);g.quadraticCurveTo(cx-12,hy+34,cx-14,hy+22);g.clip();
    g.fillStyle='#fff';g.fillRect(cx-16,hy+18,32,6.5);g.fillStyle='#e05a5a';g.beginPath();g.ellipse(cx,hy+38+smile*3,8,5,0,0,7);g.fill();g.restore();
    g.strokeStyle=Q.skin2;g.lineWidth=1.6;g.beginPath();g.arc(cx-18,hy+24,4,-1.2,1);g.arc(cx+19,hy+22,4,2.1,4.3);g.stroke();
    // pompadour
    pF(g,Q.hair,()=>{g.moveTo(cx-31,hy-2);g.bezierCurveTo(cx-38,hy-30,cx-30,hy-56,cx-2,hy-58);g.bezierCurveTo(cx+24,hy-62,cx+46,hy-50,cx+40,hy-34);g.bezierCurveTo(cx+36,hy-24,cx+32,hy-14,cx+31,hy-2);g.bezierCurveTo(cx+26,hy-20,cx+10,hy-26,cx-6,hy-28);g.bezierCurveTo(cx-20,hy-26,cx-28,hy-14,cx-31,hy-2);g.closePath()});
    g.strokeStyle=Q.hairHi;g.lineWidth=2.2;g.beginPath();g.moveTo(cx-22,hy-36);g.bezierCurveTo(cx-14,hy-52,cx+14,hy-56,cx+30,hy-44);g.moveTo(cx-14,hy-30);g.bezierCurveTo(cx-4,hy-44,cx+18,hy-46,cx+30,hy-36);g.stroke();
  }else if(isA){
    // swept dark hair, flight cap and blue-tinted visor.
    pF(g,Q.hair,()=>{g.moveTo(cx-32,hy-8);g.bezierCurveTo(cx-38,hy-40,cx-18,hy-54,cx+8,hy-48);g.bezierCurveTo(cx+36,hy-44,cx+40,hy-18,cx+31,hy+5);g.bezierCurveTo(cx+19,hy-14,cx+8,hy-18,cx-3,hy-22);g.bezierCurveTo(cx-15,hy-12,cx-23,hy-10,cx-32,hy-8);g.closePath()});
    pEye(g,cx-13,ey,1,Q.iris,blink,look,1,true);pEye(g,cx+13,ey,1,Q.iris,blink,look,1,false);
    pBrow(g,cx-13,ey-13,8,smile*2,Q.hair,3,true);pBrow(g,cx+13,ey-13,8,smile*2,Q.hair,3);
    pF(g,'#26384d',()=>{g.moveTo(cx-34,hy-24);g.quadraticCurveTo(cx,hy-36,cx+34,hy-24);g.lineTo(cx+34,hy-17);g.quadraticCurveTo(cx,hy-29,cx-34,hy-17);g.closePath()},1.8);
    for(const s of[-1,1]){const lens=g.createLinearGradient(0,hy-34,0,hy-19);lens.addColorStop(0,'#e5fbff');lens.addColorStop(1,'#3985a8');pF(g,lens,()=>{if(g.roundRect)g.roundRect(cx+s*12-9,hy-31,18,10,4);else g.rect(cx+s*12-9,hy-31,18,10)},1.5)}
    g.strokeStyle=Q.skin2;g.lineWidth=2;g.beginPath();g.moveTo(cx,hy+10);g.lineTo(cx-1,hy+17);g.stroke();
    g.strokeStyle=POL;g.lineWidth=2.2;g.beginPath();g.moveTo(cx-8,hy+25);g.quadraticCurveTo(cx,hy+28,cx+9,hy+23);g.stroke();
  }else if(isR){
    // short curls, open flight helmet and a confident pilot's expression.
    pF(g,Q.hair,()=>{g.moveTo(cx-30,hy-7);g.bezierCurveTo(cx-34,hy-34,cx-18,hy-42,cx,hy-40);g.bezierCurveTo(cx+20,hy-42,cx+34,hy-30,cx+30,hy-7);g.lineTo(cx+24,hy-17);g.quadraticCurveTo(cx,hy-25,cx-24,hy-16);g.closePath()});
    pEye(g,cx-13,ey,1,Q.iris,blink,look,0);pEye(g,cx+13,ey,1,Q.iris,blink,look,0);
    pBrow(g,cx-13,ey-12,8,smile*2,Q.hair,3.6,true);pBrow(g,cx+13,ey-12,8,smile*2,Q.hair,3.6);
    pF(g,'#174b54',()=>{g.moveTo(cx-32,hy-28);g.quadraticCurveTo(cx,hy-40,cx+32,hy-28);g.lineTo(cx+29,hy-18);g.quadraticCurveTo(cx,hy-28,cx-29,hy-18);g.closePath()},1.8);
    g.strokeStyle='#d9e7df';g.lineWidth=2;g.beginPath();g.moveTo(cx-30,hy-20);g.lineTo(cx+30,hy-20);g.stroke();
    g.strokeStyle=Q.skin2;g.lineWidth=2;g.beginPath();g.moveTo(cx+1,hy+10);g.quadraticCurveTo(cx+5,hy+16,cx,hy+17);g.stroke();
    pF(g,Q.hair,()=>{g.moveTo(cx-26,hy+10);g.quadraticCurveTo(cx-24,hy+34,cx,hy+35);g.quadraticCurveTo(cx+24,hy+34,cx+26,hy+10);g.quadraticCurveTo(cx+15,hy+25,cx,hy+24);g.quadraticCurveTo(cx-15,hy+25,cx-26,hy+10);g.closePath()},1.2);
    g.strokeStyle=POL;g.lineWidth=2.2;g.beginPath();g.moveTo(cx-9,hy+25);g.quadraticCurveTo(cx,hy+29,cx+10,hy+24);g.stroke();
  }else if(key==='kofi'){
    // short hair cap and headset band
    pF(g,Q.hair,()=>{g.moveTo(cx-30,hy-8);g.bezierCurveTo(cx-34,hy-34,cx-18,hy-42,cx,hy-42);g.bezierCurveTo(cx+18,hy-42,cx+34,hy-34,cx+30,hy-8);g.bezierCurveTo(cx+26,hy-22,cx+16,hy-26,cx,hy-26);g.bezierCurveTo(cx-16,hy-26,cx-26,hy-22,cx-30,hy-8);g.closePath()});
    g.fillStyle='rgba(255,255,255,.08)';for(let i=0;i<30;i++){g.beginPath();g.arc(cx-24+h2(i,1)*48,hy-38+h2(i,2)*12,.8,0,7);g.fill()}
    pEye(g,cx-13,ey,1,Q.iris,blink,look,0);pEye(g,cx+13,ey,1,Q.iris,blink,look,0);
    pBrow(g,cx-13,ey-12,8,smile*2,Q.hair,4,true);pBrow(g,cx+13,ey-12,8,smile*2,Q.hair,4);
    g.strokeStyle=Q.skin2;g.lineWidth=2.4;g.beginPath();g.moveTo(cx-5,hy+15);g.quadraticCurveTo(cx,hy+19,cx+5,hy+15);g.stroke();
    // beard
    pF(g,Q.hair,()=>{g.moveTo(cx-29,hy+8);g.bezierCurveTo(cx-26,hy+30,cx-14,hy+38,cx,hy+38);g.bezierCurveTo(cx+14,hy+38,cx+26,hy+30,cx+29,hy+8);g.bezierCurveTo(cx+24,hy+24,cx+14,hy+30,cx,hy+30);g.bezierCurveTo(cx-14,hy+30,cx-24,hy+24,cx-29,hy+8);g.closePath()},1.6);
    pF(g,Q.hair,()=>{g.moveTo(cx-12,hy+21);g.quadraticCurveTo(cx,hy+17,cx+12,hy+21);g.quadraticCurveTo(cx,hy+20,cx-12,hy+21);g.closePath()},2.2);
    pF(g,'#5a1a1a',()=>{g.moveTo(cx-10,hy+23);g.quadraticCurveTo(cx,hy+25,cx+10,hy+23);g.quadraticCurveTo(cx,hy+31+smile*2,cx-10,hy+23);g.closePath()},1.8);
    g.fillStyle='#fff';g.fillRect(cx-8,hy+23.4,16,2.4);
    // headset
    g.strokeStyle=POL;g.lineWidth=5.5;g.beginPath();g.arc(cx,hy-2,35,Math.PI*1.08,Math.PI*1.92);g.stroke();g.strokeStyle='#4a5260';g.lineWidth=3;g.stroke();
    pF(g,'#3a4250',()=>g.ellipse(cx-33,hy+4,8,11,0,0,7),2.2);pF(g,'#3fe0c0',()=>g.ellipse(cx-35,hy+4,3.5,6,0,0,7),1.4);
    g.strokeStyle=POL;g.lineWidth=3.8;g.beginPath();g.moveTo(cx-34,hy+12);g.quadraticCurveTo(cx-30,hy+30,cx-14,hy+28);g.stroke();g.strokeStyle='#4a5260';g.lineWidth=1.8;g.stroke();
    pF(g,'#2a2e36',()=>g.ellipse(cx-13,hy+28,3.6,3,0,0,7),1.6);
  }else{
    // big almond eyes
    for(const s of[-1,1]){const ex=cx+s*14,eyy=ey-2;
      if(blink){g.strokeStyle=POL;g.lineWidth=2.6;g.beginPath();g.moveTo(ex-s*9,eyy-2);g.quadraticCurveTo(ex,eyy+4,ex+s*9,eyy+3);g.stroke();continue}
      pF(g,'#06060c',()=>{g.save();g.translate(ex,eyy);g.rotate(s*.38);g.ellipse(0,0,11,7.6,0,0,7);g.restore()},2);
      g.fillStyle='#3ef0e0';g.beginPath();g.ellipse(ex-3+look*2,eyy-2.5,3,2,s*.38,0,7);g.fill();g.fillStyle='#b48aff';g.beginPath();g.arc(ex+3+look*2,eyy+2.5,1.3,0,7);g.fill()}
    g.fillStyle=Q.skin2;for(const s of[-1,1]){g.beginPath();g.ellipse(cx+s*2.6,hy+14,1.2,1.8,0,0,7);g.fill()}
    g.save();g.shadowColor='#3ef0e0';g.shadowBlur=6;g.strokeStyle='#3ef0e0';g.lineWidth=1.8;g.lineCap='round';
    for(const s of[-1,1])for(let i=0;i<3;i++){g.beginPath();g.moveTo(cx+s*(20+i*.5),hy+12+i*4.5);g.lineTo(cx+s*(27-i),hy+11+i*4.5);g.stroke()}g.restore();
    if(smile){pF(g,'#2a103a',()=>{g.moveTo(cx-8,hy+23);g.quadraticCurveTo(cx,hy+25,cx+8,hy+23);g.quadraticCurveTo(cx,hy+31,cx-8,hy+23);g.closePath()},2)}
    else{g.strokeStyle=POL;g.lineWidth=2.4;g.beginPath();g.moveTo(cx-7,hy+24);g.quadraticCurveTo(cx+1,hy+27,cx+8,hy+21);g.stroke()}
    g.strokeStyle='rgba(30,70,40,.4)';g.lineWidth=1.6;g.beginPath();g.moveTo(cx-10,hy-28);g.quadraticCurveTo(cx-4,hy-32,cx+2,hy-28);g.moveTo(cx+6,hy-32);g.quadraticCurveTo(cx+12,hy-36,cx+18,hy-31);g.stroke();
  }
  g.restore();g.restore();
  // rim light in the pilot's color
  const vg=g.createRadialGradient(80,90,60,80,90,130);vg.addColorStop(0,'rgba(0,0,0,0)');vg.addColorStop(1,'rgba(0,0,0,.35)');g.fillStyle=vg;g.fillRect(0,0,160,170);
}
function drawCard(g,key,t,greet){
  const Q=PORT[key];
  g.save();g.shadowColor='rgba(0,0,0,.5)';g.shadowBlur=14;g.shadowOffsetY=6;g.fillStyle='#f5efe2';g.beginPath();g.roundRect?g.roundRect(-8,-8,160,202,6):g.rect(-8,-8,160,202);g.fill();g.restore();
  g.save();g.beginPath();g.rect(0,0,144,152);g.clip();g.scale(.9,.894);drawPortrait(g,key,t,greet);g.restore();
  g.strokeStyle='rgba(0,0,0,.25)';g.lineWidth=1;g.strokeRect(.5,.5,143,151);
  g.fillStyle='#2a2430';g.font="700 15px 'Chakra Petch',system-ui,sans-serif";g.textAlign='center';g.textBaseline='middle';g.fillText(Q.label,72,172);
  g.fillStyle=PILOTS[key].accent;g.fillRect(40,183,64,2.5);
  // tape
  g.save();g.translate(72,-8);g.rotate(-.06);g.fillStyle='rgba(240,226,180,.78)';g.fillRect(-24,-8,48,16);g.fillStyle='rgba(255,255,255,.25)';g.fillRect(-24,-8,48,4);g.restore();
}

function drawAircraftNative(g,key,bob=0){
  // Temporary authored vector aircraft for the WebGL-free Hangar.
  // Distinct airframe silhouettes are used until the final G3 sprite atlas is ready.
  const p=PILOTS[key],plane=p.plane,main='#'+p.col.main.toString(16).padStart(6,'0'),second='#'+p.col.second.toString(16).padStart(6,'0'),dark='#'+p.col.dark.toString(16).padStart(6,'0');
  const twin=plane.includes('LIGHTNING'),large=plane.includes('DAUNTLESS')||plane.includes('DEVASTATOR');
  g.save();g.translate(MPX,MPY+10+bob);g.rotate(MS.yaw*.42);g.scale(1.02,1.02);
  // soft contact shadow and a restrained propeller disc
  g.save();g.translate(3,5);g.fillStyle='rgba(0,0,0,.42)';g.beginPath();g.ellipse(0,0,twin?49:large?47:42,67,0,0,7);g.fill();g.restore();
  g.strokeStyle='rgba(210,235,245,.25)';g.lineWidth=1.2;g.beginPath();g.ellipse(0,-47,15,4,0,0,7);g.stroke();
  const fill=(path,colors=[main,second])=>{g.beginPath();path();const gr=g.createLinearGradient(-55,-5,55,18);gr.addColorStop(0,colors[1]);gr.addColorStop(.48,colors[0]);gr.addColorStop(1,dark);g.fillStyle=gr;g.fill();g.strokeStyle='#17212a';g.lineWidth=2;g.lineJoin='round';g.stroke()};
  if(twin){
    // P-38: central nacelle, twin engine booms and connecting tailplane.
    fill(()=>{g.moveTo(-8,-28);g.lineTo(-54,-11);g.lineTo(-58,7);g.lineTo(-15,5);g.lineTo(-12,30);g.lineTo(-27,45);g.lineTo(-27,51);g.lineTo(0,45);g.lineTo(27,51);g.lineTo(27,45);g.lineTo(12,30);g.lineTo(15,5);g.lineTo(58,7);g.lineTo(54,-11);g.lineTo(8,-28);g.closePath()});
    for(const x of[-29,29]){fill(()=>{g.moveTo(x-7,-28);g.lineTo(x-9,35);g.lineTo(x-15,47);g.lineTo(x+15,47);g.lineTo(x+9,35);g.lineTo(x+7,-28);g.closePath()},[second,main]);g.fillStyle=dark;g.fillRect(x-2,-24,4,46)}
    g.fillStyle=second;g.beginPath();g.ellipse(0,43,26,4,0,0,7);g.fill();
  }else{
    const span=large?68:plane.includes('WARHAWK')?64:60;
    fill(()=>{g.moveTo(0,-28);g.lineTo(-span*.25,-20);g.lineTo(-span,-5);g.lineTo(-span*.93,15);g.lineTo(-15,9);g.lineTo(-13,34);g.lineTo(-27,48);g.lineTo(-27,54);g.lineTo(0,48);g.lineTo(27,54);g.lineTo(27,48);g.lineTo(13,34);g.lineTo(15,9);g.lineTo(span*.93,15);g.lineTo(span,-5);g.lineTo(span*.25,-20);g.closePath()});
    // Ailerons, flaps and separate horizontal tail surfaces.
    g.strokeStyle='rgba(12,23,29,.72)';g.lineWidth=1;g.beginPath();
    g.moveTo(-span*.78,9);g.lineTo(-18,5);g.moveTo(span*.78,9);g.lineTo(18,5);
    g.moveTo(-13,30);g.lineTo(13,30);g.moveTo(-22,47);g.lineTo(22,47);g.stroke();
  }
  // Fuselage, spine and cockpit glazing.
  fill(()=>{g.moveTo(0,-57);g.bezierCurveTo(7,-48,7,-24,6,-5);g.lineTo(5,37);g.lineTo(0,55);g.lineTo(-5,37);g.lineTo(-6,-5);g.bezierCurveTo(-7,-24,-7,-48,0,-57);g.closePath()},[second,main]);
  g.fillStyle='rgba(10,24,34,.88)';g.beginPath();g.ellipse(0,-13,4.2,12,0,0,7);g.fill();g.strokeStyle='rgba(220,237,240,.7)';g.lineWidth=1;g.stroke();
  g.fillStyle='rgba(196,225,230,.38)';g.beginPath();g.ellipse(-1.3,-17,1.2,5,-.1,0,7);g.fill();
  // National insignia: restrained 1942 US roundels on both wings.
  for(const x of[-(twin?43:large?49:43),twin?43:large?49:43]){
    g.fillStyle='#e7e8df';g.beginPath();g.arc(x,2,6.2,0,7);g.fill();g.fillStyle='#355d83';g.beginPath();g.arc(x,2,4.1,0,7);g.fill();
    g.fillStyle='#e7e8df';g.beginPath();g.arc(x,2,1.5,0,7);g.fill();
  }
  // Nose spinner and propeller blades.
  g.fillStyle='#202a32';g.beginPath();g.ellipse(0,-57,2.7,3.8,0,0,7);g.fill();
  g.strokeStyle='rgba(210,220,220,.72)';g.lineWidth=2;g.beginPath();g.moveTo(0,-61);g.lineTo(0,-72);g.moveTo(-7,-57);g.lineTo(7,-57);g.stroke();
  // Exhausts, access panels and rivet hints.
  g.fillStyle='rgba(255,176,88,.78)';for(const x of[-7,7])g.fillRect(x-1,-31,2,5);
  g.strokeStyle='rgba(230,235,220,.34)';g.lineWidth=.65;g.beginPath();g.moveTo(-3,-4);g.lineTo(-3,28);g.moveTo(3,-4);g.lineTo(3,28);g.moveTo(-10,-2);g.lineTo(-16,-2);g.moveTo(10,-2);g.lineTo(16,-2);g.stroke();
  g.restore();
}
function msFrame(now){
  if(!MS.run)return;const dt=Math.min(.05,(now-MS.last)/1000);MS.last=now;MS.t+=dt;if(MS.greet>0)MS.greet-=dt;MS.slide=Math.max(0,MS.slide-dt*3.5);
  msResize();
  const key=PILOT_KEYS[MS.sel],g=MS.cv.getContext('2d'),k=MS.k;g.setTransform(1,0,0,1,0,0);g.imageSmoothingEnabled=true;
  g.drawImage(msBg(key),0,0);g.setTransform(k,0,0,k,0,0);
  if(!MS.drag){MS.yaw+=MS.spin*dt;MS.spin*=Math.pow(.04,dt);MS.hold-=dt;if(MS.hold<=0)MS.yaw+=dt*.55;MS.pitch*=Math.pow(.3,dt)}
  // In the Flight Deck the pilot is represented by the crew portraits in the UI;
  // keep the large character card for the dedicated aircraft inspection screen.
  if(!MS.menu){const sl=MS.slide*MS.slide;g.save();g.globalAlpha=1-sl;g.translate(22-sl*120,160);g.rotate(-.06+Math.sin(MS.t*.8)*.006);g.scale(.84,.84);drawCard(g,key,MS.t,MS.greet);g.restore()}
  const bob=Math.sin(MS.t*1.6)*2;
  g.fillStyle='rgba(0,0,0,.4)';g.beginPath();g.ellipse(MPX,PADY,54-bob,11,0,0,7);g.fill();
  if(MS.r){
    const M=msModel(key);if(MS.cur!==M){if(MS.cur)MS.scene.remove(MS.cur.pitch);MS.scene.add(M.pitch);MS.cur=M}
    M.yaw.rotation.z=MS.yaw;M.pitch.rotation.x=MS.pitch;M.pitch.position.z=bob;
    MS.r.render(MS.scene,MS.cam);
    const img=MS.r.domElement,mg=MS.mask.getContext('2d'),mw=MS.mask.width,mh=MS.mask.height;mg.globalCompositeOperation='source-over';mg.clearRect(0,0,mw,mh);mg.drawImage(img,0,0);mg.globalCompositeOperation='source-in';mg.fillStyle='#11101a';mg.fillRect(0,0,mw,mh);
    const px=MPX-MPW/2,py=MPY-MPH/2,o=1.6;for(let a=0;a<8;a++)g.drawImage(MS.mask,px+Math.cos(a*.785)*o,py+Math.sin(a*.785)*o,MPW,MPH);g.drawImage(img,px,py,MPW,MPH);
  }else if(SPR){g.save();g.translate(MPX,MPY+10);g.rotate(MS.yaw);g.drawImage(SPR.hero[key].c,-55,-55,110,110);g.restore()}else{drawAircraftNative(g,key,bob)}
  MS.raf=requestAnimationFrame(msFrame);
}
function msStart(){msInit();MS.cv.hidden=false;if(!MS.run){MS.run=true;MS.last=performance.now();MS.raf=requestAnimationFrame(msFrame)}}
function msStop(){MS.run=false;cancelAnimationFrame(MS.raf);if(MS.cv)MS.cv.hidden=true}

export { MPH, MPW, MPX, MPY, MS, PADY, POL, PORT, drawCard, drawPortrait, mkC, msBg, msFrame, msInit, msModel, msResize, msScale, msStart, msStop, pBody, pBrow, pClipShade, pEye, pF, pHead, pNeck };
