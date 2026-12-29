// Aurora Squadron — Audio procedurale: colonna sonora composta (temi, arrangiamenti, banda sintetica) ed effetti sonori.
import { G, state } from './state.js';

const AU={ctx:null,master:null,music:null,sfx:null,on:true,step:0,next:0,mode:'menu',noise:null};
try{AU.on=localStorage.getItem('vr_audio')!=='off'}catch(e){}
function audioInit(){
  if(AU.ctx){if(AU.ctx.state==='suspended'&&state!=='pause')AU.ctx.resume();return}
  const AC=window.AudioContext||window.webkitAudioContext;if(!AC)return;
  try{
    const c=new AC();AU.ctx=c;
    AU.master=c.createGain();AU.master.gain.value=AU.on?.6:0;
    const comp=c.createDynamicsCompressor();comp.threshold.value=-14;comp.ratio.value=4;AU.master.connect(comp);comp.connect(c.destination);
    AU.music=c.createGain();AU.music.gain.value=.6;AU.music.connect(AU.master);
    AU.sfx=c.createGain();AU.sfx.gain.value=.7;AU.sfx.connect(AU.master);
    const b=c.createBuffer(1,c.sampleRate*.5,c.sampleRate),d=b.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;AU.noise=b;
    AU.next=c.currentTime+.05;setInterval(sched,25);
  }catch(e){AU.ctx=null}
}
document.addEventListener('pointerdown',audioInit);document.addEventListener('keydown',audioInit);
function setAudio(on){AU.on=on;try{localStorage.setItem('vr_audio',on?'on':'off')}catch(e){}
  if(AU.master)AU.master.gain.setTargetAtTime(on?.6:0,AU.ctx.currentTime,.05)}
const mf=n=>440*Math.pow(2,(n-69)/12);
function osc(n,t,dur,type,vol,dest,slideTo,detune){
  const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type=type;o.frequency.setValueAtTime(mf(n),t);if(detune)o.detune.value=detune;
  if(slideTo)o.frequency.exponentialRampToValueAtTime(mf(slideTo),t+dur);
  g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(vol,t+.008);g.gain.exponentialRampToValueAtTime(.0005,t+dur);
  o.connect(g);g.connect(dest||AU.music);o.start(t);o.stop(t+dur+.03);
}
function nz(t,dur,vol,freq,dest,type){
  const c=AU.ctx,s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();s.buffer=AU.noise;f.type=type||'highpass';f.frequency.value=freq;
  g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(.0005,t+dur);s.connect(f);f.connect(g);g.connect(dest||AU.music);s.start(t);s.stop(t+dur+.03);
}
function kick(t,v=.8){const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.frequency.setValueAtTime(160,t);o.frequency.exponentialRampToValueAtTime(45,t+.12);
  g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(.001,t+.18);o.connect(g);g.connect(AU.music);o.start(t);o.stop(t+.2);nz(t,.015,v*.25,2500)}
function snare(t,v=.28){nz(t,.14,v,1800,null,'bandpass');osc(50,t,.08,'triangle',v*.5)}
function hat(t,v=.07){nz(t,.03,v,8000)}
function bass(n,t,dur,vol){const c=AU.ctx,o=c.createOscillator(),f=c.createBiquadFilter(),g=c.createGain();o.type='sawtooth';o.frequency.value=mf(n);
  f.type='lowpass';f.frequency.setValueAtTime(1400,t);f.frequency.exponentialRampToValueAtTime(380,t+dur);f.Q.value=5;
  g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(vol,t+.01);g.gain.exponentialRampToValueAtTime(.0005,t+dur);
  o.connect(f);f.connect(g);g.connect(AU.music);o.start(t);o.stop(t+dur+.03);osc(n-12,t,dur,'sine',vol*.8)}
