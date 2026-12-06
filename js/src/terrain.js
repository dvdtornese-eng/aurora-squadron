// Aurora Squadron — Mondo: rumore, temi e palette dei quadri, campionamento del terreno e pittura dei pezzi di mappa (terreno illustrato, oggetti, strade, ferrovie).
import { CH, CS, H, W, clamp } from './core.js';
import { MIST } from './actors2d.js';
import { G } from './state.js';
import { buildScript } from './spawn.js';
import { glowSpr } from './renderers.js';

let S;
function mulberry(a){return function(){a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
let SR=Math.random; // seeded random used by every scripted spawn
function newSeed(n=1){const r=mulberry(n*104729+7);S={x:r()*9000,y:r()*9000,a:r()*6.3,b:r()*6.3,c:r()*6.3}}
function h2(x,y){let n=(Math.imul(x|0,374761393)+Math.imul(y|0,668265263))|0;n=Math.imul(n^(n>>>13),1274126177);n^=n>>>16;return (n>>>0)/4294967296}
function vn(x,y){const xi=Math.floor(x),yi=Math.floor(y),xf=x-xi,yf=y-yi,u=xf*xf*(3-2*xf),v=yf*yf*(3-2*yf);
  const a=h2(xi,yi),b=h2(xi+1,yi),c=h2(xi,yi+1),d=h2(xi+1,yi+1);return a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v}
function fbm(x,y,o=4){let s=0,a=.5,f=1,n=0;for(let i=0;i<o;i++){s+=a*vn(x*f+i*17.3,y*f-i*9.1);n+=a;f*=2;a*=.5}return s/n}
function ridged(x,y,o){let s=0,a=.5,f=1,w=1;for(let i=0;i<o;i++){let n=1-Math.abs(vn(x*f+i*31.7,y*f-i*7.3)*2-1);n*=n*w;w=clamp(n*1.6);s+=n*a;f*=2.03;a*=.5}return s}
const ss=(a,b,v)=>{const t=clamp((v-a)/(b-a));return t*t*(3-2*t)};
const roadX=wy=>W/2+105*Math.sin((wy+S.y)/1300)+38*Math.sin((wy+S.y)/420);
const riverX=wy=>W/2+100*Math.sin((wy+S.y)/760+S.a)+50*Math.sin((wy+S.y)/290+S.b);
const riverW=wy=>36+12*Math.sin((wy+S.y)/520+S.c);
const canalX=wy=>W/2+120*Math.sin((wy+S.y)/900+S.b);
const lavaX=wy=>W/2+115*Math.sin((wy+S.y)/640+S.a)+45*Math.sin((wy+S.y)/240+S.b);
// railway: mirrors the road so the two cross now and then (level crossings); no rails on the islands
const railX=wy=>W/2-(roadX(wy)-W/2)*.85+30*Math.sin((wy+S.y)/650);
// Each world has its own identity: only some have roads or railways, each has its own sky, weather and color grade.
const WORLD={ocean:{clouds:.5,wx:'glint'},river:{road:1,rail:1,clouds:1,haze:1},desert:{wx:'dust'},mountain:{clouds:.4,haze:1,wx:'snow'},medieval:{road:1,clouds:1,haze:1},
  islands:{road:1,rail:1,clouds:.5,haze:1},alien:{wx:'spores'},moon:{},volcano:{wx:'embers'},jungle:{road:1,rail:1,clouds:1,haze:1},city:{road:1,roadAlways:1,rail:1,clouds:1,haze:1},citadel:{road:1,roadAlways:1,rail:1,wx:'embers'}};
const GRADE={pacificClear:{warm:.04,desat:.02,mist:0},pacificAtoll:{warm:.06,desat:0,mist:0},pacificStorm:{cool:.12,desat:.12,dark:.06,mist:.04},pacificJungle:{warm:.04,desat:.06,mist:.05},pacificBase:{warm:.05,desat:.08,mist:.04},spring:{warm:.22,desat:.3,mist:.14},gold:{warm:.3,desat:0,mist:.02},ice:{cool:.3,desat:.05,mist:.06},medieval:{warm:.24,desat:.08,mist:.05},
  tropic:{warm:.1,desat:0,mist:0},storm:{cool:.2,desat:.25,dark:.12,mist:.04},alien:{tint:'rgba(255,60,200,.18)',desat:0,mist:0},moon:{desat:1,mist:0,dark:.06},volcano:{tint:'rgba(255,60,0,.2)',desat:.25,mist:0},
  jungle:{warm:.18,desat:.2,mist:.1},citadel:{desat:.2,mist:.05},dusk:{warm:.2,desat:.25,mist:.1},day:{warm:.2,desat:.25,mist:.1},abyss:{desat:.25,mist:.08}};
const worldOf=wy=>WORLD[decorEntry(wy).th]||{};
// Roads and railways are not laid everywhere: they appear only where the stage's screenplay needs them
// (a truck column or convoy needs a stretch of road, an armored train a stretch of track), and only in worlds where they make sense.
let SEGC=null;
function stageSegs(){if(!G)return{road:[],rail:[]};const key=G.level+':'+G.lvlStart+':'+G.lvlLen;if(SEGC&&SEGC.key===key)return SEGC;
  const out={key,road:[],rail:[]};try{const ev=buildScript(G.level);for(const e of ev){const wy=G.lvlStart+e.p*G.lvlLen+H+40;
    if(e.beat==='column'||e.beat==='convoy'||e.beat==='lull'||e.beat==='finale')out.road.push([wy-650,wy+380]);
    if(e.beat==='train')out.rail.push([wy-1000,wy+1050])}}catch(err){}
  const merge=a=>{a.sort((x,y)=>x[0]-y[0]);const m=[];for(const r of a){const l=m[m.length-1];if(l&&r[0]<=l[1]+120)l[1]=Math.max(l[1],r[1]);else m.push(r.slice())}return m};
  out.road=merge(out.road);out.rail=merge(out.rail);return SEGC=out}
const inSegs=(a,wy)=>{for(const r of a)if(wy>=r[0]&&wy<=r[1])return true;return false};
const roadOn=wy=>{const w=worldOf(wy);if(!w.road)return false;if(w.roadAlways)return true;return inSegs(stageSegs().road,wy)};
const railOn=wy=>{const w=worldOf(wy);if(!w.rail)return false;return inSegs(stageSegs().rail,wy)};

const PALS={
  pacificClear:{deep:[16,83,132],mid:[24,137,174],shallow:[78,195,190],foam:[238,246,238],beach:[226,211,164],jungle:[76,139,70],rock:[126,132,119],town:[204,199,177],roofs:['#aebdc0','#788f9d','#c4c0aa','#657d8a'],road:[103,105,98],treeCols:[[52,111,58],[67,132,65],[91,145,73],[117,151,82]]},
  pacificAtoll:{deep:[10,76,126],mid:[20,132,169],shallow:[91,211,195],foam:[244,249,238],beach:[242,222,171],jungle:[68,145,68],rock:[142,135,116],town:[218,210,187],roofs:['#d0d4cb','#8da6ad','#b5c2bd','#6d8995'],road:[119,111,91],treeCols:[[47,111,55],[64,137,63],[92,155,72],[123,160,84]]},
  pacificStorm:{deep:[17,48,76],mid:[34,83,112],shallow:[69,135,151],foam:[210,228,228],beach:[176,178,157],jungle:[65,111,72],rock:[117,126,126],town:[181,190,187],roofs:['#9baeb7','#647f91','#b4c0bd','#718b99'],road:[84,91,92]},
  pacificJungle:{water1:[47,133,155],water2:[24,91,120],bank:[174,168,123],stone:[143,153,132],moss:[91,125,75],clear1:[132,157,91],clear2:[104,139,76],canopy1:[34,94,55],canopy2:[55,123,66],town:[190,190,164],roofs:['#aab7b2','#718d91','#c2c2ad','#7b9996'],road:[113,105,84],foamC:[208,231,220],treeCols:[[34,99,51],[47,119,57],[68,137,66],[91,151,74]]},
  pacificBase:{water1:[51,139,159],water2:[27,94,123],bank:[193,181,140],grass1:[145,164,103],grass2:[120,151,91],forest:[63,111,65],town:[198,196,175],field:[[163,171,119],[144,162,105],[177,168,118]],roofs:['#b8c0bb','#8199a0','#d1c9ad','#788d96'],road:[111,106,94],treeCols:[[59,111,61],[76,133,68],[103,147,75]]},
  spring:{water1:[92,164,172],water2:[48,112,138],bank:[218,186,118],grass1:[106,150,60],grass2:[86,130,50],forest:[58,92,40],town:[140,140,84],field:[[172,152,72],[138,154,60],[156,122,62],[118,138,54]],roofs:['#b4502a','#8e3a22','#cc7a3a','#5a6a7c'],road:[98,88,76],treeCols:[[66,102,44],[92,124,48],[122,142,54],[164,120,48],[84,116,58]],flowers:1},
  autumn:{water1:[80,144,152],water2:[46,100,120],bank:[208,172,108],grass1:[162,142,62],grass2:[142,122,52],forest:[178,96,38],town:[170,150,110],field:[[204,152,68],[178,110,54],[162,142,68]],roofs:['#9c3e22','#7a2e1e','#ba703a','#4e5a66'],road:[92,82,72],treeCols:[[192,100,34],[214,152,48],[162,62,32],[122,126,48]]},
  gold:{sand1:[234,196,124],sand2:[218,168,96],sand3:[192,138,76],rock:[170,98,60],rockTop:[204,132,80],water1:[66,162,160],water2:[36,116,134],oasis:[106,142,54],town:[222,192,144],roofs:['#e2c89e','#c89e6c','#eed8ae','#b0784c'],road:[132,110,88]},
  red:{sand1:[224,150,94],sand2:[206,122,74],sand3:[178,98,62],rock:[152,64,44],rockTop:[188,90,58],water1:[70,152,156],water2:[40,108,126],oasis:[112,142,58],town:[216,170,124],roofs:['#dab088','#c28a62','#e8c298','#a26a46'],road:[122,94,78]},
  alpine:{water1:[84,162,180],water2:[50,116,150],valley:[122,162,68],forest:[50,92,56],rock1:[142,128,118],rock2:[178,166,150],snow:[246,242,232],field:[[152,172,70],[180,182,88]],roofs:['#a2442a','#7c4e2e','#4e5e74','#ba6a38'],road:[94,90,88]},
  ice:{snowLine:.47,water1:[196,224,236],water2:[150,196,222],valley:[222,232,238],forest:[58,108,98],rock1:[132,140,156],rock2:[178,186,200],snow:[242,246,248],field:[[192,208,204],[206,218,214]],roofs:['#4a6a90','#5a7aa0','#3a506e','#a24a3a'],road:[102,106,120]},
  tropic:{deep:[18,92,148],mid:[22,132,168],shallow:[70,206,196],foam:[242,248,236],beach:[242,214,148],jungle:[70,142,54],rock:[152,128,102],town:[238,224,198],roofs:['#f2ece0','#ca603a','#eac88e','#b2402e'],road:[112,104,98]},
  storm:{deep:[26,46,66],mid:[44,74,92],shallow:[70,118,122],foam:[226,234,232],beach:[170,160,132],jungle:[56,92,58],rock:[122,114,102],town:[186,180,168],roofs:['#aaa498','#8c5a44','#beb8aa','#6e6a64'],road:[80,76,78]},
  day:{concrete:[192,182,162],concrete2:[170,160,142],park:[112,152,58],water:[58,132,152],quay:[216,200,168],roofs:['#daccae','#7a96a8','#daa856','#b2583a'],road:[88,82,78]},
  dusk:{concrete:[198,150,128],concrete2:[178,130,116],park:[122,142,68],water:[88,96,152],quay:[222,180,148],roofs:['#ea9e7e','#b2706e','#f2c096','#80688e'],road:[92,70,78]},
  medieval:{water1:[84,140,150],water2:[52,104,124],bank:[176,158,108],grass1:[124,156,70],grass2:[104,140,62],forest:[50,84,42],forest2:[38,66,36],hedge:[60,94,44],town:[170,152,112],town2:[150,132,96],
    field:[[218,186,88],[204,160,72],[148,104,66],[184,150,92],[230,208,122],[126,158,72],[104,140,62]],roofs:['#c9a25a','#b8873e','#a8583a','#8a7a62'],road:[156,128,90],treeCols:[[50,86,42],[70,106,48],[88,120,54],[62,96,44]]},
  jungle:{water1:[124,104,58],water2:[92,78,46],bank:[176,150,98],stone:[160,156,132],moss:[104,128,70],clear1:[118,150,62],clear2:[98,132,54],canopy1:[34,92,48],canopy2:[52,118,54],town:[160,156,132],roofs:['#8a8470'],road:[128,96,62],foamC:[200,196,150],
    treeCols:[[40,112,52],[62,132,48],[30,96,60],[86,142,52],[48,124,72]]},
  citadel:{trench:[30,16,40],glow:[255,60,170],rim:[120,110,140],deck1:[78,72,96],deck2:[96,90,118],seam:[34,30,46],block:[58,52,74],town:[58,52,74],roofs:['#5a5070'],road:[42,38,54],foamC:[255,120,220]},
  alien:{soil1:[126,72,148],soil2:[100,58,126],pool1:[120,236,140],pool2:[36,180,110],bank:[70,150,110],rock:[60,44,98],rockTop:[96,72,146],flora:[40,166,154],town:[150,110,170],roofs:['#3fd0c0','#b070ff','#ff6ab0','#6a4ab0'],road:[70,52,92],foamC:[220,255,200]},
  moon:{rego1:[150,148,146],rego2:[118,117,118],mare:[66,66,74],town:[176,176,180],roofs:['#e8eaec','#c8ccd2','#d8b050','#9aa0a8'],road:[110,110,116]},
  volcano:{basalt1:[60,54,56],basalt2:[78,70,68],ash:[88,70,64],lava1:[255,96,16],lava2:[255,200,60],crust:[70,34,26],rock:[46,40,42],rockTop:[92,80,76],town:[96,86,84],roofs:['#3a3a40','#4a4048','#5a4a40','#2a2a30'],road:[56,50,50],foamC:[255,236,160]},
  abyss:{concrete:[82,70,96],concrete2:[66,56,84],park:[60,112,90],water:[40,56,112],quay:[112,96,130],roofs:['#7c6090','#5a4c7a','#a27aa8','#4a3e66'],road:[46,36,60]}
};
let THM=[{from:-1e9,th:'river',pal:'spring'}];
const TB=420;
function themeEntry(wy){for(let i=THM.length-1;i>0;i--)if(wy>=THM[i].from)return i;return 0}
function decorEntry(wy){return THM[themeEntry(wy-TB/2)]}
let PP=PALS.spring;
let oR,oG,oB,oH,oT;
const setA=a=>{oR=a[0];oG=a[1];oB=a[2]};
const mixA=(a,t)=>{if(t<=0)return;oR+=(a[0]-oR)*t;oG+=(a[1]-oG)*t;oB+=(a[2]-oB)*t};
function tRiver(x,wy,X,Y){
  oH=fbm(X/260,Y/260,3)*.6;
  const rw=riverW(wy),dist=Math.abs(x-riverX(wy)+(vn(X/80,Y/80)-.5)*16);
  const pd=fbm(X/120+300,Y/120,3),wv=Math.max(rw/2-dist,(.23-pd)*140);
  if(wv>0){setA(PP.water1);mixA(PP.water2,ss(3,10,wv));oT=wv>5?0:1;oH=.1;return}
  if(wv>-3.5){setA(PP.bank);mixA(PP.water1,ss(-1,0,wv));oT=2;oH=.1;return}
  const m=fbm(X/320+40,Y/320,3)+.1*Math.sin((wy+S.y)/1700+S.c),town=fbm(X/380+90,Y/380,3);
  const ft=PP.forestT||.59;setA(PP.grass1);mixA(PP.grass2,ss(.47,.48,m));mixA(PP.forest,ss(ft-.005,ft+.005,m));oT=m>ft?9:3;
  if(town>.66){mixA(PP.town,ss(.66,.665,town));if(town>.663)oT=8}
}
function tDesert(x,wy,X,Y){
  const warp=fbm(X/160+20,Y/160,3)*5,u=(X*.8+Y*.6)/38+warp,f=u-Math.floor(u),dune=(f<.7?f/.7:(1-f)/.3);
  oH=dune*.05;setA(PP.sand2);mixA(PP.sand1,ss(.6,.63,dune));mixA(PP.sand3,1-ss(.2,.23,dune));oT=3;
  const ms=fbm(X/170+70,Y/170,4);
  if(ms>.63){setA(PP.rock);mixA(PP.rockTop,ss(.652,.658,ms));oH=.45;oT=6;return}
  const oa=fbm(X/210+200,Y/210,3);
  if(oa<.2){setA(PP.water1);mixA(PP.water2,ss(.185,.165,oa));oT=oa<.18?0:1;oH=.1;return}
  if(oa<.232){setA(PP.oasis);oT=9;return}
  if(fbm(X/420+90,Y/420,3)>.7){setA(PP.town);oT=8}
}
function tMount(x,wy,X,Y){
  let e=ridged(X/230,Y/230,4)*1.05+fbm(X/400,Y/400,2)*.25-.1;
  const e0=e;
  oH=e*1.2;
  if(e0<.2){setA(PP.water1);mixA(PP.water2,ss(.17,.13,e));oT=e<.16?0:1;oH=.24;return}
  const sl=PP.snowLine||.755;setA(PP.valley);mixA(PP.forest,ss(.4,.41,e));mixA(PP.rock1,ss(.56,.57,e));mixA(PP.rock2,ss(.66,.67,e));mixA(PP.snow,ss(sl-.005,sl+.005,e));
  oT=e<.405?3:e<.565?9:e<sl?6:7;
}
function tIsland(x,wy,X,Y){
  const e=fbm(X/170,Y/170,4)+.12*Math.sin((wy+S.y)/1500+S.a)-.01;
  oH=Math.max(e,.555)*.7;
  if(e<.552){setA(PP.deep);mixA(PP.mid,ss(.43,.44,e));mixA(PP.shallow,ss(.5,.51,e));mixA(PP.foam,ss(.545,.55,e));oT=e<.5?0:1;oH=.39;return}
  setA(PP.beach);mixA(PP.jungle,ss(.574,.58,e));mixA(PP.rock,ss(.77,.78,e));oT=e<.577?2:e<.775?9:6;
  if(e>.58&&e<.66&&fbm(X/300+90,Y/300,3)>.68){setA(PP.town);oT=8}
}
// ---- sea stages: open water with swell and whitecaps, only a few small atolls ----
function tOcean(x,wy,X,Y){
  const e=fbm(X/130,Y/130,4)+.05*Math.sin((wy+S.y)/900+S.a),sw=Math.sin((Y*.92+X*.25)/13+fbm(X/90,Y/90,2)*7);oH=.39;
  if(e>.745){if(e>.80&&e<.83){setA(PP.shallow);mixA(PP.foam,.15);oT=1;return}setA(PP.beach);mixA(PP.jungle,ss(.765,.775,e)*(e>.83?0:1));oT=e<.768||e>.83?2:9;if(e>.83){setA(PP.shallow);oT=1}oH=.42;return}
  setA(PP.deep);mixA(PP.mid,ss(.35,.75,fbm(X/420+30,Y/420,2)));mixA(PP.shallow,ss(.66,.73,e));mixA(PP.foam,ss(.735,.745,e));
  const k=1+sw*.07;oR*=k;oG*=k;oB*=k;oT=e<.7?0:1}
function tCity(x,wy,X,Y){
  oH=0;const d=Math.abs(x-canalX(wy));
  if(d<15){setA(PP.water);oT=d<10?0:1;return}
  if(d<19){setA(PP.quay);oT=2;return}
  if(fbm(X/260+30,Y/260,3)>.66){setA(PP.park);oT=3;return}
  setA(PP.concrete);mixA(PP.concrete2,ss(.5,.51,fbm(X/500+11,Y/500,2)));oT=8;
}
function tAlien(x,wy,X,Y){
  oH=fbm(X/300,Y/300,3)*.7;
  const pd=fbm(X/150+40,Y/150,3);
  if(pd<.29){setA(PP.pool1);mixA(PP.pool2,ss(.27,.22,pd));oT=pd<.265?0:1;oH=.12;return}
  if(pd<.305){setA(PP.bank);oT=2;oH=.13;return}
  const ms=fbm(X/170+70,Y/170,4);
  if(ms>.645){setA(PP.rock);mixA(PP.rockTop,ss(.66,.667,ms));oH=.5+(ms-.645);oT=6;return}
  setA(PP.soil1);mixA(PP.soil2,ss(.45,.6,fbm(X/70+9,Y/70,2)));oT=3;
  const fl=fbm(X/210+300,Y/210,3);if(fl>.6){mixA(PP.flora,ss(.6,.61,fl));oT=9}
  if(fbm(X/420+90,Y/420,3)>.7){setA(PP.town);oT=8}
}
function tMoon(x,wy,X,Y){
  let h=fbm(X/260,Y/260,3)*.25;
  for(const[CS2,depth,minR,spanR,prob]of[[130,.42,20,46,.72],[48,.2,6,14,.55]]){const ci=Math.floor(X/CS2),cj=Math.floor(Y/CS2);
    for(let i=ci-1;i<=ci+1;i++)for(let j=cj-1;j<=cj+1;j++){if(h2(i*3+1,j*7+CS2)>prob)continue;const cx=(i+.2+h2(i,j+CS2)*.6)*CS2,cy=(j+.2+h2(i+CS2,j)*.6)*CS2,r=minR+h2(i+5,j+9)*spanR,d=Math.hypot(X-cx,Y-cy);
      if(d<r)h-=depth*(1-(d/r)**2);h+=depth*.55*Math.exp(-(((d-r)/(r*.28))**2))}}
  oH=h+.3;const mare=fbm(X/700+50,Y/700,3);setA(PP.rego1);mixA(PP.rego2,ss(.4,.6,fbm(X/90,Y/90,2)));mixA(PP.mare,ss(.55,.6,mare));
  oT=3;if(fbm(X/440+90,Y/440,3)>.72){oH=.3;setA(PP.town);oT=8}
}
function tVolcano(x,wy,X,Y){
  let h=fbm(X/240,Y/240,3)*.3,cone=0;const ci=Math.floor(X/280),cj=Math.floor(Y/280);
  for(let i=ci-1;i<=ci+1;i++)for(let j=cj-1;j<=cj+1;j++){if(h2(i*5+2,j*3+9)>.55)continue;const cx=(i+.25+h2(i,j+3)*.5)*280,cy=(j+.25+h2(i+3,j)*.5)*280,R=60+h2(i+1,j+7)*50,d=Math.hypot(X-cx,Y-cy);
    if(d<R){const k=1-d/R;cone=Math.max(cone,k);h+=Math.pow(k,1.5)*1.1;if(d<R*.2){h-=.5*(1-d/(R*.2));setA(PP.lava2);mixA(PP.lava1,d/(R*.2));oT=0;oH=h;return}}}
  oH=h;const lv=Math.abs(x-lavaX(wy)+(vn(X/70,Y/70)-.5)*18),lw=17+6*Math.sin((wy+S.y)/300),pl=fbm(X/160+11,Y/160,3),wv=Math.max(lw-lv,(.28-pl)*120);
  if(wv>0&&cone<.3){setA(PP.lava1);mixA(PP.lava2,ss(2,7,wv));oT=wv>4?0:1;oH=.08;return}
  if(wv>-4&&cone<.3){setA(PP.crust);oT=2;oH=.08;return}
  setA(PP.basalt1);mixA(PP.basalt2,ss(.4,.6,fbm(X/60,Y/60,2)));mixA(PP.ash,ss(.6,.66,fbm(X/300+70,Y/300,3)));
  oT=3;if(cone>.45){mixA(PP.rockTop,ss(.45,.8,cone));oT=6}
  if(fbm(X/450+90,Y/450,3)>.8&&cone<.2){setA(PP.town);oT=8}
}
const TFN={ocean:tOcean,river:tRiver,medieval:tMedieval,jungle:tJungle,citadel:tCitadel,desert:tDesert,mountain:tMount,islands:tIsland,city:tCity,alien:tAlien,moon:tMoon,volcano:tVolcano};
function sample(x,wy){
  const i=themeEntry(wy),en=THM[i],X=x+S.x,Y=wy+S.y;
  PP=PALS[en.pal];TFN[en.th](x,wy,X,Y);
  if(i>0&&wy-en.from<TB){const w=ss(0,TB,wy-en.from),r=oR,g=oG,b=oB,h=oH,t=oT;
    PP=PALS[THM[i-1].pal];TFN[THM[i-1].th](x,wy,X,Y);oR+=(r-oR)*w;oG+=(g-oG)*w;oB+=(b-oB)*w;oH+=(h-oH)*w;if(w>.5)oT=t}
}



// ---------- chunk builder ----------
const chunks=new Map();
const TS=24,HS=140,LX=-.48,LY=-.58,LZ=.66;
function typeAt(x,wy){if(x<0||x>=W)return 255;sample(x,wy);return oT}
let pjob=null;
function pumpChunks(budget=4){
  const k0=Math.floor(G.scroll/CH),k1=Math.floor((G.scroll+H)/CH);
  for(const k of chunks.keys())if(k<k0-1)chunks.delete(k);
  for(let k=k0;k<=k1;k++)if(!chunks.has(k)){const j=(pjob&&pjob.k===k)?pjob:newPJ(k);while(!stepPJ(j,Infinity));if(pjob===j)pjob=null}
  if(pjob&&chunks.has(pjob.k))pjob=null;
  if(!pjob)for(let k=k1+1;k<=k1+3;k++)if(!chunks.has(k)){pjob=newPJ(k);break}
  if(pjob){const due=pjob.k*CH-(G.scroll+H),b=due<CH*.4?budget*3:due<CH?budget*1.7:budget;if(stepPJ(pjob,performance.now()+b))pjob=null}
}
function warmChunks(){const k1=Math.floor((G.scroll+H)/CH);pumpChunks();for(let k=k1+1;k<=k1+2;k++)if(!chunks.has(k)){const j=newPJ(k);while(!stepPJ(j,Infinity));}}
// ================= painted terrain: illustrated top-down battle-map style =================
// Each chunk is painted like a hand-made map: a textured ground (noise-mottled colors, relief shading,
// cast shadows from cliffs, wet river banks and foam, ink strata lines on rock), then hand-drawn props
// (canopy trees, pines, palms, boulders, plank-roof huts, flat-roof blocks, domes, wrecks, craters),
// each with a soft cast shadow toward the bottom-right, sun from the top-left.
const GS=3,GP=4;
const cvs=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c};
let GRAIN=null;
function grainPattern(c){
  if(!GRAIN){GRAIN=cvs(160,160);const g=GRAIN.getContext('2d');
    for(let i=0;i<2600;i++){const x=Math.random()*160,y=Math.random()*160,r=.4+Math.random()*1.3,d=Math.random()<.6;
      g.fillStyle=d?`rgba(30,22,10,${.05+Math.random()*.08})`:`rgba(255,250,230,${.04+Math.random()*.07})`;g.beginPath();g.ellipse(x,y,r*1.6,r,Math.random()*3,0,7);g.fill()}}
  return c.createPattern(GRAIN,'repeat');
}
const DIRT={ocean:[230,208,160],river:[170,132,86],medieval:[178,146,98],jungle:[132,100,64],citadel:[52,48,64],desert:[226,186,126],mountain:[152,128,100],islands:[230,208,160],city:[78,76,80],alien:[86,62,108],moon:[120,120,124],volcano:[64,58,58]};
const SHADE={ocean:6,river:7,medieval:7,jungle:7,citadel:0,desert:7,mountain:6,islands:6,city:0,alien:6,moon:14,volcano:9};
function newPJ(k){const top=(k+1)*CH,gw=Math.ceil(W/GS)+GP*2,gh=Math.ceil(CH/GS)+GP*2;
  return{k,top,gw,gh,r:0,st:0,T:new Uint8Array(gw*gh),Hh:new Float32Array(gw*gh),C:new Float32Array(gw*gh*3)}}
function stepPJ(j,deadline){
  if(j.st===0){
    while(j.r<j.gh){const row=j.r,sy=(row-GP+.5)*GS,wy=j.top-sy;
      for(let i=0;i<j.gw;i++){const x=(i-GP+.5)*GS;sample(x,wy);const X=x+S.x,Y=wy+S.y,t=oT;let r=oR,g=oG,b=oB;
        if(t>1){const n1=vn(X/38,Y/38),n2=vn(X/11+50,Y/11),n3=vn(X/4.5+90,Y/4.5),k=1+(n1-.5)*.24+(n2-.5)*.14+(n3-.5)*.06;r=r*k+(n1-.5)*16;g=g*k+(n2-.5)*8;b=b*k}
        else{const n2=vn(X/18,Y/40),k=1+(n2-.5)*.1;r*=k;g*=k;b*=k}
        const id=row*j.gw+i;j.T[id]=t;j.Hh[id]=oH;j.C[id*3]=r;j.C[id*3+1]=g;j.C[id*3+2]=b}
      j.r++;if(performance.now()>deadline)return false}
    j.st=1;return false}
  if(j.st===1){if(!j.small){paintGround(j);if(performance.now()>deadline)return false}paintGround2(j);j.small=null;j.st=2;return false}
  if(j.st===2){j.gen=paintProps(j);j.st=3}
  if(j.st===3){for(;;){if(j.gen.next().done){j.st=4;break}if(performance.now()>deadline)return false}return false}
  finishProps(j);chunks.set(j.k,{cv:j.cv,occ:j.occ});return true;
}
function paintGround(j){
  const{gw,T,Hh,C}=j,w0=Math.ceil(W/GS),h0=Math.ceil(CH/GS),w=w0+2,h=h0+2,small=cvs(w,h),sg=small.getContext('2d'),im=sg.createImageData(w,h),d=im.data;
  const th=decorEntry(j.top-CH/2).th,FC=PALS[decorEntry(j.top-CH/2).pal].foamC||[240,246,236],SH=SHADE[th]||6,band=th==='desert'?11:th==='mountain'?9:0;
  const isW=t=>t<=1;
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const id=(y-1+GP)*gw+x-1+GP,t=T[id];let r=C[id*3],g=C[id*3+1],b=C[id*3+2],k=1;
    if(isW(t)){
      let land1=0,land2=0;for(const o of[1,-1,gw,-gw])if(!isW(T[id+o]))land1=1;else if(!isW(T[id+o*2])||!isW(T[id+o*3]))land2=1;
      if(land1){r+=(FC[0]-r)*.55;g+=(FC[1]-g)*.55;b+=(FC[2]-b)*.5}else if(land2){r+=(FC[0]-r)*.22;g+=(FC[1]-g)*.22;b+=(FC[2]-b)*.2}
      else{const dd=t===0?.92:1;k*=dd}
    }else{
      const dh=Hh[id-gw-1]-Hh[id+gw+1];k*=1+clamp(dh*SH,-.32,.3);
      let sh=0;const h0=Hh[id];for(let s=1;s<=GP;s++){const v=Hh[id-(gw+1)*s]-h0-s*.03;if(v>sh)sh=v}k*=1-Math.min(.42,sh*2.2);
      let wet=0;for(const o of[1,-1,gw,-gw]){if(isW(T[id+o]))wet=2;else if(wet<1&&isW(T[id+o*2]))wet=1}
      if(wet===2)k*=.72;else if(wet===1)k*=.86;
      if(band&&(t===6||t===7||h0>.3)){const f=h0*band-Math.floor(h0*band);k*=.93+.1*f}
      if(t===9)k*=.78;
    }
    const p=(y*w+x)*4;d[p]=clamp(r*k,0,255);d[p+1]=clamp(g*k,0,255);d[p+2]=clamp(b*k,0,255);d[p+3]=255}
  sg.putImageData(im,0,0);j.small=small;j.sw=w;j.sh=h;j.th=th}
