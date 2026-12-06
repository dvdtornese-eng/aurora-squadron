// Aurora Squadron — Campagna Pacifico 1942: undici teatri storici, difficoltà, piloti e velivoli.
const STAGES=[
  {th:'islands',pal:'pacificClear',name:'CORAL SEA · MAY 1942',boss:'JAPANESE CARRIER AIR GROUP',bossType:'carrier',brief:'Coral Sea, May 1942. Intercept the Imperial Japanese carrier strike before it reaches the Allied fleet.',tent:'#397f9a'},
  {th:'jungle',pal:'pacificJungle',name:'PORT MORESBY · MAY 1942',boss:'ZERO FIGHTER ESCORT',bossType:'reapers',brief:'New Guinea. Fly low over the Owen Stanley Range and break the Japanese air offensive against Port Moresby.',tent:'#547c45'},
  {th:'ocean',pal:'pacificClear',name:'MIDWAY · JUNE 1942',boss:'AKAGI CARRIER GROUP',bossType:'carrier',brief:'The central Pacific. Find the Japanese carrier force and protect the American task force above the open sea.',tent:'#287f9e'},
  {th:'islands',pal:'pacificStorm',name:'ALEUTIAN APPROACH · JUNE 1942',boss:'BETTY BOMBER FORMATION',bossType:'nightwing',brief:'Cold northern waters, low cloud and scattered islands. Defend the approaches against Japanese carrier aircraft.',tent:'#648b9c'},
  {th:'islands',pal:'pacificAtoll',name:'GUADALCANAL · AUGUST 1942',boss:'LUNGA AIR STRIKE',bossType:'reapers',brief:'The first days of the Guadalcanal campaign. Cover the landing force and keep the airfield in Allied hands.',tent:'#388b83'},
  {th:'ocean',pal:'pacificClear',name:'EASTERN SOLOMONS · AUGUST 1942',boss:'SHOKAKU CARRIER GROUP',bossType:'carrier',brief:'Carrier aviation meets carrier aviation. Locate the enemy formation and protect the Allied fleet.',tent:'#2d7896'},
  {th:'jungle',pal:'pacificJungle',name:'HENDERSON FIELD · SEPTEMBER 1942',boss:'BETTY BOMBER FORMATION',bossType:'nightwing',brief:'The jungle airfield is under attack. Intercept incoming bombers before they reach the runway and fuel stores.',tent:'#587b48'},
  {th:'ocean',pal:'pacificStorm',name:'SANTA CRUZ · OCTOBER 1942',boss:'ZUIKAKU CARRIER AIR GROUP',bossType:'carrier',brief:'A stormy carrier battle east of the Solomon Islands. Fight through squalls, flak and successive attack waves.',tent:'#506d83'},
  {th:'islands',pal:'pacificAtoll',name:'CAPE ESPERANCE · OCTOBER 1942',boss:'NIGHT NAVAL CONVOY',bossType:'dread',brief:'Night operations around Guadalcanal. Break through the escort screen and stop reinforcements reaching the island.',tent:'#3b777f'},
  {th:'river',pal:'pacificBase',name:'BUNA–GONA · NOVEMBER 1942',boss:'KI-43 HAYABUSA PATROL',bossType:'reapers',brief:'Support Allied ground forces along the Papua coast. Destroy supply positions while avoiding friendly units.',tent:'#6e8b69'},
  {th:'ocean',pal:'pacificStorm',name:'IRONBOTTOM SOUND · NOVEMBER 1942',boss:'IJN KIRISHIMA BATTLESHIP',bossType:'dread',brief:'The decisive night struggle off Guadalcanal. Break the enemy formation and secure the sea lanes for the Allied advance.',tent:'#315c78'}
];
const NSTAGES=STAGES.length;
function stageCfg(n){const k=(n-1)/(NSTAGES-1);return{spMin:48+50*k,spMax:115+120*k,dMin:.02+.4*k,dMax:.32+.68*k,dur:140+100*k}}
function levelLen(n){const c=stageCfg(n);return c.dur*(c.spMin+c.spMax)/2}

