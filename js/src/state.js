// Aurora Squadron — Stato della partita (G) e azzeramento.
import { BOOST_TIME, H, SHIELD_TIME, W } from './core.js';
import { THM, WORLD, chunks, job, newSeed, pjob, set_THM, set_job, set_pjob, warmChunks } from './terrain.js';
import { CLOUDS } from './sprites2d.js';
import { CHOICE, PILOTS, STAGES, levelLen, stageCfg } from './campaign.js';
import { newDirector } from './director.js';

let G=null,state='menu',keys={},touch=null,last=0;
function reset(noWarm){
  newSeed(1);chunks.clear();set_job(null);set_pjob(null);set_THM([{from:-1e9,th:STAGES[0].th,pal:STAGES[0].pal}]);
  const pk=CHOICE.pilot,PL=PILOTS[pk];
  G={pilotKey:pk,PL,pops:[],combo:0,comboT:0,mult:1,bestCombo:0,multFlash:0,maxLives:PL.armor+2,bombMax:pk==='marco'?4:3,magnet:pk==='vega'?150:70,shieldTime:SHIELD_TIME*(pk==='kofi'?1.5:1),boostTime:BOOST_TIME*(pk==='zyx'?1.4:1),
    scroll:0,t:0,kills:0,score:0,lives:PL.armor,inv:2,shield:0,base:1,boost:0,boostT:0,bombs:pk==='marco'?3:2,msl:pk==='kofi'?4:3,tutT:0,coins:[],coinN:0,cd:.15,cdGoal:.25,cdT:6,seen:{},newT:[],ntT:0,bombT:0,flashT:0,fade:1,fadeDir:-1,supCd:10,medCd:0,supChk:1,trains:{},dm:newDirector(),trainCd:6,mslQ:0,mslT:0,missiles:[],
    level:1,phase:'run',lvlStart:0,lvlLen:levelLen(1),I:0,D:stageCfg(1).dMin,speed:stageCfg(1).spMin,brief:'',briefT:0,phaseT:0,boss:null,bossDrop:6,overT:0,
    p:{x:W/2,y:H-120,tx:null,ty:null,bank:0,look:0,blink:0,blinkT:3},
    pb:[],eb:[],air:[],gr:[],items:[],parts:[],decals:[],clouds:[],forms:{},formId:0,
    fire:0,muzzle:0,puff:0,sForm:2,sJet:5,sDart:8,sHeli:8,sF:10,sB:20,sG:2.5,sC:0,
    banner:'',bannerSub:'',bannerT:0,msg:'',msgT:0,shake:0,hitstop:0,hurtT:0};
  if((WORLD[STAGES[0].th]||{}).clouds)for(let i=0;i<3;i++)G.clouds.push(newCloud(Math.random()*H));
  if(!noWarm)warmChunks();
}
function newCloud(y){return{x:-60+Math.random()*(W-60),y:y??-150,v:1.35+Math.random()*.4,i:Math.floor(Math.random()*CLOUDS.length),s:.8+Math.random()*.7,a:.45+Math.random()*.25}}
const gunLevel=()=>Math.min(6,G.base+G.boost);
// setters for state written by other modules
function set_last(v){return last=v}
function set_state(v){return state=v}
function set_touch(v){return touch=v}

export { G, gunLevel, keys, last, newCloud, reset, set_last, set_state, set_touch, state, touch };