function paintGround2(j){const small=j.small,w=j.sw,h=j.sh,th=j.th;
  const cv=cvs(W*CS,CH*CS),c=cv.getContext('2d');c.imageSmoothingEnabled=true;c.imageSmoothingQuality='high';
  const u=GS*CS;
  if('filter' in c){c.drawImage(small,-u,-u,w*u,h*u);c.filter='blur(2.4px)';c.drawImage(small,-u,-u,w*u,h*u);c.filter='none'}
  else{c.drawImage(small,-u,-u,w*u,h*u);c.globalAlpha=.3;for(const[ox,oy]of[[-1.5,0],[1.5,0],[0,-1.5],[0,1.5]])c.drawImage(small,ox-u,oy-u,w*u,h*u);c.globalAlpha=1}
  c.scale(CS,CS);
  c.globalAlpha=.7;c.fillStyle=grainPattern(c);c.fillRect(0,0,W,CH);c.globalAlpha=1;
  j.cv=cv;j.c=c;j.th=th;
}
// ---------- prop painters (all in chunk-local px, sun from the top-left) ----------
const INK='rgba(0,0,0,0)';
const rgbS=(a,k=1,al=1)=>`rgba(${clamp(a[0]*k,0,255)|0},${clamp(a[1]*k,0,255)|0},${clamp(a[2]*k,0,255)|0},${al})`;
const SHC='rgba(14,20,26,.34)';
function blobsOf(r,sd,n){const B=[[0,0,r*.6]];for(let i=0;i<n;i++){const a=i/n*6.283+sd*6.28,dd=r*(.36+h2(i,sd*1e4|0)*.16);B.push([Math.cos(a)*dd,Math.sin(a)*dd,r*(.4+h2(i+7,sd*1e4|0)*.16)])}return B}
function shTree(c,x,y,r,sd){const B=blobsOf(r,sd,6);c.beginPath();for(const b of B){c.moveTo(x+b[0]+r*.55+b[2],y+b[1]+r*.7);c.arc(x+b[0]+r*.55,y+b[1]+r*.7,b[2]*1.05,0,7)}c.fill()}
function pTree(c,x,y,r,col,sd){
  const B=blobsOf(r,sd,6);
  c.fillStyle=rgbS(col,.62);c.beginPath();for(const b of B){c.moveTo(x+b[0]+b[2]+.6,y+b[1]+.4);c.arc(x+b[0]+.3,y+b[1]+.4,b[2]+.6,0,7)}c.fill();
  const gr=c.createRadialGradient(x-r*.4,y-r*.45,r*.1,x,y,r*1.2);gr.addColorStop(0,rgbS(col,1.35));gr.addColorStop(.5,rgbS(col,1));gr.addColorStop(1,rgbS(col,.55));
  c.fillStyle=gr;c.beginPath();for(const b of B){c.moveTo(x+b[0]+b[2],y+b[1]);c.arc(x+b[0],y+b[1],b[2],0,7)}c.fill();
  for(const b of B){c.fillStyle=rgbS(col,1.3,.55);c.beginPath();c.arc(x+b[0]-b[2]*.32,y+b[1]-b[2]*.34,b[2]*.42,0,7);c.fill()}
  for(let i=0;i<9;i++){const a=h2(i,sd*7e3|0)*6.28,dd=h2(i+3,sd*5e3|0)*r*.85;c.fillStyle=i%3?rgbS(col,1.5,.6):rgbS(col,.5,.5);c.beginPath();c.arc(x+Math.cos(a)*dd,y+Math.sin(a)*dd,.7+h2(i,9)*.6,0,7);c.fill()}
}
function pPine(c,x,y,r,col,sd,snow){
  for(let t=0;t<3;t++){const R=r*(1-t*.3),n=9,rot=sd*3+t*.35;c.beginPath();
    for(let i=0;i<n*2;i++){const a=i/(n*2)*6.283+rot,rr=i%2?R*.58:R;c.lineTo(x+Math.cos(a)*rr,y+Math.sin(a)*rr)}c.closePath();
    const gr=c.createLinearGradient(x-R,y-R,x+R,y+R);gr.addColorStop(0,rgbS(col,1.35-t*.05+t*.12));gr.addColorStop(1,rgbS(col,.6+t*.12));c.fillStyle=gr;c.fill();
    if(snow){c.fillStyle='rgba(250,252,255,.85)';for(let i=0;i<n;i++){const a=i/n*6.283+rot;if(Math.cos(a+2.356)<.1)continue;c.beginPath();c.arc(x+Math.cos(a)*R*.7,y+Math.sin(a)*R*.7,R*.13,0,7);c.fill()}}}
  c.fillStyle=rgbS(col,1.5);c.beginPath();c.arc(x-r*.06,y-r*.06,r*.12,0,7);c.fill();
}
function shPine(c,x,y,r){c.beginPath();for(let i=0;i<18;i++){const a=i/18*6.283,rr=i%2?r*.6:r;c.lineTo(x+r*.6+Math.cos(a)*rr,y+r*.8+Math.sin(a)*rr)}c.closePath();c.fill()}
function pPalm(c,x,y,r,col,sd){
  const n=7;for(let i=0;i<n;i++){const a=i/n*6.283+sd*6,ex=x+Math.cos(a)*r,ey=y+Math.sin(a)*r,nx=-Math.sin(a)*r*.24,ny=Math.cos(a)*r*.24,mx=x+Math.cos(a)*r*.55,my=y+Math.sin(a)*r*.55+r*.08;
    c.beginPath();c.moveTo(x,y);c.quadraticCurveTo(mx+nx,my+ny,ex,ey);c.quadraticCurveTo(mx-nx,my-ny,x,y);const lit=Math.cos(a+2.356)*.5+.5;
    c.fillStyle=rgbS(col,.75+lit*.55);c.fill();c.beginPath();c.moveTo(x,y);c.quadraticCurveTo(mx,my,ex,ey);c.strokeStyle=rgbS(col,1.25,.35);c.lineWidth=.5;c.stroke()}
  c.fillStyle='#7a5530';c.beginPath();c.arc(x,y,r*.16,0,7);c.fill();
}
function shPalm(c,x,y,r){c.beginPath();for(let i=0;i<7;i++){const a=i/7*6.283;c.moveTo(x+r*.7,y+r*.9);c.lineTo(x+r*.7+Math.cos(a)*r,y+r*.9+Math.sin(a)*r*.8)}c.lineWidth=r*.3;c.strokeStyle=SHC;c.stroke()}
function rockPts(r,sd){const p=[];const n=7;for(let i=0;i<n;i++){const a=i/n*6.283+sd*2,rr=r*(.72+h2(i,sd*1e4|0)*.3);p.push([Math.cos(a)*rr,Math.sin(a)*rr*.82])}return p}
function pRock(c,x,y,r,col,sd){const P=rockPts(r,sd);
  c.beginPath();P.forEach((p,i)=>i?c.lineTo(x+p[0],y+p[1]):c.moveTo(x+p[0],y+p[1]));c.closePath();c.fillStyle=rgbS(col,.82);c.fill();c.strokeStyle=INK;c.lineWidth=.8;c.stroke();
  c.beginPath();P.forEach((p,i)=>{const q=[p[0]*.68-r*.18,p[1]*.68-r*.2];i?c.lineTo(x+q[0],y+q[1]):c.moveTo(x+q[0],y+q[1])});c.closePath();c.fillStyle=rgbS(col,1.12);c.fill();
}
function shRock(c,x,y,r,sd){const P=rockPts(r,sd);c.beginPath();P.forEach((p,i)=>i?c.lineTo(x+p[0]+r*.45,y+p[1]+r*.55):c.moveTo(x+p[0]+r*.45,y+p[1]+r*.55));c.closePath();c.fill()}
function pHut(c,x,y,w,d,rot,col,thatch){
  c.save();c.translate(x,y);c.rotate(rot);
  if(thatch){const r=Math.max(w,d)*.5;const gr=c.createRadialGradient(-r*.3,-r*.3,1,0,0,r);gr.addColorStop(0,rgbS(col,1.25));gr.addColorStop(1,rgbS(col,.7));c.fillStyle=gr;c.beginPath();c.arc(0,0,r,0,7);c.fill();c.strokeStyle=INK;c.lineWidth=.8;c.stroke();
    c.strokeStyle=rgbS(col,.8,.3);c.lineWidth=.5;for(let i=0;i<14;i++){const a=i/14*6.283;c.beginPath();c.moveTo(Math.cos(a)*r*.15,Math.sin(a)*r*.15);c.lineTo(Math.cos(a)*r*.95,Math.sin(a)*r*.95);c.stroke()}
    c.fillStyle=rgbS(col,.5);c.beginPath();c.arc(0,0,r*.14,0,7);c.fill();c.restore();return}
  c.fillStyle=rgbS(col,1.12);c.fillRect(-w/2,-d/2,w,d/2);c.fillStyle=rgbS(col,.74);c.fillRect(-w/2,0,w,d/2);
  c.strokeStyle=rgbS(col,.7,.3);c.lineWidth=.45;for(let px=-w/2+2;px<w/2;px+=2.2){c.beginPath();c.moveTo(px,-d/2);c.lineTo(px,d/2);c.stroke()}
  c.strokeStyle=rgbS(col,1.3,.5);c.lineWidth=.8;c.beginPath();c.moveTo(-w/2,0);c.lineTo(w/2,0);c.stroke();
  c.strokeStyle=INK;c.lineWidth=.9;c.strokeRect(-w/2,-d/2,w,d);
  c.fillStyle='#5a5652';c.fillRect(w*.22,-d*.42,2.6,2.6);c.restore();
}
function shBox(c,x,y,w,d,rot,hgt){c.save();c.translate(x,y);c.rotate(rot);c.beginPath();c.moveTo(-w/2,-d/2);c.lineTo(w/2,-d/2);c.lineTo(w/2+hgt*.7,-d/2+hgt*.9);c.lineTo(w/2+hgt*.7,d/2+hgt*.9);c.lineTo(-w/2+hgt*.7,d/2+hgt*.9);c.lineTo(-w/2,d/2);c.closePath();c.fill();c.restore()}
function pBlock(c,x,y,w,d,col,sd,rubble){
  c.fillStyle=rgbS(col,1.15);c.fillRect(x-w/2,y-d/2,w,d);c.fillStyle=rgbS(col,.9);c.fillRect(x-w/2+2.2,y-d/2+2.2,w-4.4,d-4.4);
  c.strokeStyle=INK;c.lineWidth=.9;c.strokeRect(x-w/2,y-d/2,w,d);
  const n=1+(sd*4|0);for(let i=0;i<n;i++){const bx=x-w/2+5+h2(i,sd*1e4|0)*(w-12),by=y-d/2+5+h2(i+5,sd*1e4|0)*(d-12),bw=3+h2(i,3)*4,bd=3+h2(i,4)*3;
    c.fillStyle=SHC;c.fillRect(bx+1.2,by+1.4,bw,bd);c.fillStyle=rgbS(col,1.3);c.fillRect(bx,by,bw,bd);c.strokeStyle=INK;c.lineWidth=.5;c.strokeRect(bx,by,bw,bd)}
  if(sd>.6){c.fillStyle='rgba(60,110,160,.85)';const sw=Math.min(14,w*.4),sx=x+w/2-sw-4,sy=y+d/2-10;c.fillRect(sx,sy,sw,6);c.strokeStyle='rgba(200,220,240,.6)';c.lineWidth=.4;for(let q=sx+3;q<sx+sw;q+=3){c.beginPath();c.moveTo(q,sy);c.lineTo(q,sy+6);c.stroke()}}
  if(rubble){for(let i=0;i<6;i++){c.fillStyle=rgbS(col,.7+h2(i,sd*99|0)*.5);const rx=x-w/2+h2(i,sd*77|0)*w,ry=y-d/2+h2(i+9,sd*77|0)*d;c.beginPath();c.arc(rx,ry,.8+h2(i,1)*1.4,0,7);c.fill()}}
}
function pVines(c,x,y,r,sd){const col=[86,140,52];for(let i=0;i<7;i++){const a=h2(i,sd*1e3|0)*6.28,dd=h2(i+1,sd*1e3|0)*r;const bx=x+Math.cos(a)*dd,by=y+Math.sin(a)*dd,br=r*(.25+h2(i,2)*.25);
  c.fillStyle=rgbS(col,.7+h2(i,5)*.6,.85);c.beginPath();c.arc(bx,by,br,0,7);c.fill()}}
