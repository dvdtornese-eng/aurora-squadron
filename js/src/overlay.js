// Aurora Squadron — Schermate sovrapposte (menu, pausa, fine) e classifica del portale.
import { PUBLIC, clamp, fmtInt, fmtKm, lerp, localBest, ov } from './core.js';
import { AU, SFX } from './audio.js';
import { CHOICE, NSTAGES, PILOTS, PILOT_KEYS, STAGES } from './campaign.js';
import { G, state } from './state.js';
import { TEST, retryStage, set_TEST, start, toMenu, togglePause } from './flow.js';
import { ROSTER, rosterSprite } from './spawn.js';
import { MS, drawPortrait, msStart, msStop } from './hangar.js';

const LB={db:null,user:null,uid:null,rows:[],my:null,trophies:[],ready:false,failed:false,lastRun:null,lastStatus:''};
const BOARD=`<section class="board"><h2><span>Top pilots</span><span>score · km</span></h2><ol class="lb" id="lb"></ol><p class="lbnote" id="lbnote"></p></section>`;
function statBars(v){return v.map((n,i)=>`<div class="sb"><span>${['Speed','Fire rate','Firepower','Armor'][i]}</span><i>${'<b></b>'.repeat(n)}${'<b class="off"></b>'.repeat(5-n)}</i></div>`).join('')}
function setSel(i){
  MS.sel=(i+PILOT_KEYS.length)%PILOT_KEYS.length;MS.greet=1.8;MS.slide=1;MS.hold=0;CHOICE.pilot=PILOT_KEYS[MS.sel];
  const P=PILOTS[CHOICE.pilot],q=s=>ov.querySelector(s);if(!q('#pname'))return;
  q('#pname').textContent=P.name;q('#ptag').textContent=P.tag;q('#pbio').textContent=P.bio;q('#pperk').textContent=P.perk;
  q('#plane').textContent=P.plane;q('#prole').textContent=P.role;q('#pbars').innerHTML=statBars(P.stats);
  ov.querySelectorAll('.dots i').forEach((d,j)=>d.classList.toggle('on',j===MS.sel));
  ov.style.setProperty('--acc',P.accent);
  if(AU.ctx)SFX.pick();
}
function showOverlay(kind){
  ov.hidden=false;ov.scrollTop=0;ov.classList.remove('sel');ov.classList.remove('home');
  if(kind!=='pilot'){msStop();ov.onpointerdown=ov.onpointermove=ov.onpointerup=ov.onpointercancel=null}
  if(kind==='menu'){
    ov.classList.add('home');
    ov.innerHTML=`${PUBLIC?'':'<a class="home-link" href="/dashboard">← tornil</a>'}<svg class="emblem" viewBox="0 0 120 72" aria-hidden="true"><defs><linearGradient id="emg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe2a0"/><stop offset="1" stop-color="#e08a1e"/></linearGradient></defs> <path d="M60 10 L72 34 L60 30 L48 34 Z" fill="url(#emg)"/><path d="M8 26 C30 26 44 30 54 40 L50 46 C38 38 24 34 8 34 Z M112 26 C90 26 76 30 66 40 L70 46 C82 38 96 34 112 34 Z" fill="url(#emg)"/> <path d="M16 38 C32 38 42 42 50 50 L48 54 C38 48 28 45 16 45 Z M104 38 C88 38 78 42 70 50 L72 54 C82 48 92 45 104 45 Z" fill="#c8741a"/> <circle cx="60" cy="48" r="13" fill="#1b2433" stroke="url(#emg)" stroke-width="3"/><path d="M60 39 L62.6 45.4 L69.5 45.6 L64.1 49.8 L66 56.4 L60 52.6 L54 56.4 L55.9 49.8 L50.5 45.6 L57.4 45.4 Z" fill="#ffd27a"/></svg><p class="eyebrow">Year 2047 · Earth’s last line</p><h1>AURORA SQUADRON</h1>
      <p class="story"><b>Baron Abyss</b> has unleashed his war machines: eleven monstrous fortresses, one over every region on Earth. Only Aurora Squadron is left.</p>
      <div class="chips"><span>11 STAGES</span><span>11 BOSSES</span><span>4 PILOTS</span><span>16 ENEMY TYPES</span></div>
      <section id="tornil-account" aria-live="polite" style="max-width:520px;margin:14px auto;padding:12px 16px;border:1px solid rgba(255,211,122,.24);border-radius:10px;background:rgba(8,15,24,.72);text-align:left">
        <b id="tornil-account-title" style="display:block;color:#ffd27a;font:600 11px 'Chakra Petch',sans-serif;letter-spacing:.12em">TORNIL ACCOUNT</b>
        <span id="tornil-account-copy" style="display:block;margin-top:5px;color:#d7e0e8;font-size:12px">Checking your Tornil session…</span>
        <a id="tornil-account-link" href="/dashboard" style="display:inline-block;margin-top:8px;color:#ffd27a;font-size:11px;font-weight:700;text-decoration:none">OPEN TORNIL ACCOUNT ↗</a>
      </section>
      <section id="career-panel" aria-live="polite" style="max-width:520px;margin:12px auto;padding:14px 16px;border:1px solid rgba(126,190,224,.22);border-radius:10px;background:rgba(8,15,24,.66);text-align:left">
        <div style="display:flex;justify-content:space-between;align-items:center;gap:12px"><b style="color:#9edbff;font:600 11px 'Chakra Petch',sans-serif;letter-spacing:.12em">FLIGHT CAREER</b><span id="career-rank" style="color:#ffd27a;font-size:10px;letter-spacing:.1em">ROOKIE</span></div>
        <p id="career-summary" style="margin:8px 0 10px;color:#d7e0e8;font-size:12px">Your flight history will appear here after your first mission.</p>
        <div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:7px">
          <div style="padding:8px;background:rgba(255,255,255,.045);border-radius:7px"><small style="display:block;color:#91a4b7;font-size:9px">MISSIONS</small><b id="career-runs" style="color:#fff;font-size:17px">—</b></div>
          <div style="padding:8px;background:rgba(255,255,255,.045);border-radius:7px"><small style="display:block;color:#91a4b7;font-size:9px">BEST SCORE</small><b id="career-score" style="color:#fff;font-size:17px">—</b></div>
          <div style="padding:8px;background:rgba(255,255,255,.045);border-radius:7px"><small style="display:block;color:#91a4b7;font-size:9px">BEST STAGE</small><b id="career-stage" style="color:#fff;font-size:17px">—</b></div>
        </div>
        <p id="career-honors" style="margin:10px 0 0;color:#a9c5d8;font-size:10px;line-height:1.6">Commendations unlock as you fly.</p>
      </section>
      <div class="crew">${PILOT_KEYS.map(k=>`<button data-k="${k}" style="--c:${PILOTS[k].accent}" aria-label="${PILOTS[k].name}"><canvas width="128" height="136"></canvas><b>${PILOTS[k].name.split(' ')[0].replace('“','')}</b></button>`).join('')}</div>
      <button id="btn">CHOOSE YOUR PILOT</button>
      <button id="campaign" class="ghost" style="display:block;margin:10px auto 0;max-width:320px">CAMPAIGN · SELECT THEATER</button>
      ${/[?&]test=1/.test(location.search)?`<section class="test"><h3>TEST · STAGE SELECT <i>(removed before release)</i></h3><div class="tgrid">${STAGES.map((st,i)=>`<button data-n="${i+1}">${i+1} · ${st.name.split(' ')[0]}<small>${st.name.split(' ').slice(1).join(' ')||'&nbsp;'}</small></button>`).join('')}</div>
        <label><input type="checkbox" id="tboss"> start at the boss</label></section>`:''}
      <section class="dossier"><h3>Threat dossier<span>swipe →</span></h3><div class="dlist">${ROSTER.map(r=>`<div class="dcard"><canvas width="92" height="92" data-id="${r.id}"></canvas><b>${r.name}</b><i>STAGE ${r.st}</i></div>`).join('')}</div></section>${BOARD}`;
    ov.querySelector('#btn').onclick=()=>{set_TEST(null);showOverlay('pilot')};
    ov.querySelector('#campaign').onclick=()=>showOverlay('campaign');
    ov.querySelectorAll('.tgrid button').forEach(b=>b.onclick=()=>{set_TEST({stage:+b.dataset.n,boss:ov.querySelector('#tboss').checked});showOverlay('pilot')});
    ov.querySelectorAll('.crew button').forEach(b=>{const k=b.dataset.k,cv=b.querySelector('canvas'),g=cv.getContext('2d');g.scale(.8,.8);try{drawPortrait(g,k,1.2,0)}catch(e){}
      b.onclick=()=>{CHOICE.pilot=k;set_TEST(null);showOverlay('pilot')}});
    ov.querySelectorAll('.dcard canvas').forEach(cv=>{const sp=rosterSprite(cv.dataset.id);if(!sp)return;const g=cv.getContext('2d');g.drawImage(sp.c,4,4,84,84)});
  }else if(kind==='campaign'){
    const bestStage=LB.uid&&LB.my?clamp(Number(LB.my.lvl)||1,1,NSTAGES):1;
    ov.innerHTML=`<p class="eyebrow">Operational map · Campaign 2047</p><h1>THEATER SELECT</h1>
      <p class="story">Choose an operational theater. Your account record unlocks the highest theater you have reached; locked theaters remain unavailable until your campaign advances.</p>
      <div style="max-width:620px;margin:18px auto;display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:9px;text-align:left">
        ${STAGES.map((st,i)=>{const n=i+1,open=n<=bestStage;return `<button type="button" data-stage="${n}" ${open?'':'disabled'} style="position:relative;text-align:left;padding:13px;border:1px solid ${open?'rgba(255,210,122,.42)':'rgba(150,170,190,.16)'};border-radius:9px;background:${open?'rgba(25,38,56,.92)':'rgba(12,18,28,.68)'};color:${open?'#edf4fb':'#738093'};opacity:${open?1:.72};cursor:${open?'pointer':'not-allowed'}">
          <span style="display:block;color:${open?'#ffd27a':'#8190a3'};font:600 10px 'Chakra Petch',sans-serif;letter-spacing:.12em">THEATER ${String(n).padStart(2,'0')} · ${open?'REACHED':'LOCKED'}</span>
          <b style="display:block;margin:6px 0 4px;font:700 15px 'Chakra Petch',sans-serif">${st.name}</b>
          <span style="display:block;font-size:10px;letter-spacing:.06em;color:${open?'#a9c5d8':'#657184'}">TARGET · ${st.boss}</span>
          <span style="display:block;margin-top:7px;font-size:11px;line-height:1.45;color:${open?'#c4d0dc':'#718094'}">${st.brief}</span>
        </button>`;}).join('')}
      </div>
      <p style="color:#9aadc1;font-size:11px;text-align:center">${LB.uid?'Highest theater reached: '+bestStage+' / '+NSTAGES:'Guest sortie: theater 1 only. Sign in to Tornil to sync campaign progress.'}</p>
      <div class="row"><button id="back" class="ghost">BACK TO MAIN MENU</button></div>`;
    ov.querySelector('#back').onclick=()=>showOverlay('menu');
    ov.querySelectorAll('[data-stage]:not(:disabled)').forEach(b=>b.onclick=()=>{set_TEST({stage:Number(b.dataset.stage)});showOverlay('pilot')});
  }else if(kind==='pilot'){
    msStart();
    ov.classList.add('sel');
    ov.innerHTML=`<div class="seltop"><p class="eyebrow">Select your pilot</p><h2 class="pname" id="pname"></h2><p class="ptag" id="ptag"></p><p class="drag">⟲ drag the jet to rotate</p></div>
      <button class="arrow l" id="prev" aria-label="Previous pilot">‹</button><button class="arrow r" id="next" aria-label="Next pilot">›</button>
      <div class="selbot"><div class="dots">${PILOT_KEYS.map(()=>'<i></i>').join('')}</div>
        <p class="pbio" id="pbio"></p><p class="pperk" id="pperk"></p>
        <div class="pcraft"><div><span class="lbl">Aircraft</span><strong id="plane"></strong><em id="prole"></em></div><div class="bars" id="pbars"></div></div>
        <div class="row"><button id="back" class="ghost">BACK</button><button id="btn">${TEST?'LAUNCH · STAGE '+TEST.stage+(TEST.boss?' BOSS':''):'LAUNCH'}</button></div></div>`;
    ov.querySelector('#prev').onclick=()=>setSel(MS.sel-1);ov.querySelector('#next').onclick=()=>setSel(MS.sel+1);
    ov.querySelector('#back').onclick=()=>showOverlay('menu');
    ov.querySelector('#btn').onclick=()=>{try{localStorage.setItem('vr_pilot',JSON.stringify(CHOICE))}catch(e){}msStop();const t=TEST;set_TEST(null);start(t)};
    ov.onpointerdown=e=>{if(e.target.closest('button'))return;MS.drag={x:e.clientX,y:e.clientY,t:performance.now(),v:0};try{ov.setPointerCapture(e.pointerId)}catch(_){}};
    ov.onpointermove=e=>{const d=MS.drag;if(!d)return;const now=performance.now(),dx=e.clientX-d.x,dy=e.clientY-d.y,dt=Math.max(.008,(now-d.t)/1000);
      MS.yaw+=dx*.02;MS.pitch=clamp(MS.pitch+dy*.012,-.55,.55);d.v=lerp(d.v,dx*.02/dt,.5);d.x=e.clientX;d.y=e.clientY;d.t=now};
    ov.onpointerup=ov.onpointercancel=e=>{if(!MS.drag)return;MS.spin=clamp(MS.drag.v,-9,9);MS.hold=2.5;MS.drag=null};
    MS.sel=Math.max(0,PILOT_KEYS.indexOf(CHOICE.pilot));setSel(MS.sel);
  }else if(kind==='over'||kind==='victory'){
    const r=LB.lastRun,win=kind==='victory';
    ov.innerHTML=`<p class="eyebrow">${win?'Baron Abyss has fallen':'Shot down in stage '+r.lvl+' of '+NSTAGES}</p><h1>${win?'MISSION COMPLETE':'MISSION FAILED'}</h1>
      <div class="stats"><div class="stat"><span>Score</span><b>${fmtInt(r.score)}</b></div><div class="stat"><span>Distance</span><b>${fmtKm(r.dist).replace(' km','')}<small style="font-size:12px"> km</small></b></div><div class="stat"><span>Best combo</span><b>${r.combo||0}</b></div></div>
      <p class="status" id="status"></p><div class="row">${win||r.lvl<=1?'<button id="chg" class="ghost">CHANGE PILOT</button><button id="btn">FLY AGAIN</button>':'<button id="chg" class="ghost">PILOT</button><button id="s1" class="ghost">STAGE 1</button><button id="btn">RETRY STAGE '+r.lvl+'</button>'}</div>${BOARD}`;
    ov.querySelector('#btn').onclick=win||r.lvl<=1?start:retryStage;{const s1=ov.querySelector('#s1');if(s1)s1.onclick=start}ov.querySelector('#chg').onclick=()=>showOverlay('pilot');ov.querySelector('#status').textContent=LB.lastStatus;
  }else{
    ov.innerHTML=`<p class="eyebrow">Paused · Stage ${G.level} of ${NSTAGES}</p><h1>PAUSED</h1>
      <ul class="ctrl"><li><b>Move</b>: mouse, finger or arrow keys</li><li><b>Bomb</b>: Space, right-click or the red button bottom-left</li><li><b>Missiles</b>: X, left-click or the blue button bottom-right</li><li><b>M</b> music · <b>P</b> pause</li></ul>
      <div class="row"><button id="home" class="ghost">MAIN MENU</button><button id="btn">RESUME</button></div>`;
    ov.querySelector('#btn').onclick=togglePause;ov.querySelector('#home').onclick=toMenu;
  }
  try{ov.querySelector('#btn').focus({preventScroll:true})}catch(e){}
  renderLB();
}
addEventListener('keydown',e=>{if(!ov.classList.contains('sel'))return;if(e.key==='ArrowLeft')setSel(MS.sel-1);else if(e.key==='ArrowRight')setSel(MS.sel+1)});
let lbSeq=0;
async function renderLB(){
  const seq=++lbSeq;
  const accountTitle=document.getElementById('tornil-account-title'),accountCopy=document.getElementById('tornil-account-copy'),accountLink=document.getElementById('tornil-account-link');
  if(accountTitle&&accountCopy&&accountLink){
    if(LB.uid){accountTitle.textContent='TORNIL ACCOUNT · CONNECTED';accountCopy.textContent='Your Tornil session is active. Flight records and leaderboard results are linked to your portal account.';accountLink.textContent='OPEN TORNIL DASHBOARD ↗'}
    else{accountTitle.textContent='TORNIL ACCOUNT · GUEST';accountCopy.textContent='Sign in to Tornil to associate your flights with your account and keep your shared leaderboard identity.';accountLink.textContent='SIGN IN / CREATE ACCOUNT ON TORNIL ↗'}
  }
  const careerSummary=document.getElementById('career-summary'),careerRuns=document.getElementById('career-runs'),careerScore=document.getElementById('career-score'),careerStage=document.getElementById('career-stage'),careerRank=document.getElementById('career-rank'),careerHonors=document.getElementById('career-honors');
  if(careerSummary&&careerRuns&&careerScore&&careerStage&&careerRank&&careerHonors){
    const m=LB.my;
    if(!LB.uid){careerSummary.textContent='Sign in to Tornil to build a career record shared across your devices.';careerRuns.textContent='—';careerScore.textContent='—';careerStage.textContent='—';careerRank.textContent='GUEST';careerHonors.textContent='Your career milestones are linked to your Tornil account.'}
    else if(!m){careerSummary.textContent='Your pilot file is ready. Complete a mission to register your first flight.';careerRuns.textContent='0';careerScore.textContent='0';careerStage.textContent='0 / '+NSTAGES;careerRank.textContent='ROOKIE';careerHonors.textContent='Commendations track first sortie, frontline progress, deep strikes and combo records.'}
    else{
      const runs=Number(m.runs)||0,best=Number(m.best)||0,stage=Number(m.lvl)||1,dist=Number(m.maxDist)||0,combo=Number(m.combo)||0;
      const rank=stage>=11?'SQUADRON LEGEND':stage>=8?'ACE COMMANDER':stage>=5?'FLIGHT ACE':runs>=5?'VETERAN':'ROOKIE';
      careerSummary.textContent='Longest flight '+fmtKm(dist)+' · Best combo '+combo+' · Aircraft '+(PILOTS[m.pilot]?.plane||'—')+'.';
      careerRuns.textContent=String(runs);careerScore.textContent=fmtInt(best);careerStage.textContent=stage+' / '+NSTAGES;careerRank.textContent=rank;
      const unlocked=LB.trophies.filter(t=>t.quando&&(t.chiave==='decollo'||t.chiave.startsWith('aurora_')));
      careerHonors.textContent=unlocked.length?'TORNIL TROPHIES · '+unlocked.map(t=>t.emoji+' '+t.titolo).join('  /  '):'Your first Tornil trophy will appear here when you reach a verified milestone.';
    }
  }
  const ol=document.getElementById('lb'),note=document.getElementById('lbnote');if(!ol)return;
  const localTxt='Your best on this device: '+fmtInt(localBest.score)+' pts · '+fmtKm(localBest.dist)+'.';
  if(!LB.ready){ol.replaceChildren();note.textContent=LB.failed?'The shared leaderboard is not available in this view. '+(localBest.score?localTxt:''):'Loading leaderboard…';return}
  if(!LB.rows.length){ol.replaceChildren();note.textContent='No pilots on the board yet. The first record is yours.';return}
  if(seq!==lbSeq)return;
  const items=LB.rows.map((r,i)=>{const li=document.createElement('li');if(r.id===LB.uid)li.className='me';
    const mk=(c,t)=>{const s=document.createElement('span');s.className=c;s.textContent=t;return s};
    const nm=r.nome||'Pilot';
    const n=mk('n',r.id===LB.uid?nm+' (you) ':nm+' ');if(r.lvl){const sm=document.createElement('small');sm.textContent='S'+r.lvl+(r.pilot&&PILOTS[r.pilot]?' · '+PILOTS[r.pilot].plane:'');n.append(sm)}
    li.append(mk('r',String(i+1)),n,mk('p',fmtInt(r.best||0)),mk('k',((r.maxDist||0)/1000).toLocaleString('en-US',{minimumFractionDigits:1,maximumFractionDigits:1})));return li});
  ol.replaceChildren(...items);
  if(LB.my&&LB.my.best){const pos=LB.rows.findIndex(r=>r.id===LB.uid);
    note.textContent=pos>=0?`You are #${pos+1} · best ${fmtInt(LB.my.best)} pts, longest flight ${fmtKm(LB.my.maxDist||0)}.`:`Your best: ${fmtInt(LB.my.best)} pts · ${fmtKm(LB.my.maxDist||0)}.`}
  else note.textContent=LB.uid?'Finish a flight to get on the board.':'Family board: play from your tornil account to get on it.';
}
async function saveRun(run){
  const st=()=>document.getElementById('status');
  if(!LB.ready||!LB.uid){if(st()&&LB.failed)st().textContent=(LB.lastStatus?LB.lastStatus+' ':'')+'Saved on this device only.';return}
  try{
    const r=await fetch('classifica.php',{method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/json','X-CSRF-Token':LB.csrf},
      body:JSON.stringify({punti:run.score,dist:run.dist,lvl:run.lvl,pilota:run.pilot,combo:run.combo,gun:run.gun})});
    const d=await r.json();if(!d.ok)throw new Error(d.errore||'error');
    LB.my=d.mio;LB.trophies=Array.isArray(d.trofei)?d.trofei:LB.trophies;LB.rows=d.righe;
    if(st())st().textContent=d.migliore?'New leaderboard record!':'Flight logged. Record to beat: '+fmtInt(LB.my.best)+'.';
  }catch(e){if(st())st().textContent='Leaderboard not updated (connection problem).'}
  renderLB();
}
// La classifica usa gli account di tornil: chi è entrato nel portale è già identificato, niente nomi da scrivere.
async function loadLB(){
  try{
    const r=await fetch('classifica.php',{credentials:'same-origin'});const d=await r.json();if(!d.ok)throw new Error(d.errore||'error');
    const sess=await fetch('/api/sessione.php',{credentials:'same-origin'}).then(x=>x.json()).catch(()=>null);
    LB.csrf=sess&&sess.csrf||'';LB.uid=d.io?d.io.id:null;LB.pub=!!d.pubblica;LB.my=d.mio;LB.trophies=Array.isArray(d.trofei)?d.trofei:[];LB.rows=d.righe;LB.ready=true;LB.failed=false;
  }catch(e){LB.failed=true;LB.ready=false}
  renderLB();
}
loadLB();setInterval(()=>{if(state!=='play')loadLB()},60000);

export { BOARD, LB, lbSeq, loadLB, renderLB, saveRun, setSel, showOverlay, statBars };