function lead(n,t,dur,vol,dbl){osc(n,t,dur,'square',vol);osc(n+12,t,dur,'triangle',vol*.6,null,null,6);if(dbl)osc(n-12,t,dur,'square',vol*.5,null,null,-5)}
// ---- composed soundtrack: hand-written themes, arranged in sections, played on a small rock/synth band ----
// Each theme: chords per bar for parts A and B, and melodies written as "note:length" in 16th notes (R = rest).
const THEMES={
  sky:{tempo:138,A:'Am F C G Am F G E',B:'F G Am Am F G E E',
    a:'E5:2 A5:2 B5:2 C6:4 B5:2 A5:2 E5:2|F5:4 A5:2 C6:2 B5:4 A5:4|G5:2 E5:2 G5:2 C6:4 D6:2 E6:4|D6:6 C6:2 B5:4 G5:4|E5:2 A5:2 B5:2 C6:4 B5:2 C6:2 D6:2|E6:4 D6:2 C6:2 A5:4 F5:4|G5:2 B5:2 D6:4 C6:2 B5:2 G5:4|G#5:4 B5:4 E6:8',
    b:'A5:4 C6:4 F6:4 E6:4|D6:4 B5:2 G5:2 D6:4 E6:4|C6:6 B5:2 A5:4 E5:4|A5:2 B5:2 C6:2 D6:2 E6:8|F6:4 E6:4 C6:4 A5:4|B5:4 D6:4 G6:4 F6:4|E6:4 D6:2 C6:2 B5:4 G#5:4|E6:8 B5:4 G#5:4'},
  dune:{tempo:144,A:'Dm Dm Bb A Dm Dm Gm A',B:'Bb C Dm Dm Bb C A A',
    a:'D5:2 F5:2 A5:4 G5:2 F5:2 E5:2 F5:2|D5:2 A4:2 D5:2 F5:2 A5:6 Bb5:2|A5:2 G5:2 F5:4 G5:2 F5:2 D5:4|E5:4 C#5:4 E5:2 G5:2 A5:4|D6:4 C#6:2 D6:2 A5:4 F5:4|G5:2 F5:2 E5:2 F5:2 D5:8|Bb5:4 A5:2 G5:2 D6:4 Bb5:4|A5:4 G5:2 F5:2 E5:2 C#5:2 A4:4',
    b:'F5:4 Bb5:4 D6:4 C6:4|C6:4 G5:4 E5:4 G5:4|A5:2 D6:2 F6:4 E6:2 D6:2 C#6:2 D6:2|A5:8 F5:4 A5:4|Bb5:4 D6:4 F6:4 D6:4|E6:4 C6:4 G5:4 C6:4|C#6:4 E6:4 A6:4 G6:4|F6:2 E6:2 D6:2 C#6:2 E6:8'},
  peak:{tempo:150,A:'Em Em C D Em Em C B',B:'C D Bm Em C D B B',
    a:'B4:2 E5:2 G5:2 B5:2 A5:2 G5:2 F#5:2 G5:2|E5:4 B4:4 E5:2 F#5:2 G5:4|E5:2 G5:2 C6:4 B5:2 A5:2 G5:4|F#5:4 A5:4 D6:6 C6:2|B5:4 E6:4 D6:2 B5:2 G5:4|A5:2 G5:2 F#5:2 G5:2 E5:8|G5:2 A5:2 B5:2 C6:2 E6:4 C6:4|D#6:4 B5:4 F#5:4 D#5:4',
    b:'E6:4 G6:4 E6:2 D6:2 C6:4|D6:4 F#6:4 A6:8|F#6:4 D6:4 B5:4 D6:4|E6:12 B5:4|C6:4 E6:4 G6:4 E6:4|F#6:4 E6:2 D6:2 A5:4 D6:4|D#6:4 F#6:4 B6:8|A6:2 F#6:2 D#6:2 B5:2 F#5:8'},
  surf:{tempo:132,A:'Am D Am D F G Am Am',B:'F G Em Am Dm G C E',
    a:'A5:2 R:2 A5:2 G5:2 A5:2 C6:2 R:2 D6:2|E6:4 D6:2 C6:2 A5:4 F#5:4|A5:2 R:2 A5:2 G5:2 A5:2 C6:2 E6:2 D6:2|F#6:4 E6:4 D6:4 R:4|C6:2 A5:2 C6:2 F6:4 E6:2 C6:4|D6:2 B5:2 D6:2 G6:4 F6:2 D6:4|E6:4 C6:4 A5:4 C6:4|B5:2 C6:2 D6:2 E6:2 A6:8',
    b:'A5:4 C6:4 F6:6 E6:2|D6:4 B5:4 G5:8|G5:2 B5:2 E6:4 D6:2 B5:2 G5:4|A5:6 C6:2 E6:8|F6:4 E6:2 D6:2 A5:4 D6:4|B5:4 D6:4 G6:4 F6:4|E6:4 G6:4 C7:6 B6:2|G#6:4 E6:4 B5:4 G#5:4'},
  abyss:{tempo:152,A:'Cm Ab Bb G Cm Ab Fm G',B:'Ab Bb Cm Cm Ab Bb G G',
    a:'C5:2 Eb5:2 G5:4 C6:4 Bb5:2 G5:2|Ab5:4 G5:2 F5:2 Eb5:4 C5:4|D5:2 F5:2 Bb5:4 Ab5:2 G5:2 F5:4|G5:4 B5:4 D6:4 F6:4|Eb6:4 D6:2 C6:2 G5:4 C6:4|C6:2 Bb5:2 Ab5:4 Eb5:4 Ab5:4|F5:2 Ab5:2 C6:4 F6:4 Eb6:4|D6:4 B5:4 G5:8',
    b:'Eb6:4 C6:4 Ab5:4 C6:4|D6:4 F6:4 Bb6:8|G6:4 Eb6:4 C6:4 Eb6:4|D6:2 C6:2 Bb5:2 G5:2 C6:8|Ab6:4 G6:4 Eb6:4 C6:4|F6:4 D6:4 Bb5:4 D6:4|B5:4 D6:4 G6:4 F6:4|D6:2 B5:2 G5:2 F5:2 D5:8'},
  boss:{tempo:168,A:'Em Em F Em Em Em D B',B:'C D Em Em C D B B',
    a:'E5:2 E5:2 G5:2 E5:2 A5:2 E5:2 B5:2 A5:2|G5:2 F#5:2 E5:2 D5:2 E5:8|F5:2 F5:2 A5:2 F5:2 C6:2 B5:2 A5:2 F5:2|G5:4 F#5:4 E5:4 B4:4|E6:4 D6:2 B5:2 E6:4 G6:4|F#6:2 E6:2 D6:2 B5:2 E6:8|F#6:4 D6:4 A5:4 D6:4|D#6:4 F#6:4 B6:8',
    b:'G6:4 E6:4 C6:4 E6:4|F#6:4 A6:4 D6:8|B6:4 G6:4 E6:4 G6:4|F#6:2 G6:2 F#6:2 E6:2 B5:8|C6:2 E6:2 G6:4 C7:4 B6:4|A6:4 F#6:4 D6:4 A5:4|B5:4 D#6:4 F#6:4 B6:4|A6:2 F#6:2 D#6:2 B5:2 F#5:8'}
};
THEMES.metro={tempo:130,A:'Bb Ab Bb Ab Eb F Bb F',B:'Eb F Gm Bb Eb F Bb Bb',
  a:'F5:2 Bb5:2 D6:2 F6:2 Eb6:2 D6:2 Bb5:4|C6:2 Eb6:2 Ab5:2 C6:2 Eb6:8|D6:4 F6:2 D6:2 Bb5:4 F5:4|Ab5:4 C6:4 Eb6:4 Ab6:4|G6:4 F6:2 Eb6:2 Bb5:4 G5:4|A5:4 C6:4 F6:8|D6:2 Eb6:2 F6:4 Bb6:4 F6:4|Eb6:2 D6:2 C6:2 A5:2 F5:8',
  b:'Bb5:4 Eb6:4 G6:4 F6:4|F6:4 C6:4 A5:8|G5:2 Bb5:2 D6:4 G6:4 F6:4|D6:12 Bb5:4|Eb6:4 G6:4 Bb6:4 G6:4|A6:4 F6:4 C6:8|D6:2 F6:2 Bb6:4 A6:4 F6:4|Bb6:8 F6:4 D6:4'};
THEMES.march={tempo:128,A:'Gm Gm Eb F Gm Gm Cm D',B:'Eb F Gm Gm Eb F D D',
  a:'G5:4 D5:2 G5:2 Bb5:4 A5:2 G5:2|F5:2 G5:2 A5:4 D5:8|Eb5:4 G5:4 Bb5:4 G5:4|F5:4 A5:2 C6:2 A5:8|G5:2 A5:2 Bb5:4 D6:4 C6:2 Bb5:2|A5:4 G5:4 D5:8|C5:2 Eb5:2 G5:4 C6:4 Bb5:4|A5:4 F#5:4 D5:8',
  b:'Bb5:4 G5:4 Eb6:4 D6:4|C6:4 A5:4 F6:8|D6:4 Bb5:2 A5:2 G5:4 D6:4|G6:12 D6:4|Eb6:4 D6:2 C6:2 Bb5:4 G5:4|A5:4 C6:4 F6:4 Eb6:4|D6:4 F#6:4 A6:8|A6:2 F#6:2 D6:2 A5:2 D6:8'};
THEMES.canyon={tempo:140,A:'Em Em F Em Am Em F E',B:'Am G F E Am G F E',
  a:'E5:6 B4:2 E5:4 G5:4|F#5:2 E5:2 D5:2 E5:2 B4:8|F5:4 A5:4 C6:6 B5:2|G5:4 F5:2 E5:2 E5:8|A5:4 C6:4 E6:4 D6:2 C6:2|B5:4 G5:4 E5:8|F5:2 G5:2 A5:2 C6:2 B5:4 A5:4|G#5:4 F5:4 E5:8',
  b:'E6:4 C6:4 A5:4 C6:4|D6:4 B5:4 G5:8|C6:4 A5:2 C6:2 F6:8|E6:4 D6:2 C6:2 B5:4 G#5:4|A5:2 B5:2 C6:2 E6:2 A6:8|G6:4 F6:2 E6:2 D6:8|C6:4 F6:4 E6:2 D6:2 C6:4|B5:4 G#5:4 E5:8'};
THEMES.glacier={tempo:136,A:'Dm C Bb C Dm C Bb A',B:'Bb C Dm Dm Bb C A A',
  a:'A5:2 D6:2 F6:2 E6:2 D6:4 A5:4|G5:2 C6:2 E6:2 D6:2 C6:4 G5:4|F5:2 Bb5:2 D6:2 C6:2 Bb5:4 F5:4|E5:4 G5:4 C6:8|D6:4 E6:2 F6:2 A6:4 F6:4|E6:4 D6:2 C6:2 G5:8|D6:4 C6:2 Bb5:2 F5:4 Bb5:4|A5:4 C#6:4 E6:8',
  b:'F6:4 D6:4 Bb5:4 D6:4|E6:4 G6:4 C6:8|A6:6 G6:2 F6:4 D6:4|E6:2 F6:2 E6:2 D6:2 A5:8|Bb5:4 D6:4 F6:4 Bb6:4|A6:4 G6:4 E6:8|C#6:4 E6:4 A6:4 G6:4|F6:2 E6:2 D6:2 C#6:2 A5:8'};