function pDome(c,x,y,r,col){const gr=c.createRadialGradient(x-r*.35,y-r*.4,r*.1,x,y,r);gr.addColorStop(0,'#f6f8fa');gr.addColorStop(.6,rgbS(col));gr.addColorStop(1,rgbS(col,.55));
  c.fillStyle=gr;c.beginPath();c.arc(x,y,r,0,7);c.fill();c.strokeStyle=INK;c.lineWidth=1;c.stroke();
  c.fillStyle=rgbS(col,.85,.35);c.beginPath();c.arc(x+r*.12,y+r*.12,r*.66,0,7);c.fill();
  c.fillStyle='#ffd27a';c.beginPath();c.arc(x+r*.2,y+r*.2,1.1,0,7);c.fill()}
function pField(c,x,y,w,d,rot,col,sd){c.save();c.translate(x,y);c.rotate(rot);
  c.fillStyle=rgbS(col);c.fillRect(-w/2,-d/2,w,d);c.strokeStyle=rgbS(col,.86,.5);c.lineWidth=1;for(let px=-w/2+1.5;px<w/2;px+=3){c.beginPath();c.moveTo(px,-d/2+1);c.lineTo(px+(sd-.5)*2,d/2-1);c.stroke()}
  c.strokeStyle=rgbS(col,1.15,.5);c.lineWidth=.6;for(let px=-w/2+3;px<w/2;px+=3){c.beginPath();c.moveTo(px,-d/2+1);c.lineTo(px+(sd-.5)*2,d/2-1);c.stroke()}
  c.restore()}
function pCactus(c,x,y,r){c.fillStyle='#4e7a3a';c.strokeStyle=INK;c.lineWidth=.6;c.beginPath();c.ellipse(x,y,r*.32,r,0,0,7);c.fill();c.stroke();
  c.beginPath();c.ellipse(x-r*.55,y-r*.15,r*.22,r*.45,0,0,7);c.fill();c.stroke();c.beginPath();c.ellipse(x+r*.55,y+r*.1,r*.22,r*.4,0,0,7);c.fill();c.stroke();
  c.strokeStyle='rgba(180,220,140,.4)';c.lineWidth=.6;c.beginPath();c.moveTo(x-r*.1,y-r*.8);c.lineTo(x-r*.1,y+r*.8);c.stroke()}
function pCrater(c,x,y,r){const gr=c.createRadialGradient(x+r*.2,y+r*.2,r*.1,x,y,r);gr.addColorStop(0,'rgba(40,30,20,.55)');gr.addColorStop(.7,'rgba(60,46,30,.35)');gr.addColorStop(1,'rgba(60,46,30,0)');
  c.fillStyle=gr;c.beginPath();c.arc(x,y,r,0,7);c.fill();c.strokeStyle='rgba(255,240,210,.35)';c.lineWidth=1.2;c.beginPath();c.arc(x,y,r*.75,-.4,1.9);c.stroke();c.strokeStyle='rgba(30,20,10,.35)';c.beginPath();c.arc(x,y,r*.75,2.4,4.6);c.stroke()}
function pWreck(c,x,y,r,rot,sd){c.save();c.translate(x,y);c.rotate(rot);
  pCrater(c,0,0,r*1.3);c.fillStyle='rgba(20,16,12,.35)';c.beginPath();c.ellipse(r*.25,r*.3,r*1.1,r*.45,0,0,7);c.fill();
  c.fillStyle='#8a8e92';c.strokeStyle=INK;c.lineWidth=.9;c.beginPath();c.moveTo(-r,-r*.18);c.lineTo(r*.8,-r*.24);c.lineTo(r,0);c.lineTo(r*.8,r*.24);c.lineTo(-r,r*.18);c.closePath();c.fill();c.stroke();
  c.fillStyle='#a8acb0';c.beginPath();c.moveTo(-r*.2,-r*.2);c.lineTo(-r*.5,-r*.95);c.lineTo(-r*.75,-r*.9);c.lineTo(-r*.6,-r*.2);c.closePath();c.fill();c.stroke();
  c.save();c.translate(r*.1,r*.7);c.rotate(.6);c.fillStyle='#7a7e82';c.fillRect(-r*.35,-r*.1,r*.7,r*.22);c.strokeRect(-r*.35,-r*.1,r*.7,r*.22);c.restore();
  c.strokeStyle='rgba(40,40,44,.25)';c.lineWidth=.5;for(let i=-3;i<4;i++){c.beginPath();c.moveTo(i*r*.22,-r*.2);c.lineTo(i*r*.22,r*.2);c.stroke()}
  c.fillStyle='#c8402e';c.fillRect(r*.3,-r*.22,r*.12,r*.44);
  for(let i=0;i<10;i++){c.fillStyle='rgba(50,48,46,.8)';c.fillRect((h2(i,sd*1e3|0)-.5)*r*3,(h2(i+4,sd*1e3|0)-.5)*r*2.4,1.2+h2(i,2)*1.4,1+h2(i,3))}
  c.restore()}