// Each pilot flies their own personal aircraft.
const PILOTS={
  vega:{name:'VEGA MORETTI',tag:'Allied Carrier Air Group · Pacific',bio:'A disciplined carrier pilot who keeps her section together when the sky fills with flak.',perk:'MAGNET — pulls power-ups in from far away',
    plane:'F4F WILDCAT',role:'Carrier fighter',spd:1.05,fire:1.05,dmg:1,armor:3,hit:6,stats:[3,3,3,3],
    col:{main:0x596b59,second:0x9ca58c,dark:0x28332d,glow:0xffc15a},accent:'#ff5a48',bolt:['#ffd0c8','#ff4a3a'],nozzles:[[-1.8,19],[1.8,19]]},
  marco:{name:'MARCO “DIAVOLO” FERRI',tag:'Fighter-Bomber Pilot · Italy',bio:'A daring volunteer pilot who turns a P-40 into a hard-hitting escort and ground-attack aircraft.',perk:'DEMOLITION — starts with an extra bomb, carries up to 4',
    plane:'P-40 WARHAWK',role:'Fighter-bomber',spd:1.22,fire:1.25,dmg:.85,armor:2,hit:5,stats:[5,4,2,2],
    col:{main:0x66764d,second:0xc3b88a,dark:0x30372b,glow:0xffc15a},accent:'#ffb53d',bolt:['#fff4c8','#ffb02a'],nozzles:[[0,19.5]]},
  kofi:{name:'KOFI MENSAH',tag:'RAF Volunteer · Gold Coast',bio:'A gifted pilot with a steady hand. His Dauntless brings the squadron’s heaviest dive-bombing punch.',perk:'HARDENED SHIELDS — shields last 50% longer',
    plane:'SBD DAUNTLESS',role:'Dive bomber',spd:.84,fire:.85,dmg:1.6,armor:4,hit:7,stats:[2,2,5,4],
    col:{main:0x68735b,second:0xb8b8a0,dark:0x30352d,glow:0xffc15a},accent:'#3fe0c0',bolt:['#d8fff4','#2ee0b4'],nozzles:[[-12,10],[12,10]]},
  zyx:{name:'JACK “ZEKE” MORI',tag:'Pacific Fighter Group · Hawaii',bio:'Raised among the islands, he knows the weather, reefs and sea lanes of the Pacific by heart.',perk:'RESONANCE — power-ups last 40% longer',
    plane:'P-38 LIGHTNING',role:'Twin-boom fighter',spd:1.12,fire:.95,dmg:1.2,armor:2,hit:5.5,stats:[4,3,4,2],
    col:{main:0x4c5f73,second:0xb0b8b8,dark:0x29343b,glow:0xffc15a},accent:'#3ef0e0',bolt:['#d8fffc','#3ef0e0'],nozzles:[[-5,8],[5,8]]},
  aiko:{name:'AIKO KATO',tag:'Allied Recon Pilot · Pacific',bio:'A precise reconnaissance pilot who spots carrier formations and coastal ambushes before the rest of the squadron.',perk:'GHOST VECTOR — high agility and precision fire',
    plane:'P-39 AIRACOBRA',role:'Interceptor',spd:1.18,fire:1.08,dmg:1.02,armor:2,hit:5.2,stats:[5,4,3,2],
    col:{main:0x637b58,second:0xb6bda8,dark:0x303c30,glow:0xffc15a},accent:'#73dfff',bolt:['#e8fbff','#73dfff'],nozzles:[[-2.8,-15],[2.8,-15]]},
  rafael:{name:'RAFAEL COSTA',tag:'Naval Strike Pilot · Brazil',bio:'A specialist in low-level torpedo runs who can hold a steady course through heavy anti-aircraft fire.',perk:'TIDEBREAKER — heavy payload and reinforced airframe',
    plane:'TBD DEVASTATOR',role:'Torpedo bomber',spd:.94,fire:1.12,dmg:1.35,armor:3.6,hit:6.4,stats:[3,3,5,4],
    col:{main:0x5b6d62,second:0xb6b6a4,dark:0x303a36,glow:0xffc15a},accent:'#55e6d0',bolt:['#e2fff9','#55e6d0'],nozzles:[[-8,-10],[8,-10]]}
};
const PILOT_KEYS=Object.keys(PILOTS);
let CHOICE={pilot:'vega'};
try{const c=JSON.parse(localStorage.getItem('vr_pilot')||'null');if(c&&PILOTS[c.pilot])CHOICE=c}catch(e){}

export { CHOICE, NSTAGES, PILOTS, PILOT_KEYS, STAGES, levelLen, stageCfg };