THEMES.tempest={tempo:156,A:'F#m D E F#m F#m D E C#',B:'D E C#m F#m D E C# C#',
  a:'F#5:2 A5:2 C#6:2 F#5:2 A5:2 C#6:2 E6:4|D6:4 C#6:2 B5:2 A5:8|B5:2 G#5:2 E5:2 G#5:2 B5:4 E6:4|C#6:8 A5:4 F#5:4|F#6:4 E6:2 C#6:2 A5:4 C#6:4|D6:4 F#6:4 A6:8|G#6:4 F#6:2 E6:2 B5:4 G#5:4|G#5:4 C#6:4 G#5:8',
  b:'A5:4 D6:4 F#6:4 D6:4|B5:4 E6:4 G#6:8|G#6:4 E6:4 C#6:4 E6:4|F#6:12 C#6:4|D6:2 E6:2 F#6:4 A6:4 F#6:4|G#6:4 E6:4 B5:8|C#6:4 G#5:4 C#6:4 G#6:4|G#6:2 E6:2 C#6:2 G#5:2 C#6:8'};
THEMES.neon={tempo:122,A:'Cm Ab Eb Bb Cm Ab Fm G',B:'Ab Bb Cm Cm Ab Bb G G',
  a:'G5:4 C6:4 Eb6:6 D6:2|C6:4 Ab5:4 Eb5:8|G5:4 Bb5:4 Eb6:4 G6:4|F6:6 D6:2 Bb5:8|Eb6:4 D6:2 C6:2 G5:4 C6:4|Ab5:4 C6:4 Eb6:4 C6:4|F6:4 Eb6:2 C6:2 Ab5:4 C6:4|B5:4 D6:4 G6:8',
  b:'Eb6:2 F6:2 G6:4 Ab6:4 G6:4|F6:4 D6:4 Bb5:8|G6:6 F6:2 Eb6:4 C6:4|D6:2 Eb6:2 D6:2 C6:2 G5:8|C6:4 Eb6:4 Ab6:4 G6:4|F6:4 Bb6:4 F6:8|G6:4 F6:2 D6:2 B5:4 D6:4|G6:2 F6:2 D6:2 B5:2 G5:8'};
THEMES.jungle={tempo:126,A:'Am G C Am Am G F E',B:'C G Am Am F G E E',
  a:'A5:3 C6:3 D6:2 E6:4 D6:2 C6:2|A5:2 G5:2 E5:4 G5:2 A5:6|C6:3 D6:3 E6:2 G6:4 E6:2 D6:2|E6:4 D6:2 C6:2 A5:8|A5:3 C6:3 D6:2 E6:2 G6:2 A6:4|G6:2 E6:2 D6:2 C6:2 D6:4 E6:4|G6:3 E6:3 D6:2 C6:4 A5:4|B5:4 D6:4 E6:8',
  b:'E6:2 E6:2 D6:2 E6:2 G6:4 E6:4|D6:2 C6:2 A5:4 C6:4 D6:4|E6:4 G6:2 A6:2 G6:4 E6:4|D6:2 E6:2 D6:2 C6:2 A5:8|C6:2 D6:2 E6:4 G6:4 A6:4|G6:2 A6:2 G6:2 E6:2 D6:8|E6:3 D6:3 C6:2 D6:4 B5:4|B5:4 G#5:4 E5:8'};
THEMES.boss2={tempo:170,A:'Dm Dm Bb C Dm Dm Gm A',B:'Bb C Dm Dm Bb C A A',
  a:'D5:2 D5:2 F5:2 D5:2 A5:2 D5:2 G5:2 F5:2|E5:2 F5:2 D5:4 A4:4 D5:4|Bb5:2 A5:2 G5:2 F5:2 D5:4 F5:4|C6:4 Bb5:2 A5:2 G5:4 E5:4|D6:2 D6:2 C6:2 D6:2 F6:4 D6:4|A5:2 C6:2 D6:4 F5:4 A5:4|G5:2 Bb5:2 D6:4 G6:4 F6:4|E6:4 C#6:4 A5:8',
  b:'F6:4 D6:4 Bb5:4 D6:4|E6:4 G6:4 C6:8|F6:2 E6:2 D6:2 C6:2 A5:4 D6:4|D6:12 A5:4|Bb5:2 D6:2 F6:4 Bb6:4 A6:4|G6:4 E6:4 C6:4 G6:4|A6:4 E6:4 C#6:4 E6:4|A6:2 G6:2 F6:2 E6:2 C#6:8'};

THEMES.hijaz={tempo:112,A:'D Eb D Cm D Eb Cm D',B:'Gm Gm Cm Cm Gm Eb D D',
  a:'D5:2 Eb5:2 F#5:4 G5:2 F#5:2 Eb5:2 D5:2|Eb5:4 G5:2 Bb5:2 A5:4 G5:4|A5:2 Bb5:2 A5:2 G5:2 F#5:2 G5:2 A5:4|G5:2 F#5:2 Eb5:2 F#5:2 D5:8|D6:4 C6:2 Bb5:2 A5:4 F#5:4|G5:2 A5:2 Bb5:4 A5:2 G5:2 Eb5:4|C6:4 Bb5:2 A5:2 G5:2 F#5:2 Eb5:4|F#5:4 Eb5:4 D5:8',
  b:'G5:4 Bb5:4 D6:6 C6:2|Bb5:2 A5:2 G5:4 F#5:4 G5:4|C6:4 Eb6:4 D6:2 C6:2 Bb5:4|A5:2 Bb5:2 A5:2 G5:2 F#5:8|G5:2 A5:2 Bb5:2 C6:2 D6:8|Eb6:4 D6:2 C6:2 Bb5:4 G5:4|A5:2 Bb5:2 A5:2 G5:2 F#5:2 Eb5:2 F#5:4|D5:4 F#5:4 A5:4 D6:4'};
THEMES.frost={tempo:92,A:'E C#m A B E G#m A B',B:'A B G#m C#m A B E E',
  a:'E6:2 G#6:2 B6:4 G#6:2 F#6:2 E6:4|C#6:2 E6:2 G#6:4 F#6:2 E6:2 C#6:4|A5:2 C#6:2 E6:4 F#6:2 E6:2 C#6:4|D#6:4 F#6:4 B5:8|E6:2 G#6:2 B6:2 C#7:2 B6:4 G#6:4|G#6:4 F#6:2 E6:2 D#6:4 B5:4|C#6:2 E6:2 A6:4 G#6:2 F#6:2 E6:4|F#6:4 D#6:4 B5:8',
  b:'A6:4 G#6:2 F#6:2 E6:4 C#6:4|B5:2 D#6:2 F#6:4 B6:8|G#6:4 F#6:2 E6:2 D#6:4 B5:4|C#6:6 D#6:2 E6:8|A6:2 B6:2 C#7:4 B6:2 A6:2 F#6:4|F#6:2 G#6:2 A6:4 D#6:4 F#6:4|E6:4 G#6:4 B6:4 E7:4|E7:8 B6:4 G#6:4'};