function pWindmill(c,x,y,sd){const g=c.createRadialGradient(x-1.5,y-1.5,.5,x,y,5);g.addColorStop(0,'#e8dcc0');g.addColorStop(1,'#9a8a6a');c.fillStyle=g;c.beginPath();c.arc(x,y,5,0,7);c.fill();
  c.save();c.translate(x,y);c.rotate(sd*6);c.fillStyle='rgba(240,232,210,.9)';for(let i=0;i<4;i++){c.rotate(Math.PI/2);c.fillRect(1,-1.4,11,2.8)}c.fillStyle='#5a4028';c.beginPath();c.arc(0,0,1.6,0,7);c.fill();c.restore()}
function pCrystal(c,x,y,r,sd){const cols=[[90,240,230],[220,120,255],[120,200,255]],col=cols[Math.floor(sd*3)];
  c.save();c.globalCompositeOperation='lighter';const gl=c.createRadialGradient(x,y,0,x,y,r*1.4);gl.addColorStop(0,rgbS(col,1,.35));gl.addColorStop(1,rgbS(col,1,0));c.fillStyle=gl;c.fillRect(x-r*1.4,y-r*1.4,r*2.8,r*2.8);c.restore();
  const n=3+Math.floor(sd*3);for(let i=0;i<n;i++){const a=-1.9+i/(n-1||1)*1.4+(h2(i,sd*99|0)-.5)*.4,L=r*(.7+h2(i+3,sd*77|0)*.6),w=r*.22,ex=x+Math.cos(a)*L,ey=y+Math.sin(a)*L,nx=-Math.sin(a)*w,ny=Math.cos(a)*w;
    c.beginPath();c.moveTo(x+nx,y+ny);c.lineTo(ex,ey);c.lineTo(x-nx,y-ny);c.closePath();const g=c.createLinearGradient(x-nx,y-ny,x+nx,y+ny);g.addColorStop(0,rgbS(col,1.25));g.addColorStop(1,rgbS(col,.5));c.fillStyle=g;c.fill();
    c.strokeStyle='rgba(255,255,255,.55)';c.lineWidth=.5;c.beginPath();c.moveTo(x,y);c.lineTo(ex,ey);c.stroke()}}
function pShroom(c,x,y,r,sd){const col=sd<.5?[40,190,170]:[200,90,210];const g=c.createRadialGradient(x-r*.35,y-r*.4,r*.1,x,y,r);g.addColorStop(0,rgbS(col,1.45));g.addColorStop(.6,rgbS(col));g.addColorStop(1,rgbS(col,.5));
  c.fillStyle=g;c.beginPath();c.arc(x,y,r,0,7);c.fill();c.fillStyle='rgba(255,255,240,.55)';for(let i=0;i<5;i++){const a=h2(i,sd*1e3|0)*6.28,d=h2(i+5,sd*1e3|0)*r*.7;c.beginPath();c.arc(x+Math.cos(a)*d,y+Math.sin(a)*d,r*.12,0,7);c.fill()}
  c.strokeStyle=rgbS(col,1.6,.5);c.lineWidth=.8;c.beginPath();c.arc(x,y,r-.5,0,7);c.stroke()}
function pPod(c,x,y,r,sd){const g=c.createRadialGradient(x-r*.3,y-r*.35,r*.1,x,y,r);g.addColorStop(0,'#c890e8');g.addColorStop(.6,'#7a3aa0');g.addColorStop(1,'#3a1a56');c.fillStyle=g;c.beginPath();c.ellipse(x,y,r,r*.85,sd*3,0,7);c.fill();
  c.strokeStyle='rgba(255,140,230,.35)';c.lineWidth=.6;for(let i=0;i<5;i++){const a=i/5*6.28+sd;c.beginPath();c.moveTo(x,y);c.quadraticCurveTo(x+Math.cos(a+.5)*r*.5,y+Math.sin(a+.5)*r*.5,x+Math.cos(a)*r*.95,y+Math.sin(a)*r*.8);c.stroke()}
  c.save();c.globalCompositeOperation='lighter';const gl=c.createRadialGradient(x,y,0,x,y,r*.4);gl.addColorStop(0,'rgba(120,255,220,.9)');gl.addColorStop(1,'rgba(120,255,220,0)');c.fillStyle=gl;c.beginPath();c.arc(x,y,r*.4,0,7);c.fill();c.restore()}
function pModule(c,x,y,w,d,rot){c.save();c.translate(x,y);c.rotate(rot);const g=c.createLinearGradient(0,-d/2,0,d/2);g.addColorStop(0,'#fbfcfd');g.addColorStop(.5,'#d4d8de');g.addColorStop(1,'#9aa0aa');c.fillStyle=g;crr(c,-w/2,-d/2,w,d,d/2);c.fill();
  c.fillStyle='rgba(60,70,80,.35)';for(let q=-w/2+5;q<w/2-3;q+=5)c.fillRect(q,-d/2,.6,d);c.fillStyle='#2a6aa0';for(let q=-w/2+4;q<w/2-3;q+=7)c.fillRect(q,-1,2.6,2);c.fillStyle='#d8b050';c.fillRect(-w/2+1,-d/2+1,3,d-2);c.restore()}
function pSolar(c,x,y,w,d,rot){c.save();c.translate(x,y);c.rotate(rot);c.fillStyle='#8a9098';c.fillRect(-w/2-1,-d/2-1,w+2,d+2);const g=c.createLinearGradient(-w/2,-d/2,w/2,d/2);g.addColorStop(0,'#3a6ab0');g.addColorStop(1,'#1a3060');c.fillStyle=g;c.fillRect(-w/2,-d/2,w,d);
  c.strokeStyle='rgba(180,210,255,.45)';c.lineWidth=.4;for(let q=-w/2+3;q<w/2;q+=3){c.beginPath();c.moveTo(q,-d/2);c.lineTo(q,d/2);c.stroke()}for(let q=-d/2+3;q<d/2;q+=3){c.beginPath();c.moveTo(-w/2,q);c.lineTo(w/2,q);c.stroke()}c.restore()}
function pPad(c,x,y,r){c.fillStyle='#5a5c62';c.beginPath();c.arc(x,y,r,0,7);c.fill();c.strokeStyle='#e8c040';c.lineWidth=1.4;c.beginPath();c.arc(x,y,r*.78,0,7);c.stroke();c.fillStyle='#f2f2f2';c.font='bold 9px sans-serif';c.textAlign='center';c.textBaseline='middle';c.fillText('H',x,y+.5);
  for(let i=0;i<8;i++){const a=i/8*6.28;c.fillStyle=i%2?'#ff5a40':'#ffe0a0';c.beginPath();c.arc(x+Math.cos(a)*r*.92,y+Math.sin(a)*r*.92,.8,0,7);c.fill()}}
function pDeadTree(c,x,y,r,sd){c.strokeStyle='#1e1a1a';c.lineCap='round';for(let i=0;i<5;i++){const a=h2(i,sd*1e3|0)*6.28,L=r*(.5+h2(i+2,sd*1e3|0)*.5);c.lineWidth=1.4-i*.15;c.beginPath();c.moveTo(x,y);c.lineTo(x+Math.cos(a)*L,y+Math.sin(a)*L);c.lineTo(x+Math.cos(a+.5)*L*1.2,y+Math.sin(a+.5)*L*1.2);c.stroke()}
  c.fillStyle='#2a2222';c.beginPath();c.arc(x,y,1.6,0,7);c.fill();c.fillStyle='rgba(255,120,40,.6)';c.beginPath();c.arc(x+.4,y+.3,.7,0,7);c.fill()}
function pVent(c,x,y,r){c.fillStyle='#1a1414';c.beginPath();c.arc(x,y,r*.3,0,7);c.fill();const g=c.createRadialGradient(x+r*.4,y-r*.4,0,x+r*.4,y-r*.4,r*1.4);g.addColorStop(0,'rgba(240,236,230,.55)');g.addColorStop(1,'rgba(240,236,230,0)');c.fillStyle=g;c.beginPath();c.arc(x+r*.4,y-r*.4,r*1.4,0,7);c.fill()}
function pForge(c,x,y,w,d,sd){c.fillStyle='#3a383e';c.fillRect(x-w/2,y-d/2,w,d);c.fillStyle='#4e4a52';c.fillRect(x-w/2+2,y-d/2+2,w-4,d-4);
  c.save();c.globalCompositeOperation='lighter';c.fillStyle='rgba(255,140,40,.9)';for(let q=-w/2+4;q<w/2-2;q+=4)c.fillRect(x+q,y-1,2,2);const g=c.createRadialGradient(x,y,0,x,y,w*.7);g.addColorStop(0,'rgba(255,110,30,.25)');g.addColorStop(1,'rgba(255,110,30,0)');c.fillStyle=g;c.fillRect(x-w,y-w,w*2,w*2);c.restore();
  c.fillStyle='#2a282c';c.beginPath();c.arc(x+w*.3,y-d*.2,2.2,0,7);c.fill()}
function pTuft(c,x,y,col,k){c.strokeStyle=rgbS(col,k,.32);c.lineWidth=.6;c.beginPath();c.moveTo(x,y);c.lineTo(x-1.2,y-2.6);c.moveTo(x,y);c.lineTo(x+.3,y-3);c.moveTo(x,y);c.lineTo(x+1.5,y-2.4);c.stroke()}

// ---- landmark props that make each world unmistakable ----
function pPyramid(c,x,y,R,sd){const st=[226,190,128],k=R*.12;
  c.fillStyle='rgba(120,80,40,.35)';c.beginPath();c.moveTo(x-R,y-R);c.lineTo(x+R*1.9,y+R*.6);c.lineTo(x+R*1.9,y+R*1.9);c.lineTo(x+R*.6,y+R*1.9);c.lineTo(x-R,y+R);c.closePath();c.fill();
  const tri=(ax,ay,bx,by,l)=>{c.fillStyle=rgbS(st,l);c.beginPath();c.moveTo(x+k,y-k);c.lineTo(ax,ay);c.lineTo(bx,by);c.closePath();c.fill()};
  tri(x-R,y-R,x+R,y-R,1.18);tri(x-R,y-R,x-R,y+R,1.02);tri(x+R,y-R,x+R,y+R,.7);tri(x-R,y+R,x+R,y+R,.58);
  c.strokeStyle='rgba(90,60,30,.22)';c.lineWidth=.6;for(let i=1;i<9;i++){const q=i/9,r=R*(1-q);c.strokeRect(x+k*q-r,y-k*q-r,r*2,r*2)}
  c.strokeStyle='rgba(255,240,200,.4)';c.lineWidth=.8;c.beginPath();c.moveTo(x-R,y-R);c.lineTo(x+k,y-k);c.stroke();
  c.fillStyle='rgba(236,206,150,.8)';for(let i=0;i<10;i++){c.beginPath();c.ellipse(x-R+h2(i,sd*1e3|0)*R*2,y+R+1,3+h2(i,4)*5,1.6,0,0,7);c.fill()}
  if(sd>.5){c.fillStyle='#3a2a18';c.fillRect(x-2,y+R*.55,4,5)}}
function pObelisk(c,x,y,sd){c.fillStyle='rgba(120,80,40,.35)';c.beginPath();c.moveTo(x-2,y);c.lineTo(x+16,y+20);c.lineTo(x+19,y+18);c.lineTo(x+2,y-2);c.fill();
  c.fillStyle='#e8cc90';c.fillRect(x-3,y-3,6,6);c.fillStyle='#b89458';c.fillRect(x,y-3,3,6);c.fillStyle='#f6e2b0';c.fillRect(x-1.2,y-1.2,2.4,2.4)}
function pIceCrack(c,x,y,r,sd){c.lineCap='round';for(let n=0;n<3;n++){let px=x,py=y,a=h2(n,sd*1e3|0)*6.28;c.beginPath();c.moveTo(px,py);for(let i=0;i<6;i++){a+=(h2(i+n*9,sd*77|0)-.5)*1.4;const L=r*(.2+h2(i,n+5)*.25);px+=Math.cos(a)*L;py+=Math.sin(a)*L;c.lineTo(px,py)}
  c.strokeStyle='rgba(60,110,150,.45)';c.lineWidth=1.3;c.stroke();c.strokeStyle='rgba(255,255,255,.75)';c.lineWidth=.5;c.stroke()}}
function pOutpost(c,x,y,sd){c.fillStyle='rgba(30,60,90,.25)';c.beginPath();c.arc(x+6,y+7,16,0,7);c.fill();
  c.fillStyle='rgba(255,255,255,.9)';c.beginPath();c.arc(x,y,17,0,7);c.fill();c.strokeStyle='rgba(120,150,180,.5)';c.lineWidth=.8;c.setLineDash([2,2]);c.stroke();c.setLineDash([]);
  pDome(c,x-5,y-3,7,[214,224,236]);pModule(c,x+6,y+6,14,6,.4);c.fillStyle='#c84a3a';c.fillRect(x+7,y-10,5,5);
  c.strokeStyle='#5a6270';c.lineWidth=.8;c.beginPath();c.moveTo(x+9.5,y-7.5);c.lineTo(x+9.5,y-16);c.stroke();c.fillStyle='#e8eef4';c.beginPath();c.ellipse(x+9.5,y-16,3.2,1.4,.5,0,7);c.fill()}
function pCoral(c,x,y,r,sd){const cols=[[255,120,140],[255,170,90],[200,110,230],[120,230,200]];for(let i=0;i<6;i++){const a=h2(i,sd*1e3|0)*6.28,d=h2(i+6,sd*1e3|0)*r;
  c.fillStyle=rgbS(cols[(i+Math.floor(sd*4))%4],1,.55);c.beginPath();c.arc(x+Math.cos(a)*d,y+Math.sin(a)*d,1+h2(i,3)*2.2,0,7);c.fill()}}
function pSailboat(c,x,y,a){c.save();c.translate(x,y);c.rotate(a);c.strokeStyle='rgba(255,255,255,.5)';c.lineWidth=1;c.beginPath();c.moveTo(0,6);c.lineTo(-3,22);c.moveTo(0,6);c.lineTo(3,22);c.stroke();
  c.fillStyle='#f4efe4';c.beginPath();c.ellipse(0,0,2.6,6,0,0,7);c.fill();c.fillStyle='#fff';c.beginPath();c.moveTo(0,-4);c.lineTo(6,1);c.lineTo(0,3);c.closePath();c.fill();c.restore()}
// ---- stage 4: medieval patchwork of fields, hedgerows, woods and ponds ----
function medField(X,Y){const wx=X+(vn(X/110,Y/110)-.5)*46,wy=Y+(vn(X/110+50,Y/110)-.5)*46,cw=74,chh=58,gx=Math.floor(wx/cw),gy=Math.floor(wy/chh),fx=wx/cw-gx,fy=wy/chh-gy;
  return{gx,gy,h:h2(gx*3+11,gy*7+5),bd:Math.min(fx*cw,(1-fx)*cw,fy*chh,(1-fy)*chh),side:fx<.5?(fy<.5?0:1):(fy<.5?2:3)}}