THEMES.joust={tempo:132,A:'Dm C Dm G Dm C Am Dm',B:'F C Dm Dm F C G Dm',
  a:'D5:2 E5:2 F5:2 G5:2 A5:4 D5:4|E5:2 G5:2 C6:4 B5:2 A5:2 G5:4|A5:2 F5:2 D5:4 F5:2 A5:2 D6:4|B5:4 G5:2 A5:2 B5:4 D6:4|A5:3 G5:1 F5:2 E5:2 D5:4 A5:4|G5:2 E5:2 C5:4 E5:2 G5:2 C6:4|A5:4 C6:2 B5:2 A5:2 G5:2 E5:4|F5:2 E5:2 D5:4 D5:8',
  b:'F5:2 A5:2 C6:4 C6:2 A5:2 F5:4|G5:2 E5:2 C6:4 B5:2 C6:2 G5:4|A5:4 D6:4 C6:2 B5:2 A5:4|F5:2 G5:2 A5:2 F5:2 D5:8|C6:3 A5:1 F5:4 A5:2 C6:2 F6:4|E6:2 D6:2 C6:4 G5:4 C6:4|B5:2 C6:2 D6:4 B5:2 A5:2 G5:4|A5:2 F5:2 E5:2 C5:2 D5:8'};
THEMES.calypso={tempo:124,A:'C F G C C F G C',B:'F G Em Am Dm G C C',
  a:'E5:3 G5:3 C6:2 E6:4 D6:2 C6:2|A5:3 C6:3 F6:2 E6:4 C6:4|B5:3 D6:3 G6:2 F6:2 E6:2 D6:4|E6:3 D6:3 C6:2 G5:8|E5:3 G5:3 C6:2 G6:4 E6:4|F6:3 E6:3 C6:2 A5:4 C6:4|D6:3 E6:3 F6:2 B5:4 D6:4|C6:4 G5:2 E5:2 C6:8',
  b:'C6:3 A5:3 F5:2 A5:2 C6:2 F6:4|D6:3 B5:3 G5:2 B5:2 D6:2 G6:4|E6:3 G6:3 E6:2 B5:8|C6:3 E6:3 A6:2 G6:2 E6:2 C6:4|F6:3 D6:3 A5:2 D6:2 F6:2 A6:4|G6:3 F6:3 D6:2 B5:4 D6:4|E6:2 D6:2 C6:2 D6:2 E6:2 G6:2 E6:4|C6:8 R:4 G5:4'};
THEMES.xeno={tempo:88,A:'Cm C+ Ab D+ Cm C+ F# G',B:'Ab Bb+ Cm C+ Ab F# G G',
  a:'C5:4 G5:8 Eb5:4|E5:4 G#5:8 C6:4|Eb6:8 C6:4 Ab5:4|F#5:4 D6:8 Bb5:4|C6:4 B5:4 G5:8|G#5:4 E6:8 C6:4|C#6:4 A#5:4 F#5:8|G5:4 B5:4 D6:8',
  b:'Ab5:8 C6:4 Eb6:4|D6:8 F#6:4 Bb5:4|G6:6 Eb6:2 C6:8|E6:8 G#5:8|C6:4 Eb6:4 Ab6:8|F#6:6 C#6:2 A#5:8|D6:4 B5:4 G5:4 F5:4|G5:16'};
THEMES.lunar={tempo:72,A:'F G F G Am G F C',B:'Dm G F C Dm G C C',
  a:'C6:8 A5:4 B5:4|D6:12 B5:4|C6:4 F6:8 E6:4|D6:16|E6:8 C6:4 A5:4|B5:4 D6:4 G6:8|F6:4 E6:4 C6:8|G5:16',
  b:'A5:4 D6:4 F6:8|G6:8 D6:4 B5:4|A6:12 F6:4|E6:8 G6:8|F6:4 E6:4 D6:8|B5:4 D6:4 G6:8|E6:8 C6:4 G5:4|C6:16'};
// Every stage has its own song AND its own band: theme, tempo, key, lead instrument, drum groove, bass line, guitar and colors.
const STAGE_MUSIC=[
  {k:'sky',    tempo:138,tr:0, lead:'saw',     dr:'rock',   bs:'eighth',gt:'power',arp:'up'},
  {k:'hijaz',  tempo:112,tr:0, lead:'oud',     dr:'darbuka',bs:'drone', gt:'none', arp:'none',leadB:'ney'},
  {k:'frost',  tempo:92, tr:0, lead:'celesta', dr:'brush',  bs:'long',  gt:'none', arp:'glass',pad:'big'},
  {k:'joust',  tempo:132,tr:0, lead:'flute',   dr:'tabor',  bs:'drone', gt:'none', arp:'lute'},
  {k:'calypso',tempo:124,tr:0, lead:'steel',   dr:'soca',   bs:'walk',  gt:'skank',arp:'none'},
  {k:'xeno',   tempo:88, tr:0, lead:'theremin',dr:'space',  bs:'pulse', gt:'none', arp:'sixteen',pad:'big'},
  {k:'lunar',  tempo:72, tr:0, lead:'sinepad', dr:'none',   bs:'long',  gt:'none', arp:'slow',pad:'big'},
  {k:'canyon', tempo:176,tr:-3,lead:'shred',   dr:'metal',  bs:'eighth',gt:'chug', arp:'none'},
  {k:'surf',   tempo:150,tr:-2,lead:'brass',   dr:'drive',  bs:'gallop',gt:'power',arp:'none',pad:'big'},
  {k:'metro',  tempo:122,tr:0, lead:'square',  dr:'disco',  bs:'octave',gt:'skank',arp:'up'},
  {k:'abyss',  tempo:150,tr:-1,lead:'organ',   dr:'drive',  bs:'gallop',gt:'power',arp:'none',pad:'choir'}];