function tMedieval(x,wy,X,Y){
  oH=fbm(X/300,Y/300,3)*.75;
  const pd=fbm(X/140+300,Y/140,3);
  if(pd<.2){setA(PP.water1);mixA(PP.water2,ss(.185,.13,pd));oT=pd<.185?0:1;oH=.1;return}
  if(pd<.214){setA(PP.bank);oT=2;oH=.1;return}
  const m=fbm(X/260+40,Y/260,3);
  if(m>.645){setA(PP.forest);mixA(PP.forest2,ss(.68,.76,m));oT=9;return}
  if(fbm(X/360+90,Y/360,3)>.66){setA(PP.town);mixA(PP.town2,ss(.4,.6,vn(X/30,Y/30)));oT=8;return}
  const f=medField(X,Y),F=PP.field;setA(F[Math.floor(f.h*F.length)]);
  if(f.h<.6){const a=h2(f.gx,f.gy+9)*3.14,s=Math.sin((X*Math.cos(a)+Y*Math.sin(a))/2.3),k=1+s*(f.h<.25?.13:.06);oR*=k;oG*=k;oB*=k}
  oT=3;if(f.bd<3.4&&h2(f.gx+7,f.gy+f.side)>.22){setA(PP.hedge);oT=9}
}
// ---- stage 9: jungle with a muddy river, clearings and ancient temple plazas ----
function tJungle(x,wy,X,Y){
  oH=fbm(X/240,Y/240,3)*.8;
  const rw=riverW(wy)*1.2,dist=Math.abs(x-riverX(wy)+(vn(X/70,Y/70)-.5)*18);
  if(dist<rw/2){setA(PP.water1);mixA(PP.water2,ss(rw/2-3,rw/2-12,dist));oT=dist<rw/2-5?0:1;oH=.1;return}
  if(dist<rw/2+5){setA(PP.bank);oT=2;oH=.1;return}
  if(fbm(X/330+150,Y/330,3)>.655){setA(PP.stone);mixA(PP.moss,ss(.35,.65,fbm(X/40,Y/40,2)));oT=8;oH=.35;return}
  const cl=fbm(X/200+70,Y/200,3);
  if(cl<.37){setA(PP.clear1);mixA(PP.clear2,ss(.3,.37,cl));oT=3;return}
  setA(PP.canopy1);mixA(PP.canopy2,ss(.42,.62,fbm(X/46,Y/46,2)));oT=9;
}
// ---- stage 11: the Baron's citadel, metal deck plates, seams, energy trench and blocks ----
function tCitadel(x,wy,X,Y){
  oH=0;const d=Math.abs(x-canalX(wy));
  if(d<13){setA(PP.trench);mixA(PP.glow,ss(6,0,d)*.85);oT=d<9?0:1;return}
  if(d<18){setA(PP.rim);oT=2;return}
  const px=X/48,py=Y/48,gx=Math.floor(px),gy=Math.floor(py),fx=px-gx,fy=py-gy,h=h2(gx*5+1,gy*3+7);
  setA(PP.deck1);mixA(PP.deck2,h*.8);const e=Math.min(fx,1-fx,fy,1-fy)*48;
  const blk=fbm(X/300+90,Y/300,3);oT=blk>.6?8:3;if(oT===8)mixA(PP.block,.7);
  if(e<1.6)mixA(PP.seam,.75);else if(e<3.2)mixA(PP.deck2,.25);
}
// ---- props for the new worlds ----
function pCastle(c,x,y,R,sd,ruin){
  const st=[178,172,160],dk=[110,104,96],roof=sd<.5?[160,70,48]:[70,86,120],mR=R*1.2;
  // moat and drawbridge
  c.fillStyle='rgba(54,98,112,.95)';crr(c,x-mR,y-mR,mR*2,mR*2,R*.35);c.fill();c.strokeStyle='rgba(220,240,240,.35)';c.lineWidth=1.2;c.stroke();
  c.fillStyle=rgbS([120,150,80]);crr(c,x-R-3,y-R-3,R*2+6,R*2+6,R*.25);c.fill();
  c.fillStyle='#7a5432';c.fillRect(x-5,y+R,10,mR-R+3);c.strokeStyle='rgba(40,24,10,.5)';c.lineWidth=.6;for(let q=y+R+1;q<y+mR+3;q+=2){c.beginPath();c.moveTo(x-5,q);c.lineTo(x+5,q);c.stroke()}
  // courtyard
  const cg=c.createLinearGradient(x-R,y-R,x+R,y+R);cg.addColorStop(0,rgbS([176,150,108]));cg.addColorStop(1,rgbS([140,118,84]));c.fillStyle=cg;c.fillRect(x-R+5,y-R+5,R*2-10,R*2-10);
  c.fillStyle='rgba(90,70,40,.18)';for(let i=0;i<40;i++){c.fillRect(x-R+6+h2(i,sd*1e3|0)*(R*2-12),y-R+6+h2(i+40,sd*1e3|0)*(R*2-12),2,1.4)}
  // curtain walls with crenellations (gaps when ruined)
  const wall=(x0,y0,x1,y1)=>{const L=Math.hypot(x1-x0,y1-y0),ux=(x1-x0)/L,uy=(y1-y0)/L,n=Math.floor(L/5);
    for(let i=0;i<n;i++){if(ruin&&h2(i,(x0+y0+sd*99)|0)<.22)continue;const ax=x0+ux*i*5,ay=y0+uy*i*5,bx=ax+ux*5.4,by=ay+uy*5.4;
      c.strokeStyle=rgbS(st,.72);c.lineWidth=7;c.beginPath();c.moveTo(ax+1,ay+1.2);c.lineTo(bx+1,by+1.2);c.stroke();
      c.strokeStyle=rgbS(st,1.02);c.lineWidth=6;c.beginPath();c.moveTo(ax,ay);c.lineTo(bx,by);c.stroke();
      c.strokeStyle=rgbS(st,1.2);c.lineWidth=1.2;c.beginPath();c.moveTo(ax-uy*2.4,ay+ux*2.4);c.lineTo(bx-uy*2.4,by+ux*2.4);c.stroke();
      if(i%2===0){c.fillStyle=rgbS(dk);c.fillRect(ax-uy*3-1+ux*1.5,ay+ux*3-1+uy*1.5,2,2)}}};
  wall(x-R,y-R,x+R,y-R);wall(x+R,y-R,x+R,y+R);wall(x+R,y+R,x-R,y+R);wall(x-R,y+R,x-R,y-R);
  if(ruin)for(let i=0;i<18;i++){c.fillStyle=rgbS(st,.75+h2(i,sd*55|0)*.5);const a=h2(i,sd*77|0)*6.28,rr2=R*(.8+h2(i+3,9)*.4);c.fillRect(x+Math.cos(a)*rr2,y+Math.sin(a)*rr2,1.6+h2(i,4)*2.2,1.4+h2(i,5)*1.8)}
  // inner buildings along the north wall
  for(let i=0;i<2;i++){const bx=x-R*.5+i*R*.55,by=y-R+11;c.fillStyle=rgbS(roof,1.1);c.fillRect(bx-7,by-4,14,4);c.fillStyle=rgbS(roof,.75);c.fillRect(bx-7,by,14,4)}
  // corner towers
  for(const[a,b]of[[-1,-1],[1,-1],[-1,1],[1,1]]){const tx=x+a*R,ty=y+b*R,tr=R*.26;
    c.fillStyle=rgbS(st,.8);c.beginPath();c.arc(tx,ty,tr+2.2,0,7);c.fill();c.fillStyle=rgbS(st,1.05);c.beginPath();c.arc(tx-.5,ty-.5,tr+1.4,0,7);c.fill();
    if(ruin&&(a+b)%2===0){c.fillStyle='#3a3226';c.beginPath();c.arc(tx,ty,tr-.6,0,7);c.fill();c.fillStyle='rgba(100,140,60,.7)';c.beginPath();c.arc(tx+1,ty+1,tr*.5,0,7);c.fill();continue}
    for(let i=0;i<10;i++){const a0=i/10*6.283,a1=a0+6.283/10,lit=.75+.45*Math.max(0,Math.cos(a0+.31-3.93));c.fillStyle=rgbS(roof,lit);c.beginPath();c.moveTo(tx,ty);c.arc(tx,ty,tr,a0,a1);c.closePath();c.fill()}
    c.fillStyle=rgbS(roof,1.4);c.beginPath();c.arc(tx-tr*.15,ty-tr*.15,1,0,7);c.fill()}
  // gatehouse
  for(const s of[-1,1]){c.fillStyle=rgbS(st,.95);c.beginPath();c.arc(x+s*7,y+R,4.2,0,7);c.fill();c.fillStyle=rgbS(roof,.9);c.beginPath();c.arc(x+s*7,y+R,3,0,7);c.fill()}
  // keep: pyramid roof and banner
  const k=R*.36,kx=x+(sd-.5)*R*.25,ky=y-(sd-.3)*R*.15;c.fillStyle=rgbS(st,.9);c.fillRect(kx-k-1.5,ky-k-1.5,k*2+3,k*2+3);
  if(ruin){c.fillStyle='#3a3226';c.fillRect(kx-k+1.5,ky-k+1.5,k*2-3,k*2-3);c.fillStyle='rgba(100,140,60,.6)';c.beginPath();c.arc(kx,ky,k*.5,0,7);c.fill();return}
  const tri=(ax,ay,bx,by,l)=>{c.fillStyle=rgbS(roof,l);c.beginPath();c.moveTo(kx,ky);c.lineTo(ax,ay);c.lineTo(bx,by);c.closePath();c.fill()};
  tri(kx-k,ky-k,kx+k,ky-k,1.25);tri(kx-k,ky-k,kx-k,ky+k,1.05);tri(kx+k,ky-k,kx+k,ky+k,.72);tri(kx-k,ky+k,kx+k,ky+k,.6);
  c.strokeStyle=rgbS(roof,.5,.5);c.lineWidth=.5;c.beginPath();c.moveTo(kx-k,ky-k);c.lineTo(kx+k,ky+k);c.moveTo(kx+k,ky-k);c.lineTo(kx-k,ky+k);c.stroke();
  c.strokeStyle='#2a2018';c.lineWidth=.8;c.beginPath();c.moveTo(kx,ky);c.lineTo(kx,ky-9);c.stroke();c.fillStyle=sd<.5?'#d8302a':'#2a5ab0';c.beginPath();c.moveTo(kx,ky-9);c.lineTo(kx+7,ky-7.5);c.lineTo(kx,ky-5.5);c.closePath();c.fill();
}
function pHay(c,x,y,r){const g=c.createRadialGradient(x-r*.35,y-r*.35,.5,x,y,r);g.addColorStop(0,'#f6e09a');g.addColorStop(1,'#b8902e');c.fillStyle=g;c.beginPath();c.arc(x,y,r,0,7);c.fill();
  c.strokeStyle='rgba(120,90,30,.55)';c.lineWidth=.5;c.beginPath();for(let a=0;a<12;a+=.5){const rr2=a/12*r*.9;c.lineTo(x+Math.cos(a)*rr2,y+Math.sin(a)*rr2)}c.stroke()}
function pSheep(c,x,y,a){c.save();c.translate(x,y);c.rotate(a);c.fillStyle='rgba(0,0,0,.18)';c.beginPath();c.ellipse(1,1.4,2.4,1.6,0,0,7);c.fill();c.fillStyle='#f4f0e6';c.beginPath();c.ellipse(0,0,2.3,1.5,0,0,7);c.fill();c.fillStyle='#2a2420';c.beginPath();c.arc(2.3,0,.8,0,7);c.fill();c.restore()}
function pJTree(c,x,y,r,col,sd,flower){
  const B=blobsOf(r,sd,7);
  c.fillStyle=rgbS(col,.55);c.beginPath();for(const b of B){c.moveTo(x+b[0]+b[2]+.8,y+b[1]+.6);c.arc(x+b[0]+.4,y+b[1]+.6,b[2]+.8,0,7)}c.fill();
  c.fillStyle=rgbS(col,.95);c.beginPath();for(const b of B){c.moveTo(x+b[0]+b[2],y+b[1]);c.arc(x+b[0],y+b[1],b[2],0,7)}c.fill();
  c.fillStyle=rgbS(col,1.3,.75);for(const b of B){c.beginPath();c.arc(x+b[0]-b[2]*.3,y+b[1]-b[2]*.32,b[2]*.5,0,7);c.fill()}
  c.fillStyle=rgbS(col,1.6,.5);for(const b of B){c.beginPath();c.arc(x+b[0]-b[2]*.42,y+b[1]-b[2]*.45,b[2]*.22,0,7);c.fill()}
  if(flower){c.fillStyle=flower;for(let i=0;i<7;i++){const a=h2(i,sd*3e3|0)*6.28,dd=h2(i+5,sd*2e3|0)*r*.8;c.beginPath();c.arc(x+Math.cos(a)*dd,y+Math.sin(a)*dd,.9+h2(i,7)*.7,0,7);c.fill()}}
}
function pTemple(c,x,y,R,sd){
  const st=[170,164,140],ms=[96,124,64];
  c.fillStyle=rgbS([150,144,120]);c.fillRect(x-R*1.25,y-R*1.25,R*2.5,R*2.5);c.strokeStyle='rgba(60,56,44,.3)';c.lineWidth=.6;
  for(let q=-R*1.25;q<R*1.25;q+=6){c.beginPath();c.moveTo(x+q,y-R*1.25);c.lineTo(x+q,y+R*1.25);c.moveTo(x-R*1.25,y+q);c.lineTo(x+R*1.25,y+q);c.stroke()}
  for(let l=0;l<4;l++){const s=R*(1-l*.21),sh=1.9;
    c.fillStyle=rgbS(st,.62);c.fillRect(x-s+sh,y-s+sh,s*2,s*2);c.fillStyle=rgbS(st,1.04+l*.05);c.fillRect(x-s,y-s,s*2,s*2);
    c.fillStyle=rgbS(st,1.22);c.fillRect(x-s,y-s,s*2,1.4);c.fillRect(x-s,y-s,1.4,s*2);c.fillStyle=rgbS(st,.78);c.fillRect(x-s,y+s-1.4,s*2,1.4);c.fillRect(x+s-1.4,y-s,1.4,s*2)}
  // stairs on four sides
  c.fillStyle=rgbS(st,.9);for(const[a,b]of[[0,1],[0,-1],[1,0],[-1,0]]){const w=R*.22;for(let i=0;i<7;i++){const d=R*(.36+i*.1);c.fillStyle=rgbS(st,i%2?.82:1.12);if(a)c.fillRect(x+a*d-1,y-w,2,w*2);else c.fillRect(x-w,y+b*d-1,w*2,2)}}
  c.fillStyle=rgbS(st,1.15);c.fillRect(x-R*.2,y-R*.2,R*.4,R*.4);c.fillStyle='#1c1a14';c.fillRect(x-R*.07,y-R*.02,R*.14,R*.2);
  for(let i=0;i<9;i++){const a=h2(i,sd*1e3|0)*6.28,dd=h2(i+9,sd*1e3|0)*R*1.1;c.fillStyle=rgbS(ms,.8+h2(i,3)*.6,.75);c.beginPath();c.arc(x+Math.cos(a)*dd,y+Math.sin(a)*dd,1.5+h2(i,4)*3.5,0,7);c.fill()}
  c.strokeStyle='rgba(40,30,20,.45)';c.lineWidth=.6;for(let i=0;i<5;i++){const a=h2(i,sd*7e3|0)*6.28,x0=x+Math.cos(a)*R*.5,y0=y+Math.sin(a)*R*.5;c.beginPath();c.moveTo(x0,y0);c.lineTo(x0+(h2(i,2)-.5)*12,y0+(h2(i,3)-.5)*12);c.stroke()}
}
function pColumn(c,x,y,r,broken){c.fillStyle='rgba(20,24,14,.3)';c.beginPath();c.arc(x+r*.6,y+r*.8,r,0,7);c.fill();
  const g=c.createRadialGradient(x-r*.3,y-r*.3,.3,x,y,r);g.addColorStop(0,'#e4dcc4');g.addColorStop(1,'#8a8470');c.fillStyle=g;c.beginPath();c.arc(x,y,r,0,7);c.fill();
  if(broken){c.fillStyle='rgba(90,120,60,.7)';c.beginPath();c.arc(x+r*.2,y,r*.5,0,7);c.fill()}else{c.strokeStyle='rgba(80,74,60,.5)';c.lineWidth=.5;c.beginPath();c.arc(x,y,r*.6,0,7);c.stroke()}}