const BOSS_THEME=['boss','boss2','tempest'];
const NN={C:0,D:2,E:4,F:5,G:7,A:9,B:11};
function noteNum(s){if(s==='R')return 0;const m=s.match(/^([A-G])([#b]?)(\d)$/);return NN[m[1]]+(m[2]==='#'?1:m[2]==='b'?-1:0)+12*(+m[3]+1)}
function parseMel(str){return str.split('|').map(bar=>{const ev=[];let p=0;for(const tok of bar.trim().split(/\s+/)){const[n,l]=tok.split(':');ev.push([p,noteNum(n),+l]);p+=+l}return ev})}
function parseCh(str){return str.split(/\s+/).map(c=>{const m=c.match(/^([A-G])([#b]?)(m?)(\+?)/);const r=NN[m[1]]+(m[2]==='#'?1:m[2]==='b'?-1:0);return{r,minor:!!m[3],aug:!!m[4]}})}
const THEMEDATA={};
function theme(k){if(THEMEDATA[k])return THEMEDATA[k];const T=THEMES[k];return THEMEDATA[k]={tempo:T.tempo,chA:parseCh(T.A),chB:parseCh(T.B),a:parseMel(T.a),b:parseMel(T.b)}}
// arrangement: intro, verse, chorus, verse an octave up, chorus, breakdown
const ARR=[{p:'A',bars:2,sec:'intro',ld:0},{p:'A',bars:8,sec:'main',ld:1},{p:'B',bars:8,sec:'drive',ld:1,harm:1},{p:'A',bars:8,sec:'main',ld:1,up:1},{p:'B',bars:8,sec:'drive',ld:1,harm:1,up:1},{p:'A',bars:4,sec:'break',ld:0}];
const ARR_TOTAL=ARR.reduce((a,s)=>a+s.bars,0);
// ---- mixer: a few persistent buses with reverb and echo sends, so each note needs only one or two nodes ----
function fxInit(){
  const c=AU.ctx;if(AU.fx)return;
  const rv=c.createConvolver(),len=c.sampleRate*1.6,ib=c.createBuffer(2,len,c.sampleRate);
  for(let ch=0;ch<2;ch++){const d=ib.getChannelData(ch);for(let i=0;i<len;i++)d[i]=(Math.random()*2-1)*Math.pow(1-i/len,3)}
  rv.buffer=ib;const rg=c.createGain();rg.gain.value=.24;rv.connect(rg);rg.connect(AU.music);
  const dl=c.createDelay(1),fb=c.createGain(),df=c.createBiquadFilter(),dg=c.createGain();dl.delayTime.value=.33;fb.gain.value=.3;df.type='lowpass';df.frequency.value=2400;dg.gain.value=.22;
  dl.connect(df);df.connect(fb);fb.connect(dl);df.connect(dg);dg.connect(AU.music);
  const dist=c.createWaveShaper(),curve=new Float32Array(1024);for(let i=0;i<1024;i++){const x=i/512-1;curve[i]=Math.tanh(x*6)}dist.curve=curve;
  const gf=c.createBiquadFilter();gf.type='lowpass';gf.frequency.value=3200;const gg=c.createGain();gg.gain.value=.16;dist.connect(gf);gf.connect(gg);gg.connect(AU.music);
  const gs=c.createGain();gs.gain.value=.3;gg.connect(gs);gs.connect(rv);
  const bus=(pan,verb,echo)=>{const g=c.createGain();let o=g;if(pan&&c.createStereoPanner){const p=c.createStereoPanner();p.pan.value=pan;g.connect(p);o=p}o.connect(AU.music);
    if(verb){const s=c.createGain();s.gain.value=verb;o.connect(s);s.connect(rv)}if(echo){const s=c.createGain();s.gain.value=echo;o.connect(s);s.connect(dl)}return g};
  AU.fx={rv,dl,dist};AU.bus={dry:AU.music,lead:bus(-.08,.32,.3),lead2:bus(.18,.28,.2),pad:bus(0,.6,0),arp:bus(.28,.15,.42),bell:bus(-.1,.55,.4),perc:bus(.15,.2,0),drum:bus(0,.12,0)};
}
function voice(type,freq,t,dur,vol,{a=.005,rel=null,cut=0,cutEnd=0,q=1,det=0,vib=0,bus='dry'}={}){
  const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type=type;o.frequency.value=freq;if(det)o.detune.value=det;let node=o;
  if(vib){const l=c.createOscillator(),lg=c.createGain();l.frequency.value=5.6;lg.gain.setValueAtTime(0,t);lg.gain.linearRampToValueAtTime(freq*vib,t+Math.min(.25,dur*.6));l.connect(lg);lg.connect(o.frequency);l.start(t);l.stop(t+dur+.1)}
  if(cut){const f=c.createBiquadFilter();f.type='lowpass';f.Q.value=q;f.frequency.setValueAtTime(cut,t);if(cutEnd)f.frequency.exponentialRampToValueAtTime(cutEnd,t+dur);node.connect(f);node=f}
  const r=rel==null?Math.min(.12,dur*.4):rel;g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(vol,t+a);g.gain.setValueAtTime(vol,t+Math.max(a,dur-r));g.gain.linearRampToValueAtTime(0,t+dur);
  node.connect(g);g.connect(bus==='dist'?AU.fx.dist:(AU.bus&&AU.bus[bus])||AU.music);o.start(t);o.stop(t+dur+.05)}
// ---- drums ----
function mKick(t,v=1){const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.frequency.setValueAtTime(150,t);o.frequency.exponentialRampToValueAtTime(42,t+.11);
  g.gain.setValueAtTime(.95*v,t);g.gain.exponentialRampToValueAtTime(.001,t+.28);o.connect(g);g.connect(AU.music);o.start(t);o.stop(t+.3);nz(t,.012,.35*v,3000)}
function mSnare(t,v=1){nz(t,.18,.32*v,1600,AU.bus?AU.bus.drum:null,'bandpass');nz(t,.08,.16*v,6000);voice('triangle',190,t,.09,.22*v,{rel:.08})}
function mHat(t,open,v=1){nz(t,open?.22:.035,(open?.07:.06)*v,open?7000:9000)}
function mShaker(t,v=1){nz(t,.05,.035*v,5200,AU.bus?AU.bus.perc:null,'bandpass')}
function mTek(t,v=1){nz(t,.03,.16*v,3200,AU.bus?AU.bus.perc:null,'bandpass')}
function mClap(t,v=1){for(let i=0;i<3;i++)nz(t+i*.011,.05+(i===2?.08:0),.13*v,1400,AU.bus?AU.bus.drum:null,'bandpass')}
function mCrash(t){nz(t,1.4,.13,4500);nz(t,.5,.1,8000)}
function mTom(t,f,v=1){const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.frequency.setValueAtTime(f,t);o.frequency.exponentialRampToValueAtTime(f*.55,t+.2);g.gain.setValueAtTime(.45*v,t);g.gain.exponentialRampToValueAtTime(.001,t+.25);o.connect(g);g.connect(AU.bus?AU.bus.perc:AU.music);o.start(t);o.stop(t+.27)}
// ---- instruments ----
function mBass(n,t,dur,v=1){const f=mf(n);voice('sawtooth',f,t,dur,.16*v,{cut:900,cutEnd:220,q:6,rel:.03});voice('sine',f/2,t,dur,.2*v,{rel:.03})}
function mGuitar(n,t,dur,v=1,fifth=true){if(!AU.fx)return;voice('sawtooth',mf(n),t,dur,.32*v,{det:-9,rel:.04,bus:'dist'});if(fifth)voice('sawtooth',mf(n+7),t,dur,.3*v,{det:7,rel:.04,bus:'dist'})}
function mChord(tones,t,dur,v=1){for(const n of tones)voice('square',mf(n),t,dur,.018*v,{cut:2600,cutEnd:900,rel:.02,bus:'lead2'})}
function mLead(n,t,dur,v=1,harm=false,L='saw'){const f=mf(n);
  if(L==='square'){voice('square',f,t,dur,.05*v,{rel:.02,bus:'lead'});voice('square',f*2,t,dur*.7,.016*v,{det:5,bus:'lead2'})}
  else if(L==='bell'){voice('triangle',f,t,Math.max(dur,.35),.07*v,{a:.002,rel:Math.max(dur,.35)*.85,bus:'bell'});voice('sine',f*2,t,dur*.6,.03*v,{a:.002,rel:dur*.5,bus:'bell'});voice('sine',f*3.01,t,dur*.3,.012*v,{a:.002,rel:dur*.3,bus:'bell'})}
  else if(L==='brass'){voice('sawtooth',f,t,dur,.06*v,{a:.05,cut:900,cutEnd:3200,q:2,vib:.01,bus:'lead'});voice('sawtooth',f,t,dur,.04*v,{a:.06,det:9,cut:1100,cutEnd:2800,bus:'lead2'})}
  else if(L==='pluck'){voice('square',f,t,dur*.6,.06*v,{a:.002,rel:dur*.5,cut:4200,cutEnd:500,q:4,bus:'arp'});voice('triangle',f*2,t,dur*.4,.02*v,{a:.002,rel:dur*.35,bus:'lead'})}
  else if(L==='organ'){voice('sine',f,t,dur,.06*v,{a:.01,bus:'lead'});voice('square',f*2,t,dur,.012*v,{a:.01,cut:2400,bus:'lead2'});voice('sine',f*3,t,dur,.02*v,{a:.01,bus:'lead2'})}
  else if(L==='reed'){voice('square',f,t,dur,.05*v,{a:.02,cut:1700,q:5,vib:.016,bus:'lead'});voice('sawtooth',f*2,t,dur*.8,.012*v,{a:.03,cut:2600,bus:'lead2'})}
  else if(L==='oud'){const n2=dur>.3?Math.min(6,Math.floor(dur/.075)):1;for(let i=0;i<n2;i++){const d=n2>1?.08:Math.min(dur,.4);voice('sawtooth',f,t+i*.075,d,.06*v*(i?.6:1),{a:.002,rel:d*.85,cut:2600,cutEnd:500,q:3,bus:'lead'})}voice('triangle',f/2,t,Math.min(dur,.4),.03*v,{a:.002,bus:'lead2'})}
  else if(L==='ney'){voice('sine',f,t,dur,.08*v,{a:.07,vib:.014,bus:'lead'});voice('triangle',f*2,t,dur,.01*v,{a:.1,bus:'lead2'});nz(t,Math.min(dur,.2),.02*v,f*2,AU.bus?AU.bus.lead2:null,'bandpass')}
  else if(L==='flute'){voice('sine',f,t,dur,.075*v,{a:.025,vib:.008,bus:'lead'});voice('triangle',f*2,t,dur*.9,.012*v,{a:.03,bus:'lead2'});nz(t,.05,.025*v,f*3,AU.bus?AU.bus.lead2:null,'bandpass')}
  else if(L==='celesta'){const d=Math.max(dur,.6);voice('sine',f,t,d,.08*v,{a:.002,rel:d*.95,bus:'bell'});voice('sine',f*4,t,.25,.02*v,{a:.001,rel:.24,bus:'bell'});voice('sine',f*2,t,d*.6,.02*v,{a:.002,rel:d*.55,bus:'bell'})}
  else if(L==='steel'){const d=Math.min(Math.max(dur,.3),.7);voice('sine',f,t,d,.09*v,{a:.002,rel:d*.9,bus:'lead'});voice('sine',f*2.01,t,d*.7,.04*v,{a:.002,rel:d*.6,bus:'lead2'});voice('sine',f*3.97,t,d*.3,.015*v,{a:.001,rel:d*.28,bus:'bell'})}
  else if(L==='theremin'){const c=AU.ctx,o=c.createOscillator(),g=c.createGain(),l=c.createOscillator(),lg=c.createGain(),p=AU.lastLF||f;o.type='sine';o.frequency.setValueAtTime(p,t);o.frequency.exponentialRampToValueAtTime(f,t+.14);l.frequency.value=6.3;lg.gain.value=f*.025;l.connect(lg);lg.connect(o.frequency);
    g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(.11*v,t+.06);g.gain.setValueAtTime(.11*v,t+Math.max(.06,dur-.08));g.gain.linearRampToValueAtTime(0,t+dur);o.connect(g);g.connect(AU.bus?AU.bus.lead:AU.music);o.start(t);l.start(t);o.stop(t+dur+.05);l.stop(t+dur+.05);AU.lastLF=f;voice('triangle',f*2,t,dur,.01*v,{a:.1,vib:.02,bus:'lead2'})}
  else if(L==='sinepad'){voice('triangle',f,t,dur,.07*v,{a:Math.min(.35,dur*.3),rel:dur*.4,vib:.004,bus:'lead'});voice('sine',f*2,t,dur,.02*v,{a:Math.min(.5,dur*.4),rel:dur*.4,bus:'bell'})}
  else if(L==='shred'){if(AU.fx)voice('sawtooth',f,t,dur,.16*v,{det:-4,vib:dur>.25?.012:0,rel:.03,bus:'dist'});voice('square',f,t,dur,.02*v,{cut:3000,bus:'lead2'})}
  else if(L==='marimba'){const d=Math.min(dur,.45);voice('sine',f,t,d,.09*v,{a:.002,rel:d*.9,bus:'perc'});voice('sine',f*4,t,d*.3,.018*v,{a:.001,rel:d*.28,bus:'perc'});voice('triangle',f*2,t,d*.6,.02*v,{a:.002,rel:d*.55,bus:'bell'})}
  else{voice('sawtooth',f,t,dur,.06*v,{cut:5200,cutEnd:2200,det:-6,vib:.008,bus:'lead'});voice('square',f,t,dur,.035*v,{cut:4200,det:7,bus:'lead2'})}
  if(harm)voice('triangle',mf(n-4),t,dur,.04*v,{bus:'lead2'})}
function mPad(notes,t,dur,choir){for(const[i,n]of notes.entries()){if(choir){voice('triangle',mf(n),t,dur,.03,{a:.3,rel:.5,vib:.006,bus:'pad'})}else voice('sawtooth',mf(n),t,dur,.02,{a:.25,rel:.4,cut:1400,det:i%2?9:-9,bus:'pad'})}}
function mArp(n,t,dur,kind){if(kind==='glass')voice('sine',mf(n+12),t,dur,.03,{a:.002,rel:dur*.8,bus:'bell'});else if(kind==='lute'){voice('triangle',mf(n),t,dur,.05,{a:.002,rel:dur*.9,bus:'arp'});voice('sawtooth',mf(n),t,dur*.5,.014,{a:.002,rel:dur*.45,cut:3500,cutEnd:700,bus:'arp'})}else if(kind==='harp')voice('triangle',mf(n),t,dur*1.6,.035,{a:.002,rel:dur*1.4,bus:'arp'});else voice('square',mf(n),t,dur,.022,{cut:3000,cutEnd:900,rel:.02,bus:'arp'})}
// ---- sequencer ----
function chordTones(ch,base){const r=base+ch.r;return[r,r+(ch.minor?3:4),r+(ch.aug?8:7)]}
function drums(S,sec,b,st,t,hype,last){
  const dr=S.dr,fill=st>=12&&(b%4===3)&&sec!=='intro';
  if(b===0&&st===0&&sec!=='intro')mCrash(t);
  if(fill){if(dr==='tribal'||dr==='desert'||last||sec==='break')mTom(t,[220,180,140,110][st-12]);else mSnare(t,.55+(st-12)*.15);return}
  if(sec==='break'){if(st===0)mKick(t);if(st===8&&b%2)mKick(t,.7);if(st%4===2)mHat(t,1,.7);return}
  const dv=sec==='drive';
  switch(dr){
    case 'rock':if(st===0||st===7||st===10)mKick(t);if(st===4||st===12)mSnare(t);if(st%2===0)mHat(t,st===14);if(dv&&hype>.6&&st%2)mHat(t,0,.4);break;
    case 'drive':if(st%4===0||st===14&&hype>.5)mKick(t);if(st===4||st===12)mSnare(t);if(st%2===0)mHat(t,st%4===2);else if(hype>.6)mHat(t,0,.5);break;
    case 'half':if(st===0||st===10)mKick(t);if(st===8)mSnare(t);if(st%2===0)mHat(t,0,.7);if(dv&&st===6)mKick(t,.6);break;
    case 'march':if(st%8===0)mKick(t);if(st%2===0)mSnare(t,st%4===0?.75:.35);if(st===14||st===15)mSnare(t,.3);if(dv&&st===12)mCrash(t);break;
    case 'four':if(st%4===0)mKick(t);if(st===4||st===12)mClap(t,.8);if(st%4===2)mHat(t,1,.8);else if(st%2===1)mHat(t,0,.6);break;
    case 'desert':if(st===0||st===6||st===10)mKick(t);if(st===12)mSnare(t);if([3,7,11,13].includes(st))mTom(t,st===7?260:200,.7);if(st%2===1)mShaker(t,.8);break;
    case 'surf':if(st===0||st===8)mKick(t);if(st===4||st===12)mSnare(t);mHat(t,0,st%2?.45:.8);if(b%2===1&&st===14)mTom(t,180);break;
    case 'space':if(st===0)mKick(t,.8);if(st===8)mSnare(t,.45);if(st===4||st===12)mHat(t,1,.5);if(dv&&st===10)mKick(t,.5);break;
    case 'metal':if(dv?true:st%2===0)mKick(t,dv?.75:1);if(st===4||st===12)mSnare(t);if(st%4===0)mHat(t,1,.6);if(dv&&st===0&&b%2===0)mCrash(t);break;
    case 'tribal':if(st===0||st===8)mKick(t);if(st===0||st===6||st===10)mTom(t,110);if(st===3||st===8||st===13)mTom(t,160,.8);if(st===12||st===14)mTom(t,230,.7);mShaker(t,st%2?.5:.9);if(dv&&st===4)mClap(t,.6);break;
    case 'darbuka':if(st===0||st===6||st===10&&b%2===0)mTom(t,95,1.1);if(st===4||st===12||st===14)mTek(t,1);if(st===3||st===9||st===13||st===15)mTek(t,.45);if(st%2===0)mShaker(t,.5);if(dv&&st===8)mTom(t,95,.8);break;
    case 'brush':if(st%4===0)mShaker(t,.9);if(st===8)mTek(t,.35);if(dv&&st===0)mKick(t,.45);if(dv&&st%8===4)mHat(t,1,.25);break;
    case 'tabor':if(st===0||st===8)mTom(t,120,1);if(st===6||st===14)mTom(t,120,.6);if(st%4===2)mTek(t,.7);if(st===12)mTom(t,180,.8);if(st%2===1&&dv)mShaker(t,.5);break;
    case 'soca':if(st%4===0)mKick(t,.9);if(st===3||st===6||st===11||st===14)mTek(t,.9);if(st%2===0)mShaker(t,.8);if(st===4||st===12)mClap(t,.55);break;
    case 'none':if(dv&&st===0)mKick(t,.4);break;
    case 'disco':if(st%4===0)mKick(t);if(st===4||st===12){mSnare(t,.7);mClap(t,.6)}if(st%4===2)mHat(t,1,.9);else mHat(t,0,.5);break;
  }
}
function bandStep(T,S,s,t,sp,hype){
  const bar=Math.floor(s/16),st=s%16;let b=bar%ARR_TOTAL,si=0;while(b>=ARR[si].bars){b-=ARR[si].bars;si++}
  const A=ARR[si],sec=A.sec,chs=A.p==='A'?T.chA:T.chB,ch=chs[b%8],mel=(A.p==='A'?T.a:T.b)[b%8],last=b===A.bars-1,trans=S.trans||0;
  const root=24+ch.r+trans,rootB=root+(root<28?12:0)+12,tones=chordTones(ch,60+trans);
  drums(S,sec,b,st,t,hype,last);
  // bass
  const bs=sec==='break'?'long':S.bs;
  if(bs==='pulse'){if(st%4===0)mBass(rootB,t,sp*3.2,.9)}
  else if(bs==='eighth'){if(st%2===0)mBass(rootB+(st===6||st===14?12:0),t,sp*1.8)}
  else if(bs==='octave'){if(st%2===0)mBass(rootB+(st%4===2?12:0),t,sp*1.8)}
  else if(bs==='gallop'){if(st%4!==1)mBass(rootB+(st===12?7:0),t,sp*(st%4===0?1.8:.9))}
  else if(bs==='long'){if(st===0)mBass(rootB,t,sp*15,.9);else if(st===8&&sec!=='break')mBass(rootB+7,t,sp*7,.7)}
  else if(bs==='fifths'){if(st%4===0)mBass(rootB+(st%8===4?7:0),t,sp*3.4)}
  else if(bs==='drone'){if(st===0){voice('triangle',mf(rootB-12),t,sp*16,.16,{a:.08,rel:.3,bus:'pad'});voice('triangle',mf(rootB-5),t,sp*16,.09,{a:.1,rel:.3,bus:'pad'})}if(st===0||st===8)mBass(rootB,t,sp*2,.6)}
  else if(bs==='walk'){if(st%2===0)mBass(rootB+[0,4,7,9,12,9,7,4][st/2]-(ch.minor&&(st/2)%4===1?1:0),t,sp*1.7)}
  // guitar
  if(S.gt!=='none'&&hype>.25&&(sec==='main'||sec==='drive')){const gn=rootB+12;
    if(S.gt==='power'){if(A.p==='A'){if(st%2===0)mGuitar(gn,t,sp*(st%4===0?1.4:.8),st%4===0?1:.7)}else if([0,3,6,8,11,14].includes(st))mGuitar(gn,t,sp*(st===0?2.8:1.6))}
    else if(S.gt==='chug'){if(sec==='drive'||st%2===0)mGuitar(gn,t,sp*.85,st%4===0?1:.65,st%4===0)}
    else if(S.gt==='skank'){if(st%4===2)mChord(tones.map(x=>x+12),t,sp*.9,1.1)}}
  // pad and arpeggio
  const padOn=sec==='break'||S.pad==='big'||S.pad==='choir';
  if(padOn&&st===0)mPad(tones,t,sp*16,S.pad==='choir');
  const arp=S.arp;
  if(arp==='up'&&st%2===0){const seq=[0,1,2,1,0,2,1,2];mArp(tones[seq[(st/2)%8]]+12,t,sp*1.6,'up')}
  else if(arp==='sixteen'){mArp(tones[st%3]+(st%6<3?12:24),t,sp*.9,'up')}
  else if(arp==='glass'&&st%2===0){mArp(tones[(st/2)%3]+12+(st>=8?12:0),t,sp*2.5,'glass')}
  else if(arp==='harp'&&st%2===0){const seq=[0,1,2,3,2,1,0,1];const n=seq[(st/2)%8];mArp(tones[n%3]+(n===3?12:0)+12,t,sp*1.6,'harp')}
  else if(arp==='lute'&&st%2===0){const seq=[0,2,1,2,0,2,1,2];mArp(tones[seq[(st/2)%8]]-(seq[(st/2)%8]?0:12)+12,t,sp*2.2,'lute')}
  else if(arp==='slow'&&st%4===0){mArp(tones[(st/4)%3]+24,t,sp*6,'glass')}
  // melody
  if(A.ld){for(const[p,n,len]of mel)if(p===st&&n)mLead(n+trans+(A.up&&b>=4?12:0)-12,t,sp*len*.95,1,A.harm&&hype>.4,A.p==='B'&&S.leadB?S.leadB:S.lead)}
}
// ---- short cues (alarm, victory fanfare) ----
const SONGS={
  warn:{bars:2,roots:[38,37],chords:[[62,65,69],[61,65,68]]},
  victory:{bars:4,roots:[48,41,43,48],chords:[[72,76,79],[65,69,72],[67,71,74],[72,76,79]],
    lead:[72,76,79,84,0,79,84,0, 81,0,77,0,81,84,0,0, 83,0,79,0,74,77,79,83, 84,0,0,0,79,0,84,0]}
};
function songFor(m){const n=G?G.level:1,st=STAGE_MUSIC[(n-1)%STAGE_MUSIC.length];
  if(m==='menu')return{k:'surf',trans:-5,tempo:118,lead:'saw',dr:'rock',bs:'eighth',gt:'none',arp:'up'};
  if(m==='boss'){const k=BOSS_THEME[(n-1)%BOSS_THEME.length];return Object.assign({},st,{k,tempo:THEMES[k].tempo+n,trans:st.tr,dr:(n%2?'metal':'drive'),gt:st.gt==='skank'||st.gt==='none'?'power':st.gt,bs:'gallop',arp:'none'})}
  return Object.assign({},st,{trans:st.tr})}
function tempoOf(m,I){if(m==='warn')return 124;if(m==='victory')return 120;const S=AU.song;if(!S)return 120;return m==='run'?S.tempo-10+18*Math.min(1,G?G.D:0):S.tempo}
function setMusic(m){if(AU.mode!==m){AU.mode=m;AU.step=0;AU.song=null;if(AU.ctx)AU.next=Math.max(AU.next,AU.ctx.currentTime+.04)}}
function sched(){
  const c=AU.ctx;if(!c)return;
  if(AU.next<c.currentTime-.2)AU.next=c.currentTime+.02;
  while(AU.next<c.currentTime+.12){
    const m=AU.mode,I=G?G.I:0;
    if(m==='menu'||m==='run'||m==='boss'){const id=m+':'+(m==='menu'?0:G?G.level:1);if(!AU.song||AU.song.id!==id){AU.song=Object.assign(songFor(m),{id});AU.step=0}}
    const sp=60/tempoOf(m,I)/4;
    if(AU.on&&m!=='silent'&&state!=='pause'){try{playStep(m,AU.step,AU.next,sp,I)}catch(e){}}
    AU.next+=sp;AU.step++;
  }
}
function playStep(m,s,t,sp,I){
  fxInit();
  if(m==='menu'||m==='run'||m==='boss'){const S=AU.song;if(S)bandStep(theme(S.k),S,s,t,sp,m==='boss'?1:m==='menu'?.5:.3+.7*Math.min(1,I||0));return}
  const S=SONGS[m];if(!S)return;const bar=Math.floor(s/16)%S.bars,st=s%16;
  if(m==='warn'){if(st===0||st===3||st===8||st===11)mKick(t);if(st%4===0)mBass(S.roots[bar]+12,t,sp*3.5);if(st%2===0)voice('square',mf(S.chords[bar][(st/2)%3]+12),t,sp*1.5,.035);return}
  if(s===0)mCrash(t);if(st%8===0)mKick(t);if(st===4||st===12)mSnare(t);if(st%2===0)mHat(t,0);
  if(st%2===0)mBass(S.roots[bar]+((st/2)%2?12:0),t,sp*1.7);if(st===0)mPad(S.chords[bar],t,sp*16);
  if(st%2===0){const n=S.lead[bar*8+st/2];if(n)mLead(n,t,sp*1.9)}
}
const sfxOk=()=>AU.ctx&&AU.on;
const SFX={
  shot(){if(!sfxOk())return;osc(88+Math.random()*3,AU.ctx.currentTime,.05,'square',.014,AU.sfx,76)},
  // three explosion voices that take turns, each slightly detuned, so chains of blasts never sound identical
  boom(big=1){if(!sfxOk())return;const t=AU.ctx.currentTime,v=Math.min(1.4,big),j=Math.random()*4-2;AU.bi=((AU.bi||0)+1+(Math.random()<.25?1:0))%3;
    if(AU.bi===0){nz(t,.28+.25*big,.45*v,700+j*60,AU.sfx,'lowpass');osc(45+j,t,.25*big,'sine',.35,AU.sfx,30)}
    else if(AU.bi===1){nz(t,.09,.4*v,2200+j*200,AU.sfx,'bandpass');nz(t+.02,.35+.2*big,.32*v,420,AU.sfx,'lowpass');osc(58+j,t,.18*big+.05,'square',.08,AU.sfx,34);osc(40,t,.3*big,'sine',.3,AU.sfx,28)}
    else{osc(52+j,t,.4*big+.1,'sine',.42,AU.sfx,26);nz(t,.5+.3*big,.3*v,300,AU.sfx,'lowpass');for(let i=0;i<3;i++)nz(t+.04+i*.05+Math.random()*.04,.04,.18*v,3500,AU.sfx)}},
  pick(){if(!sfxOk())return;const t=AU.ctx.currentTime;[72,76,79,84].forEach((n,i)=>osc(n,t+i*.06,.12,'square',.06,AU.sfx))},
  down(){if(!sfxOk())return;const t=AU.ctx.currentTime;[79,74,70].forEach((n,i)=>osc(n,t+i*.07,.12,'triangle',.07,AU.sfx))},
  hurt(){if(!sfxOk())return;const t=AU.ctx.currentTime;osc(64,t,.45,'sawtooth',.13,AU.sfx,40);nz(t,.3,.3,500,AU.sfx,'lowpass')},
  hit(){if(!sfxOk())return;osc(60+Math.random()*4,AU.ctx.currentTime,.05,'square',.03,AU.sfx,48)},
  warn(){if(!sfxOk())return;const t=AU.ctx.currentTime;for(let i=0;i<6;i++)osc(i%2?75:80,t+i*.32,.3,'square',.06,AU.sfx)},
  squad(){if(!sfxOk())return;const t=AU.ctx.currentTime;[79,84,88].forEach((n,i)=>osc(n,t+i*.08,.18,'square',.06,AU.sfx))},
  bomb(){if(!sfxOk())return;const t=AU.ctx.currentTime;nz(t,1.2,.7,400,AU.sfx,'lowpass');osc(40,t,1,'sine',.5,AU.sfx,25);osc(70,t,.5,'sawtooth',.12,AU.sfx,30)},
  launch(){if(!sfxOk())return;const t=AU.ctx.currentTime;for(let i=0;i<5;i++)nz(t+i*.1,.2,.18,1200,AU.sfx,'bandpass')},
  coin(){if(!sfxOk())return;const t=AU.ctx.currentTime;AU.ci=((AU.ci||0)+1)%4;const n=[88,91,93,96][AU.ci];osc(n,t,.07,'square',.035,AU.sfx);osc(n+7,t+.05,.09,'square',.03,AU.sfx)},
  combo(){if(!sfxOk())return;const t=AU.ctx.currentTime;[84,88,91,96].forEach((n,i)=>osc(n,t+i*.04,.09,'square',.045,AU.sfx))},
  over(){if(!sfxOk())return;const t=AU.ctx.currentTime;[67,64,60,55].forEach((n,i)=>osc(n,t+i*.22,.35,'triangle',.12,AU.sfx))}
};

export { ARR, ARR_TOTAL, AU, BOSS_THEME, NN, SFX, SONGS, STAGE_MUSIC, THEMEDATA, THEMES, audioInit, bandStep, bass, chordTones, drums, fxInit, hat, kick, lead, mArp, mBass, mChord, mClap, mCrash, mGuitar, mHat, mKick, mLead, mPad, mShaker, mSnare, mTek, mTom, mf, noteNum, nz, osc, parseCh, parseMel, playStep, sched, setAudio, setMusic, sfxOk, snare, songFor, tempoOf, theme, voice };