function pTowerSF(c,x,y,r,sd){
  const n=8,pts=a=>{c.beginPath();for(let i=0;i<n;i++){const t=i/n*6.283+Math.PI/8;c.lineTo(x+Math.cos(t)*a,y+Math.sin(t)*a)}c.closePath()};
  pts(r);const g=c.createLinearGradient(x-r,y-r,x+r,y+r);g.addColorStop(0,'#7c7290');g.addColorStop(1,'#2a2436');c.fillStyle=g;c.fill();
  pts(r*.72);c.fillStyle='#3a3248';c.fill();pts(r*.5);const g2=c.createLinearGradient(x-r,y-r,x+r,y+r);g2.addColorStop(0,'#9a90b0');g2.addColorStop(1,'#443c56');c.fillStyle=g2;c.fill();
  const col=sd<.5?'255,60,170':'80,220,255';c.save();c.globalCompositeOperation='lighter';const gl=c.createRadialGradient(x,y,0,x,y,r*.9);gl.addColorStop(0,`rgba(${col},.95)`);gl.addColorStop(.3,`rgba(${col},.35)`);gl.addColorStop(1,`rgba(${col},0)`);c.fillStyle=gl;c.beginPath();c.arc(x,y,r*.9,0,7);c.fill();c.restore();
  for(let i=0;i<4;i++){const a=i/4*6.283+sd*2;c.fillStyle=`rgba(${col},.9)`;c.fillRect(x+Math.cos(a)*r*.86-1,y+Math.sin(a)*r*.86-1,2,2)}}
function pVentSF(c,x,y,w,d){c.fillStyle='#1c1826';c.fillRect(x-w/2,y-d/2,w,d);c.fillStyle='#3a3448';for(let q=-w/2+1.5;q<w/2-1;q+=2.6)c.fillRect(x+q,y-d/2+1,1.3,d-2);
  c.save();c.globalCompositeOperation='lighter';c.fillStyle='rgba(255,90,40,.35)';c.fillRect(x-w/2+1,y-d/2+1,w-2,d-2);c.restore()}
function pHexPad(c,x,y,r){c.beginPath();for(let i=0;i<6;i++){const a=i/6*6.283;c.lineTo(x+Math.cos(a)*r,y+Math.sin(a)*r)}c.closePath();c.fillStyle='#2c2838';c.fill();c.strokeStyle='#f2c230';c.lineWidth=1.2;c.setLineDash([3,2]);c.stroke();c.setLineDash([]);
  c.strokeStyle='rgba(80,220,255,.7)';c.lineWidth=1;c.beginPath();c.arc(x,y,r*.55,0,7);c.stroke();c.fillStyle='rgba(80,220,255,.8)';c.font='bold 8px sans-serif';c.textAlign='center';c.textBaseline='middle';c.fillText('X',x,y+.5)}
// ---------- the road: dirt track in the country, asphalt in town, plank bridges over water ----------
function paintRail(c,top,th){const runs=[];let cur=null;
  for(let wy=top+30;wy>=top-CH-30;wy-=2){if(!railOn(wy)){cur=null;continue}if(!cur){cur=[];runs.push(cur)}const x=railX(wy);sample(x,wy);cur.push([x,top-wy,oT<=1,wy])}
  for(const r of runs)if(r.length>2){paintRailRun(c,top,th,r);
    for(const e of[r[0],r[r.length-1]]){if(!railOn(e[3]+(e===r[0]?3:-3))){c.fillStyle='#c8402e';c.fillRect(e[0]-7,e[1]-1.6,14,3.2);c.fillStyle='#f2f2f2';for(let q=-5;q<6;q+=4)c.fillRect(e[0]+q,e[1]-1.6,2,3.2)}}}}
function paintRailRun(c,top,th,seg){
  const line=(f,o=0)=>{c.beginPath();let on=false;for(let i=0;i<seg.length;i++){const s=seg[i];if(f&&!f(s)){on=false;continue}const n=seg[Math.min(seg.length-1,i+1)],p=seg[Math.max(0,i-1)],dx=n[0]-p[0],dy=n[1]-p[1],l=Math.hypot(dx,dy)||1,px=-dy/l*o,py=dx/l*o;
    if(!on){c.moveTo(s[0]+px,s[1]+py);on=true}else c.lineTo(s[0]+px,s[1]+py)}};
  c.lineCap='butt';c.lineJoin='round';
  line(s=>!s[2]);c.strokeStyle='rgba(60,50,40,.35)';c.lineWidth=17;c.stroke();c.strokeStyle='#8a8478';c.lineWidth=14;c.stroke();c.strokeStyle='rgba(255,255,255,.12)';c.lineWidth=6;c.stroke();
  // steel bridges over water
  line(s=>s[2]);c.strokeStyle='rgba(10,20,30,.35)';c.lineWidth=16;c.save();c.translate(5,6);c.stroke();c.restore();c.strokeStyle='#4a4e56';c.lineWidth=13;c.stroke();
  for(const o of[-6.5,6.5]){line(s=>s[2],o);c.strokeStyle='#2a2e34';c.lineWidth=1.6;c.stroke()}
  // sleepers
  for(let i=1;i<seg.length-1;i+=2){const s=seg[i],n=seg[i+1],p=seg[i-1],dx=n[0]-p[0],dy=n[1]-p[1],l=Math.hypot(dx,dy)||1,ux=dx/l,uy=dy/l;
    c.strokeStyle=s[2]?'#3a3e44':'#5a3e26';c.lineWidth=1.5;c.beginPath();c.moveTo(s[0]-uy*6,s[1]+ux*6);c.lineTo(s[0]+uy*6,s[1]-ux*6);c.stroke()}
  for(const o of[-3.4,3.4]){line(null,o);c.strokeStyle='rgba(40,36,34,.4)';c.lineWidth=1.4;c.stroke();line(null,o-.4);c.strokeStyle='#c8ccd2';c.lineWidth=.7;c.stroke()}
}
function paintRoad(c,top,th){const runs=[];let cur=null;
  for(let wy=top+30;wy>=top-CH-30;wy-=3){if(!roadOn(wy)){cur=null;continue}if(!cur){cur=[];runs.push(cur)}const x=roadX(wy);sample(x,wy);cur.push([x,top-wy,oT<=1,wy])}
  const D=DIRT[th]||DIRT.river;
  for(const r of runs)if(r.length>2){for(const e of[r[0],r[r.length-1]])if(!roadOn(e[3]+(e===r[0]?4:-4))&&!e[2]&&th!=='city'&&th!=='citadel'){c.fillStyle=rgbS(D,.8,.6);c.beginPath();c.ellipse(e[0],e[1],26,18,0,0,7);c.fill();c.fillStyle=rgbS(D,1,.9);c.beginPath();c.ellipse(e[0],e[1],22,14,0,0,7);c.fill()}
    paintRoadRun(c,top,th,r)}}
function paintRoadRun(c,top,th,seg){
  const path=(f)=>{c.beginPath();let on=false;for(const s of seg){if(f&&!f(s)){on=false;continue}if(!on){c.moveTo(s[0],s[1]);on=true}else c.lineTo(s[0],s[1])}};
  c.lineCap='round';c.lineJoin='round';
  if(th==='city'){path(s=>!s[2]);c.strokeStyle='rgba(200,196,186,.9)';c.lineWidth=22;c.stroke();c.strokeStyle='#4a4a50';c.lineWidth=17;c.stroke();
    c.strokeStyle='rgba(255,255,255,.06)';c.lineWidth=8;c.stroke();c.setLineDash([6,7]);c.strokeStyle='rgba(242,200,80,.85)';c.lineWidth=1;c.stroke();c.setLineDash([])}
  else if(th==='citadel'){path(s=>!s[2]);c.strokeStyle='#14121a';c.lineWidth=22;c.stroke();c.strokeStyle='#2c2838';c.lineWidth=18;c.stroke();
    c.save();c.globalCompositeOperation='lighter';for(const o of[-7,7]){c.beginPath();let on=false;for(const s2 of seg){if(s2[2]){on=false;continue}if(!on){c.moveTo(s2[0]+o,s2[1]);on=true}else c.lineTo(s2[0]+o,s2[1])}c.strokeStyle='rgba(80,220,255,.55)';c.lineWidth=1.1;c.stroke()}c.restore();
    c.setLineDash([10,8]);c.strokeStyle='rgba(255,60,170,.6)';c.lineWidth=1.2;path(s=>!s[2]);c.stroke();c.setLineDash([])}
  else{const D=DIRT[th]||DIRT.river;path(s=>!s[2]);c.strokeStyle=rgbS(D,.72,.55);c.lineWidth=19;c.stroke();c.strokeStyle=rgbS(D);c.lineWidth=14;c.stroke();
    c.strokeStyle=rgbS(D,1.15,.5);c.lineWidth=6;c.stroke();
    c.strokeStyle=rgbS(D,.62,.45);c.lineWidth=1.2;for(const o of[-3.6,3.6]){c.beginPath();let on=false;for(const s of seg){if(s[2]){on=false;continue}if(!on){c.moveTo(s[0]+o,s[1]);on=true}else c.lineTo(s[0]+o,s[1])}c.stroke()}
    for(let i=0;i<seg.length;i+=2){const s=seg[i];if(s[2])continue;const q=h2(i,top|0);if(q>.5)continue;c.fillStyle=rgbS(D,q<.25?.6:1.3,.8);c.beginPath();c.arc(s[0]+(h2(top|0,i)-.5)*12,s[1],.6+q,0,7);c.fill()}}
  // bridges
  let run=[];const flush=()=>{if(run.length<2||run.length>(th==='islands'||th==='jungle'?20:70)){run=[];return}
    c.strokeStyle='rgba(10,20,30,.35)';c.lineWidth=18;c.beginPath();run.forEach((s,i)=>i?c.lineTo(s[0]+5,s[1]+6):c.moveTo(s[0]+5,s[1]+6));c.stroke();
    c.strokeStyle='#8a6038';c.lineWidth=16;c.beginPath();run.forEach((s,i)=>i?c.lineTo(s[0],s[1]):c.moveTo(s[0],s[1]));c.stroke();
    for(let i=0;i<run.length;i++){const s=run[i];c.strokeStyle=i%2?'#a87a4a':'#6e4a2a';c.lineWidth=1;c.beginPath();c.moveTo(s[0]-8,s[1]);c.lineTo(s[0]+8,s[1]);c.stroke()}
    for(const o of[-8.5,8.5]){c.strokeStyle='#3e2a18';c.lineWidth=1.4;c.beginPath();run.forEach((s,i)=>i?c.lineTo(s[0]+o,s[1]):c.moveTo(s[0]+o,s[1]));c.stroke()}run=[]};
  for(const s of seg){if(s[2])run.push(s);else{if(run.length)run.push(s);flush()}}flush();
}
// ---------- props placement ----------
function* paintProps(j){
  const c=j.c,top=j.top,bot=top-CH,th=j.th,en=decorEntry(top-CH/2),P=PALS[en.pal],pal=en.pal;
  const T=(x,sy)=>{const i=Math.floor(x/GS)+GP,r=Math.floor(sy/GS)+GP;if(i<0||i>=j.gw||r<0||r>=j.gh)return typeAt(x,top-sy);return j.T[r*j.gw+i]};
  const RL=railOn(top+30)||railOn(top-CH-30)||railOn(top-CH/2),RD=roadOn(top+30)||roadOn(top-CH-30)||roadOn(top-CH/2),nearRoad=(x,wy,dd)=>(RD&&roadOn(wy)&&Math.abs(x-roadX(wy))<dd)||(RL&&railOn(wy)&&Math.abs(x-railX(wy))<dd*.85+4);
  const objs=[];
  const grid=(step,salt,fn)=>{const g0=Math.floor((bot-40)/step),g1=Math.floor((top+40)/step),nx=Math.ceil(W/step);
    for(let gy=g0;gy<=g1;gy++)for(let gx=-1;gx<=nx;gx++){const h=h2(gx*7+salt,gy*13+salt*3);
      const x=(gx+.5+(h2(gx+salt,gy*3+1)-.5)*.9)*step,wy=(gy+.5+(h2(gx*5,gy+salt)-.5)*.9)*step,sy=top-wy;if(sy<-40||sy>CH+40)continue;fn(gx,gy,x,wy,sy,h)}};
  const add=(sy,sh,body)=>objs.push([sy,sh,body]);
  const OC=4,ow=W/OC,oh=CH/OC,occ=new Uint8Array(ow*oh);j.occ=occ;
  const mark=(x,sy,r)=>{for(let cy=Math.max(0,Math.floor((sy-r)/OC));cy<=Math.min(oh-1,Math.floor((sy+r)/OC));cy++)for(let cx=Math.max(0,Math.floor((x-r)/OC));cx<=Math.min(ow-1,Math.floor((x+r)/OC));cx++){const dx=(cx+.5)*OC-x,dy=(cy+.5)*OC-sy;if(dx*dx+dy*dy<=r*r+OC*OC)occ[cy*ow+cx]=1}};
  const addS=(x,sy,r,sh,body)=>{mark(x,sy,r);objs.push([sy,sh,body])};
  const treeCols=P.treeCols||[P.forest||P.jungle||[70,110,50]];
  const tcol=(x,wy)=>{const q=vn((x+S.x)/90,(wy+S.y)/90);return treeCols[Math.floor(q*treeCols.length*.999)]};
  const rockCol=P.rock2||P.rockTop||P.rock||P.rock1||[150,140,130];
  const snow=pal==='ice'||pal==='alpine';
  // ground texture strokes: grass tufts, sand ripples, cracks
  const base=P.grass1||P.valley||P.sand1||P.beach||P.concrete||[120,140,70];
  for(let i=0;i<380;i++){if((i&63)===63)yield;const x=h2(i,j.k*7+1)*W,sy=h2(i+1e4,j.k*7+2)*CH,t=T(x,sy);
    if(th==='desert'&&t===3){c.strokeStyle=i%2?'rgba(255,240,200,.35)':'rgba(140,90,40,.25)';c.lineWidth=.6;c.beginPath();c.moveTo(x-3,sy+1);c.quadraticCurveTo(x,sy-1,x+3,sy+1);c.stroke()}
    else if(th==='mountain'&&pal==='ice'&&(t===3||t===7)){c.fillStyle=i%2?'rgba(255,255,255,.9)':'rgba(150,190,230,.5)';c.fillRect(x,sy,1.1,1.1)}
    else if((t===3||t===2)&&(th==='river'||th==='mountain'||th==='islands'||th==='jungle'))pTuft(c,x,sy,base,i%3===0?.6:1.3);
    else if(th==='citadel'&&t===3&&i%2){c.fillStyle=i%4===1?'rgba(200,190,230,.35)':'rgba(10,6,20,.35)';c.fillRect(x,sy,1.2,1.2)}
    else if(th==='medieval'&&t===3&&i%4===0)pTuft(c,x,sy,[150,140,70],.8);
    else if(th==='alien'&&t===3&&i%2){c.fillStyle=i%4===1?'rgba(120,255,230,.45)':'rgba(255,150,240,.35)';c.beginPath();c.arc(x,sy,.7+h2(i,3)*.8,0,7);c.fill()}
    else if(th==='moon'&&t===3&&i%3===0){c.fillStyle='rgba(40,40,46,.35)';c.beginPath();c.arc(x,sy,.6+h2(i,4)*1.4,0,7);c.fill();c.fillStyle='rgba(255,255,255,.25)';c.beginPath();c.arc(x-.5,sy-.5,.5+h2(i,4)*.9,0,7);c.fill()}
    else if(th==='volcano'&&t===3&&i%2){c.strokeStyle='rgba(150,140,130,.25)';c.lineWidth=.6;c.beginPath();c.moveTo(x-3,sy);c.lineTo(x+3,sy+1);c.stroke()}
    else if(t<=1&&i%3===0){c.strokeStyle='rgba(235,248,250,.28)';c.lineWidth=.6;c.beginPath();c.arc(x,sy,2+h2(i,5)*3,3.6,5.8);c.stroke()}}
  // fields near the countryside
  if(th==='river'||(th==='mountain'&&!snow))grid(58,3,(gx,gy,x,wy,sy,h)=>{if(h>(pal==='medieval'?.7:.32)||!P.field)return;
    for(const[a,b]of[[0,0],[-18,-12],[18,12],[-18,12],[18,-12]])if(T(x+a,sy+b)!==3)return;if(nearRoad(x,wy,34))return;
    const rot=(vn((x+S.x)/300,(wy+S.y)/300)-.5)*.8,col=P.field[Math.floor(h2(gx+1,gy+2)*P.field.length)];add(sy-100,null,()=>pField(c,x,sy,40,28,rot,col,h))});
  // villages, bases, city blocks
  if(th==='city'){
    const BS=46,ASP=pal==='abyss'?[44,40,58]:[70,70,76],SW=pal==='abyss'?[96,88,120]:[196,190,178];
    for(let gy=Math.floor((bot-40)/BS);gy<=Math.floor((top+40)/BS);gy++)for(let gx=0;gx<Math.ceil(W/BS);gx++){
      const cx=gx*BS+BS/2,wy=gy*BS+BS/2,sy=top-wy;if(T(cx,sy)!==8||nearRoad(cx,wy,34)||Math.abs(cx-canalX(wy))<40)continue;
      const sd=h2(gx*3+1,gy*7+2),s2=h2(gx+9,gy*3+4);
      add(sy-200,null,()=>{c.fillStyle=rgbS(ASP);c.fillRect(cx-BS/2,sy-BS/2,BS,BS);c.fillStyle=rgbS(SW);c.fillRect(cx-BS/2+5,sy-BS/2+5,BS-10,BS-10);
        c.setLineDash([3,4]);c.strokeStyle='rgba(240,230,200,.5)';c.lineWidth=.6;c.strokeRect(cx-BS/2+1.5,sy-BS/2+1.5,BS-3,BS-3);c.setLineDash([])});
      const inner=BS-14;
      if(s2<.14){ // pocket park
        add(sy-199,null,()=>{c.fillStyle=rgbS(P.park);c.fillRect(cx-inner/2,sy-inner/2,inner,inner);c.strokeStyle=rgbS(SW,.9);c.lineWidth=2;c.beginPath();c.moveTo(cx-inner/2,sy);c.lineTo(cx+inner/2,sy);c.stroke()});
        for(let i=0;i<4;i++){const tx=cx+(i%2?8:-8),ty=sy+(i>1?8:-8),r=5+h2(i,gx)*2;addS(tx,ty,r*.8,()=>shTree(c,tx,ty,r,sd+i),()=>pTree(c,tx,ty,r,P.park,sd+i*.1))}continue}
      if(s2<.24){ // parking lot
        add(sy-199,null,()=>{c.fillStyle=rgbS(ASP,1.15);c.fillRect(cx-inner/2,sy-inner/2,inner,inner);c.strokeStyle='rgba(240,240,230,.6)';c.lineWidth=.5;
          for(let q=-inner/2+4;q<inner/2;q+=5){c.beginPath();c.moveTo(cx+q,sy-inner/2);c.lineTo(cx+q,sy-inner/2+9);c.moveTo(cx+q,sy+inner/2);c.lineTo(cx+q,sy+inner/2-9);c.stroke()}
          for(let i=0;i<6;i++){if(h2(i,gx*5+gy)<.4)continue;const qx=cx-inner/2+2.5+i*5,top2=i%2;c.fillStyle=['#c8402e','#2c5a8e','#e8e4dc','#d8b030','#30343a'][(i+gx)%5];c.fillRect(qx,top2?sy+inner/2-8.5:sy-inner/2+1,3.4,7);c.fillStyle='rgba(30,40,50,.6)';c.fillRect(qx+.4,(top2?sy+inner/2-8.5:sy-inner/2+1)+2,2.6,2)}});continue}
      const col=hx(P.roofs[Math.floor(sd*4)%4]),hgt=6+sd*14;mark(cx,sy,inner*.7);
      if(pal==='abyss'&&sd<.45){const r=inner*.48;add(sy,()=>{c.beginPath();c.arc(cx+6,sy+7,r,0,7);c.fill()},()=>pDome(c,cx,sy,r,[150,140,190]));continue}
      if(s2>.82){const w1=inner,d1=inner*.45,w2=inner*.45,d2=inner;add(sy,()=>{shBox(c,cx,sy-inner/2+d1/2,w1,d1,0,hgt);shBox(c,cx-inner/2+w2/2,sy,w2,d2,0,hgt)},()=>{pBlock(c,cx-inner/2+w2/2,sy,w2,d2,col,sd*.5,0);pBlock(c,cx,sy-inner/2+d1/2,w1,d1,col,sd,0)});continue}
      const w=inner-sd*6,d=inner-h2(gx,gy)*6;
      add(sy,()=>shBox(c,cx,sy,w,d,0,hgt),()=>{pBlock(c,cx,sy,w,d,col,sd,pal!=='day');
        if(sd>.82){c.strokeStyle='rgba(250,250,240,.8)';c.lineWidth=1;c.beginPath();c.arc(cx,sy,7,0,7);c.stroke();c.fillStyle='rgba(250,250,240,.85)';c.font='bold 8px sans-serif';c.textAlign='center';c.textBaseline='middle';c.fillText('H',cx,sy+.5)}
        if(pal!=='day'||sd>.7)pVines(c,cx-w*.3,sy+d*.2,7+sd*6,sd)})}
  }else if(th==='river'||th==='desert'||th==='medieval'||th==='islands')grid(34,5,(gx,gy,x,wy,sy,h)=>{if(T(x,sy)!==8||h>.8||nearRoad(x,wy,22))return;
    const sd=h2(gx+3,gy+1),rot=(sd-.5)*.9,col=hx(P.roofs[Math.floor(sd*4)%4]);
    if(th==='islands'){addS(x,sy,9,()=>{c.beginPath();c.arc(x+4,sy+5,8,0,7);c.fill()},()=>pHut(c,x,sy,15,15,0,[196,160,96],1));return}
    if(th==='desert'&&pal==='gold'){if(sd<.45)addS(x,sy,10,()=>{c.beginPath();c.arc(x+5,sy+6,9,0,7);c.fill()},()=>pDome(c,x,sy,9,[196,196,190]));
      else addS(x,sy,11,()=>shBox(c,x,sy,18,13,rot*.3,6),()=>pBlock(c,x,sy,18,13,[200,190,170],sd,0));return}
    const w=19+sd*7,d=13+sd*4,hcol=pal==='medieval'?(sd<.65?[200,164,88]:[176,92,64]):pal==='red'||pal==='autumn'?[150,96,58]:col,D=DIRT[th]||DIRT.river;
    add(sy-150,null,()=>{c.fillStyle=rgbS(D,1,.55);c.beginPath();c.ellipse(x,sy+2,w*.85,d*.95,rot,0,7);c.fill();
      if(sd>.45){c.save();c.translate(x,sy);c.rotate(rot);c.strokeStyle='#6a4a2a';c.lineWidth=.8;c.setLineDash([2.2,1.4]);c.strokeRect(-w*.8,-d*.95,w*1.6,d*1.9);c.setLineDash([]);c.restore()}});
    addS(x,sy,Math.max(w,d)*.62,()=>shBox(c,x,sy,w,d,rot,7),()=>{pHut(c,x,sy,w,d,rot,hcol);if(sd<.3){c.fillStyle='#d8b050';c.strokeStyle=INK;c.lineWidth=.5;for(const q of[0,1]){c.beginPath();c.arc(x+w*.7+q*4,sy+d*.5,1.8,0,7);c.fill();c.stroke()}}})});
  // trees, rocks, plants
  const taken=(x,sy)=>{const cx=Math.floor(x/OC),cy=Math.floor(sy/OC);return cx>=0&&cx<ow&&cy>=0&&cy<oh&&occ[cy*ow+cx]};
  const plant=(step,salt,fn)=>grid(step,salt,(gx,gy,x,wy,sy,h)=>{if(nearRoad(x,wy,12)||taken(x,sy))return;const t=T(x,sy);if(t===255)return;fn(t,gx,gy,x,wy,sy,h)});
  if(th==='medieval'){
    grid(175,21,(gx,gy,x,wy,sy,h)=>{if(h>.65||taken(x,sy))return;const sd=h2(gx+4,gy+8),R=32+sd*12;
      for(const[a,b]of[[0,0],[-R,0],[R,0],[0,-R],[0,R]]){const t=T(x+a,sy+b);if(t<=2||t===255)return}if(nearRoad(x,wy,R*1.25+12))return;
      addS(x,sy,R*1.25,()=>{c.beginPath();c.rect(x-R+7,sy-R+9,R*2,R*2);c.fill()},()=>pCastle(c,x,sy,R,sd,sd>.72))});
    grid(70,23,(gx,gy,x,wy,sy,h)=>{if(h>.16||T(x,sy)!==3||nearRoad(x,wy,20)||taken(x,sy))return;addS(x,sy,6,()=>{c.beginPath();c.arc(x+3,sy+4,6,0,7);c.fill()},()=>pWindmill(c,x,sy,h2(gx,gy)))});
    grid(15,25,(gx,gy,x,wy,sy,h)=>{if(T(x,sy)!==3||nearRoad(x,wy,14)||taken(x,sy))return;const f=medField(x+S.x,wy+S.y),fi=Math.floor(f.h*7);if(f.bd<7)return;
      if((fi===0||fi===1||fi===4)&&h<.16)add(sy,()=>{c.beginPath();c.arc(x+2,sy+2.5,3,0,7);c.fill()},()=>pHay(c,x,sy,2.6));
      else if(fi>=5&&h<.1){const n=2+Math.floor(h2(gx,gy+3)*4);for(let i=0;i<n;i++){const sx=x+(h2(i,gx)-.5)*14,sy2=sy+(h2(i,gy)-.5)*10,an=h2(gx+i,gy)*6.28;add(sy-98,null,()=>pSheep(c,sx,sy2,an))}}});
  }
  if(th==='jungle'){
    grid(160,41,(gx,gy,x,wy,sy,h)=>{const sd=h2(gx+2,gy+6),R=22+sd*8;if(T(x,sy)!==8||T(x-R,sy)===9||T(x+R,sy)===9)return;
      addS(x,sy,R*1.3,()=>{c.beginPath();c.rect(x-R+6,sy-R+7,R*2,R*2);c.fill()},()=>pTemple(c,x,sy,R,sd))});
    const cols=P.treeCols;
    plant(14,43,(t,gx,gy,x,wy,sy,h)=>{const sd=h2(gx+5,gy+1);
      if(t===8&&h<.22)addS(x,sy,3.5,null,()=>pColumn(c,x,sy,2.6+sd*1.4,sd>.5));
      else if(t===9){const r=8+sd*5,col=cols[Math.floor(h2(gx,gy*3)*cols.length)];addS(x,sy,r*.7,()=>shTree(c,x,sy,r,sd),()=>pJTree(c,x,sy,r,col,sd,h<.05?(sd<.5?'#ff7ab0':'#ffd040'):null))}
      else if(t===3&&h<.1)addS(x,sy,4,()=>shTree(c,x,sy,4,sd),()=>pTree(c,x,sy,4,[70,120,50],sd))});
  }
  if(th==='citadel'){
    const P0=48;
    for(let gy=Math.floor((bot+S.y)/P0)-1;gy<=Math.floor((top+S.y)/P0)+1;gy++)for(let gx=Math.floor(S.x/P0)-1;gx<=Math.floor((S.x+W)/P0)+1;gx++){
      const x=(gx+.5)*P0-S.x,wy=(gy+.5)*P0-S.y,sy=top-wy;if(sy<-40||sy>CH+40||x<-30||x>W+30)continue;
      const h=h2(gx*7+3,gy*11+5),sd=h2(gx+13,gy+29),t=T(clamp(x,0,W-1),sy);if(nearRoad(x,wy,30)||t<=2)continue;
      if(t===8){if(sd<.4)addS(x,sy,16,()=>{c.beginPath();c.arc(x+7,sy+9,15,0,7);c.fill()},()=>pTowerSF(c,x,sy,15,sd));
        else if(sd<.62)addS(x,sy,15,()=>{c.beginPath();c.arc(x+6,sy+7,15,0,7);c.fill()},()=>pDome(c,x,sy,15,[104,94,134]));
        else addS(x,sy,18,()=>shBox(c,x,sy,34,30,0,10),()=>{pBlock(c,x,sy,34,30,[96,88,118],sd,0);pVentSF(c,x-6,sy+4,12,8)})}
      else if(h<.05)add(sy-99,null,()=>pHexPad(c,x,sy,13));
      else if(h<.15)add(sy-99,null,()=>pVentSF(c,x,sy,14,9));
      else if(h<.42){const v=h<.28,col=sd<.5?'255,60,170':'80,220,255';add(sy-120,null,()=>{c.save();c.globalCompositeOperation='lighter';c.lineCap='round';
        const x0=v?x-24:x-24,y0=v?sy-24:sy-24,x1=v?x-24:x+24,y1=v?sy+24:sy-24;c.strokeStyle=`rgba(${col},.35)`;c.lineWidth=3.2;c.beginPath();c.moveTo(x0,y0);c.lineTo(x1,y1);c.stroke();
        c.strokeStyle=`rgba(${col},.9)`;c.lineWidth=.9;c.stroke();c.restore()})}
      else if(h<.5)add(sy-120,null,()=>{c.save();c.beginPath();c.rect(x-24,sy+18,48,5);c.clip();c.fillStyle='#1c1a22';c.fillRect(x-24,sy+18,48,5);c.fillStyle='#e8b830';for(let q=-30;q<30;q+=8){c.beginPath();c.moveTo(x+q,sy+23);c.lineTo(x+q+4,sy+18);c.lineTo(x+q+8,sy+18);c.lineTo(x+q+4,sy+23);c.fill()}c.restore()})}
  }
  if(th!=='jungle'&&th!=='citadel')plant(9,7,(t,gx,gy,x,wy,sy,h)=>{const sd=h2(gx+11,gy+5),r=(th==='islands'?7:6)+sd*4;
    if(t===9){if(h>.92)return;
      if(th==='mountain')addS(x,sy,r*.75,()=>shPine(c,x,sy,r*.9),()=>pPine(c,x,sy,r*.9,P.forest,sd,pal==='ice'));
      else if(th==='desert'||(th==='islands'&&sd<.5))addS(x,sy,r*.4,()=>shPalm(c,x,sy,r),()=>pPalm(c,x,sy,r,P.oasis||P.jungle,sd));
      else addS(x,sy,r*.8,()=>shTree(c,x,sy,r,sd),()=>pTree(c,x,sy,r,th==='islands'?P.jungle:tcol(x,wy),sd))}});
  plant(17,9,(t,gx,gy,x,wy,sy,h)=>{const sd=h2(gx+2,gy+9);
    if(t===3||t===2){
      if(th==='river'||th==='city'||th==='medieval'){if(h<.07)addS(x,sy,6,()=>shTree(c,x,sy,7,sd),()=>pTree(c,x,sy,6+sd*3,th==='city'?P.park:tcol(x,wy),sd));else if(h<.12)addS(x,sy,3,()=>shTree(c,x,sy,3.5,sd),()=>pTree(c,x,sy,3.5,tint(P.grass2||P.park,.8),sd));
        else if(h<.14)addS(x,sy,3,()=>shRock(c,x,sy,3,sd),()=>pRock(c,x,sy,3,[150,146,138],sd));
        else if(h<.18&&P.flowers){const fc=['#f2d050','#f6f0e0','#d86a48'][Math.floor(sd*3)];add(sy-99,null,()=>{c.fillStyle=fc;for(let i=0;i<7;i++){c.beginPath();c.arc(x+(h2(i,gx)-.5)*10,sy+(h2(i,gy)-.5)*8,.8,0,7);c.fill()}})}}
      else if(th==='mountain'){if(h<.08)addS(x,sy,5,()=>shPine(c,x,sy,6),()=>pPine(c,x,sy,6,P.forest,sd,snow&&pal==='ice'));else if(h<.12)addS(x,sy,4.5,()=>shRock(c,x,sy,4,sd),()=>pRock(c,x,sy,4,rockCol,sd))}
      else if(th==='desert'){if(h<.025)addS(x,sy,3,()=>{c.beginPath();c.ellipse(x+3,sy+4,3,5,0,0,7);c.fill()},()=>pCactus(c,x,sy,5));else if(h<.05)addS(x,sy,4.5,()=>shRock(c,x,sy,4,sd),()=>pRock(c,x,sy,3+sd*3,rockCol,sd));
        else if(h<.065)add(sy,()=>shTree(c,x,sy,3,sd),()=>pTree(c,x,sy,3,[120,120,60],sd));else if(h<.072)add(sy-99,null,()=>pCrater(c,x,sy,6+sd*5))}
      else if(th==='islands'){if(h<.06)addS(x,sy,3,()=>shPalm(c,x,sy,7),()=>pPalm(c,x,sy,7,P.jungle,sd));else if(h<.09)addS(x,sy,4.5,()=>shRock(c,x,sy,4,sd),()=>pRock(c,x,sy,4,rockCol,sd))}}
    else if(t===6||t===7){if(h<(th==='desert'?.06:.12))addS(x,sy,6,()=>shRock(c,x,sy,5,sd),()=>pRock(c,x,sy,4+sd*4,t===7?[230,236,240]:rockCol,sd));
      else if(th==='mountain'&&t===6&&h<.2)addS(x,sy,5,()=>shPine(c,x,sy,6),()=>pPine(c,x,sy,6,P.forest,sd,pal==='ice'))}
    else if(t===1&&h<.05&&th!=='city')addS(x,sy,3,()=>shRock(c,x,sy,3,sd),()=>{pRock(c,x,sy,3+sd*2,[140,140,136],sd);c.strokeStyle='rgba(240,250,250,.6)';c.lineWidth=.8;c.beginPath();c.arc(x,sy,6,0,7);c.stroke()})});
  // big set pieces: wrecks and craters from the war
  if(th==='desert'||th==='river'||th==='mountain')grid(110,13,(gx,gy,x,wy,sy,h)=>{const t=T(x,sy);if(t!==3||nearRoad(x,wy,30)||h>.16)return;const sd=h2(gx,gy+3);
    if(h<.06&&th==='desert')addS(x,sy,16,null,()=>pWreck(c,x,sy,14+sd*8,sd*6,sd));else add(sy-99,null,()=>pCrater(c,x,sy,6+sd*6))});
  if(th==='ocean'){const storm=pal==='storm';
    grid(storm?17:24,63,(gx,gy,x,wy,sy,h)=>{if(T(x,sy)!==0||h>(storm?.8:.6))return;const a=-.25+(h2(gx,gy+1)-.5)*.3,L=5+h*(storm?14:9);add(sy-160,null,()=>{c.save();c.translate(x,sy);c.rotate(a);
      c.strokeStyle=`rgba(255,255,255,${storm?.45:.36})`;c.lineWidth=1;c.beginPath();c.moveTo(-L,1);c.quadraticCurveTo(0,-2.2,L,1);c.stroke();
      if(h<.35){c.fillStyle='rgba(255,255,255,.5)';c.beginPath();c.ellipse(L*.3,-.6,L*.35,1,0,0,7);c.fill()}
      c.strokeStyle='rgba(0,20,40,.22)';c.lineWidth=1.4;c.beginPath();c.moveTo(-L,3);c.quadraticCurveTo(0,.6,L,3);c.stroke();c.restore()})});
    plant(9,65,(t,gx,gy,x,wy,sy,h)=>{const sd=h2(gx+3,gy+7);if(t===9&&h<.8)addS(x,sy,3,()=>shPalm(c,x,sy,7),()=>pPalm(c,x,sy,6+sd*3,P.jungle,sd));else if(t===1&&h<.25&&!storm)add(sy-140,null,()=>pCoral(c,x,sy,6,sd));else if(t===2&&h<.05)addS(x,sy,3,()=>shRock(c,x,sy,3,sd),()=>pRock(c,x,sy,3,[150,140,120],sd))});
  }
  // ---- landmarks per world ----
  if(th==='desert'){
    grid(190,51,(gx,gy,x,wy,sy,h)=>{if(h>.5)return;const sd=h2(gx+3,gy+7),R=26+sd*16;for(const[a,b]of[[0,0],[-R,-R],[R,R],[-R,R],[R,-R]]){const t=T(x+a,sy+b);if(t!==3||t===255)return}
      addS(x,sy,R*1.2,null,()=>pPyramid(c,x,sy,R,sd));if(sd<.6){const ox=x+R*1.6,oy=sy+R*.4;if(T(ox,oy)===3&&!taken(ox,oy))addS(ox,oy,10,null,()=>pPyramid(c,ox,oy,R*.45,sd+.3))}});
    grid(60,53,(gx,gy,x,wy,sy,h)=>{if(h>.12||T(x,sy)!==3||taken(x,sy))return;addS(x,sy,5,null,()=>pObelisk(c,x,sy,h))});
  }
  if(th==='mountain'){
    grid(26,55,(gx,gy,x,wy,sy,h)=>{if(h>.35||T(x,sy)>1)return;add(sy-140,null,()=>pIceCrack(c,x,sy,30,h))});
    grid(150,57,(gx,gy,x,wy,sy,h)=>{if(h>.45)return;for(const[a,b]of[[0,0],[-18,0],[18,0],[0,-18],[0,18]])if(T(x+a,sy+b)!==7&&T(x+a,sy+b)!==3)return;if(taken(x,sy))return;addS(x,sy,18,null,()=>pOutpost(c,x,sy,h2(gx,gy)))});
  }
  if(th==='islands'){
    grid(16,59,(gx,gy,x,wy,sy,h)=>{if(h>.3||T(x,sy)!==1)return;add(sy-140,null,()=>pCoral(c,x,sy,7,h2(gx,gy)))});
    grid(120,61,(gx,gy,x,wy,sy,h)=>{if(h>.4)return;for(const[a,b]of[[0,0],[0,-24],[0,24],[-12,0],[12,0]])if(T(x+a,sy+b)!==0)return;add(sy-90,null,()=>pSailboat(c,x,sy,(h2(gx,gy)-.5)*1.2))});
  }
  // ---- themed set pieces ----
  if(th==='alien'){
    plant(11,31,(t,gx,gy,x,wy,sy,h)=>{const sd=h2(gx+2,gy+5);
      if(t===9&&h<.75)addS(x,sy,5,()=>{c.beginPath();c.arc(x+4,sy+5,6+sd*3,0,7);c.fill()},()=>pShroom(c,x,sy,5+sd*4,sd));
      else if(t===6&&h<.22)addS(x,sy,5,()=>{c.beginPath();c.arc(x+5,sy+6,6,0,7);c.fill()},()=>pCrystal(c,x,sy,7+sd*6,sd));
      else if(t===3&&h<.03)addS(x,sy,4,()=>{c.beginPath();c.arc(x+4,sy+5,5,0,7);c.fill()},()=>pCrystal(c,x,sy,5+sd*3,sd));
      else if(t===8&&h<.5)addS(x,sy,8,()=>{c.beginPath();c.ellipse(x+5,sy+6,9,7,0,0,7);c.fill()},()=>pPod(c,x,sy,7+sd*4,sd));
      else if(t<=1&&h<.08)add(sy-99,null,()=>{c.strokeStyle='rgba(230,255,220,.55)';c.lineWidth=.7;for(let i=0;i<3;i++){c.beginPath();c.arc(x+(h2(i,gx)-.5)*8,sy+(h2(i,gy)-.5)*8,1+h2(i,3)*2,0,7);c.stroke()}})});
  }
  if(th==='moon'){
    plant(16,33,(t,gx,gy,x,wy,sy,h)=>{const sd=h2(gx+3,gy+1);if(t===3&&h<.06)addS(x,sy,3+sd*3,()=>shRock(c,x,sy,3+sd*3,sd),()=>pRock(c,x,sy,3+sd*3,[170,168,166],sd))});
    grid(40,35,(gx,gy,x,wy,sy,h)=>{if(T(x,sy)!==8||nearRoad(x,wy,20))return;const sd=h2(gx+6,gy+2),rot=Math.floor(sd*4)*Math.PI/2;
      if(sd<.3)addS(x,sy,11,()=>{c.beginPath();c.arc(x+5,sy+6,10,0,7);c.fill()},()=>pDome(c,x,sy,10,[214,218,224]));
      else if(sd<.55)addS(x,sy,12,()=>shBox(c,x,sy,24,10,rot,5),()=>pModule(c,x,sy,24,10,rot));
      else if(sd<.78)addS(x,sy,12,()=>shBox(c,x,sy,22,14,rot,2),()=>pSolar(c,x,sy,22,14,rot));
      else add(sy-99,null,()=>pPad(c,x,sy,13))});
    grid(120,37,(gx,gy,x,wy,sy,h)=>{if(h>.35)return;add(sy-150,null,()=>{const a=h2(gx,gy)*6.28,cs=Math.cos(a),sn=Math.sin(a);c.strokeStyle='rgba(60,60,66,.35)';c.lineWidth=1;
      for(const o of[-2.5,2.5]){c.beginPath();c.moveTo(x-cs*60-sn*o,sy-sn*60+cs*o);c.quadraticCurveTo(x+sn*20-sn*o,sy-cs*20+cs*o,x+cs*60-sn*o,sy+sn*60+cs*o);c.stroke()}})});
  }
  if(th==='volcano'){
    plant(13,39,(t,gx,gy,x,wy,sy,h)=>{const sd=h2(gx+5,gy+3);
      if(t===3&&h<.05)addS(x,sy,4,()=>{c.beginPath();c.arc(x+4,sy+5,5,0,7);c.fill()},()=>pDeadTree(c,x,sy,6+sd*4,sd));
      else if((t===3||t===6)&&h<.1)addS(x,sy,4+sd*3,()=>shRock(c,x,sy,4+sd*3,sd),()=>{pRock(c,x,sy,4+sd*3,[52,46,52],sd);c.fillStyle='rgba(200,220,255,.35)';c.beginPath();c.ellipse(x-1.5,sy-1.8,1.6,.8,-.6,0,7);c.fill()});
      else if(t===3&&h<.112)add(sy-99,null,()=>pVent(c,x,sy,5+sd*3));
      else if(t===3&&h<.165)add(sy-130,null,()=>{c.save();c.globalCompositeOperation='lighter';c.lineCap='round';let px=x,py=sy,a=sd*6.28;c.beginPath();c.moveTo(px,py);for(let i=0;i<5;i++){a+=(h2(i,gx*9+gy)-.5)*1.6;px+=Math.cos(a)*5;py+=Math.sin(a)*5;c.lineTo(px,py)}c.strokeStyle='rgba(255,90,20,.35)';c.lineWidth=2.6;c.stroke();c.strokeStyle='rgba(255,200,80,.8)';c.lineWidth=.8;c.stroke();c.restore()});
      else if(t===8&&h<.6)addS(x,sy,10,()=>shBox(c,x,sy,18,14,0,8),()=>pForge(c,x,sy,18,14,sd))});
    // lava glows
    j.glow=[];{const st=13;for(let gy=Math.floor((bot-18)/st);gy<=Math.ceil((top+18)/st);gy++)for(let gx=0;gx<=W/st;gx++){const x=(gx+h2(gx,gy*7+1))*st,wy=(gy+h2(gx*3,gy+5))*st,sy=top-wy;if(sy<-18||sy>CH+18)continue;if(T(x,sy)<=1)j.glow.push([x,sy])}}
  }
  objs.sort((a,b)=>a[0]-b[0]);
  const flat=objs.filter(o=>!o[1]),solid=objs.filter(o=>o[1]);
  let n=0;for(const o of flat){o[2]();if((++n&15)===0)yield}
  yield;if(RL)paintRail(c,top,th);yield;if(RD)paintRoad(c,top,th);yield;
  c.fillStyle=SHC;n=0;for(const o of solid){if(o[1])o[1]();if((++n&31)===0)yield}
  n=0;for(const o of solid){o[2]();if((++n&15)===0)yield}
  j.pal=pal;
  // warm light and a soft vignette of atmosphere
}
function finishProps(j){const c=j.c,pal=j.pal,gr=GRADE[pal]||GRADE.spring;
  if(gr.warm){c.globalCompositeOperation='soft-light';c.fillStyle=`rgba(255,214,150,${gr.warm})`;c.fillRect(0,0,W,CH)}
  if(gr.cool){c.globalCompositeOperation='soft-light';c.fillStyle=`rgba(120,170,255,${gr.cool})`;c.fillRect(0,0,W,CH)}
  if(gr.tint){c.globalCompositeOperation='soft-light';c.fillStyle=gr.tint;c.fillRect(0,0,W,CH)}
  if(gr.desat){c.globalCompositeOperation='saturation';c.globalAlpha=gr.desat;c.fillStyle='#808080';c.fillRect(0,0,W,CH);c.globalAlpha=1}
  if(gr.dark){c.globalCompositeOperation='multiply';c.fillStyle=`rgba(0,0,0,${gr.dark})`;c.fillRect(0,0,W,CH)}
  c.globalCompositeOperation='source-over';
  if(gr.mist){const col=MIST[pal]||MIST.spring;c.globalAlpha=gr.mist;c.fillStyle=`rgb(${col[0]},${col[1]},${col[2]})`;c.fillRect(0,0,W,CH);c.globalAlpha=1}
  // molten rock glows through the veil
  if(j.glow&&j.glow.length){c.save();c.globalCompositeOperation='lighter';const gs=glowSpr('rgba(255,120,30,.5)');for(const[x,sy]of j.glow)c.drawImage(gs,x-16,sy-16,32,32);c.restore()}
}

// ---------- low-poly decor ----------
const rgba=(a,al)=>`rgba(${a[0]|0},${a[1]|0},${a[2]|0},${al})`;
const rgb=a=>`rgb(${a[0]|0},${a[1]|0},${a[2]|0})`;
const tint=(a,k)=>[a[0]*k,a[1]*k,a[2]*k];
function shade(hex,k){const n=parseInt(hex.slice(1),16);const r=clamp(((n>>16)&255)*k,0,255),g=clamp(((n>>8)&255)*k,0,255),b=clamp((n&255)*k,0,255);return `rgb(${r|0},${g|0},${b|0})`}
function crr(c,x,y,w,h,r){c.beginPath();c.moveTo(x+r,y);c.arcTo(x+w,y,x+w,y+h,r);c.arcTo(x+w,y+h,x,y+h,r);c.arcTo(x,y+h,x,y,r);c.arcTo(x,y,x+w,y,r);c.closePath()}
function poly(c,pts){c.beginPath();c.moveTo(pts[0][0],pts[0][1]);for(let i=1;i<pts.length;i++)c.lineTo(pts[i][0],pts[i][1]);c.closePath()}

const hx=s=>{const n=parseInt(s.slice(1),16);return[(n>>16)&255,(n>>8)&255,n&255]};
let job=null;
// setters for state written by other modules
function set_SR(v){return SR=v}
function set_THM(v){return THM=v}
function set_job(v){return job=v}
function set_pjob(v){return pjob=v}

export { DIRT, GP, GRADE, GRAIN, GS, HS, INK, LX, LY, LZ, PALS, PP, S, SEGC, SHADE, SHC, SR, TB, TFN, THM, TS, WORLD, blobsOf, canalX, chunks, crr, cvs, decorEntry, fbm, finishProps, grainPattern, h2, hx, inSegs, job, lavaX, medField, mixA, mulberry, newPJ, newSeed, oB, oG, oH, oR, oT, pBlock, pCactus, pCastle, pColumn, pCoral, pCrater, pCrystal, pDeadTree, pDome, pField, pForge, pHay, pHexPad, pHut, pIceCrack, pJTree, pModule, pObelisk, pOutpost, pPad, pPalm, pPine, pPod, pPyramid, pRock, pSailboat, pSheep, pShroom, pSolar, pTemple, pTowerSF, pTree, pTuft, pVent, pVentSF, pVines, pWindmill, pWreck, paintGround, paintGround2, paintProps, paintRail, paintRailRun, paintRoad, paintRoadRun, pjob, poly, pumpChunks, railOn, railX, rgb, rgbS, rgba, ridged, riverW, riverX, roadOn, roadX, rockPts, sample, setA, set_SR, set_THM, set_job, set_pjob, shBox, shPalm, shPine, shRock, shTree, shade, ss, stageSegs, stepPJ, tAlien, tCitadel, tCity, tDesert, tIsland, tJungle, tMedieval, tMoon, tMount, tOcean, tRiver, tVolcano, themeEntry, tint, typeAt, vn, warmChunks, worldOf };
