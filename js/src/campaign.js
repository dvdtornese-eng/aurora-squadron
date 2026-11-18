// Aurora Squadron — Campagna: gli 11 quadri, la difficoltà, i 4 piloti e i loro aerei.
const STAGES=[
  {th:'river',pal:'spring',name:'RIVER VALLEY',boss:'THUNDERHAWK',bossType:'thunder',brief:'A heavy gunship rules the valley. Bring it down, and show the Baron who we are.',tent:'#6a3fa0'},
  {th:'desert',pal:'gold',name:'SALT DESERT',boss:'SAND SCORPION',bossType:'scorpion',brief:'The Baron’s bases hide among the dunes. Find them before they launch.',tent:'#c0782a'},
  {th:'mountain',pal:'ice',name:'FROZEN PEAKS',boss:'GLACIER HEART',bossType:'glacier',brief:'Snow, ice and pine. Something huge is frozen under the glacier, and it is waking up.',tent:'#3a9ad0'},
  {th:'medieval',pal:'medieval',name:'KINGDOM OF STONE',boss:'IRON WYRM',bossType:'serpent',brief:'Old castles, new enemies. The Baron has turned a medieval kingdom into a fortress.',tent:'#8a5a2a'},
  {th:'ocean',pal:'tropic',name:'CORAL SEA',boss:'ABYSS KRAKEN',bossType:'kraken',brief:'Open sea, a few atolls and the Baron’s fleet. Something big is moving under the water.',tent:'#2a8a9a'},
  {th:'alien',pal:'alien',name:'XENO FRONTIER',boss:'SCARLET HIVE',bossType:'hive',brief:'An alien world, alien allies of the Baron. Acid lakes, crystal spires, a living hive.',tent:'#a03ad0'},
  {th:'moon',pal:'moon',name:'MOONFALL',boss:'NIGHTWING',bossType:'nightwing',brief:'The Baron’s lunar base. No air, no cover, nowhere to hide.',tent:'#7a7a90'},
  {th:'volcano',pal:'volcano',name:'MAGMA FIELDS',boss:'INFERNO FORTRESS',bossType:'dread',brief:'Rivers of lava and black rock. His armored hover-fortress rides the fire.',tent:'#c04020'},
  {th:'ocean',pal:'storm',name:'STORM SEA',boss:'LEVIATHAN',bossType:'leviathan',brief:'A gale at sea. The Baron’s battleship leads his whole fleet through the storm.',tent:'#3a8a5a'},
  {th:'city',pal:'dusk',name:'SUNSET CITY',boss:'TWIN REAPERS',bossType:'reapers',brief:'The last line of defense before his citadel. Two of his best pilots wait for you.',tent:'#c0506a'},
  {th:'citadel',pal:'citadel',name:'ABYSSAL CITADEL',boss:'BARON ABYSS',bossType:'citadel',brief:'The Baron himself. There is no stage twelve.',tent:'#5a3a8a'}
];
const NSTAGES=STAGES.length;
function stageCfg(n){const k=(n-1)/(NSTAGES-1);return{spMin:48+50*k,spMax:115+120*k,dMin:.02+.4*k,dMax:.32+.68*k,dur:140+100*k}}
function levelLen(n){const c=stageCfg(n);return c.dur*(c.spMin+c.spMax)/2}

// Each pilot flies their own personal aircraft.
const PILOTS={
  vega:{name:'VEGA MORETTI',tag:'Squadron Captain · Italy',bio:'Former test pilot. Never lost a wingman, never lost her cool.',perk:'MAGNET — pulls power-ups in from far away',
    plane:'VALKYRIE',role:'Air-superiority fighter',spd:1.05,fire:1.05,dmg:1,armor:3,hit:6,stats:[3,3,3,3],
    col:{main:0xc8323a,second:0xe4e4e8,dark:0x24272e,glow:0xff5a48},accent:'#ff5a48',bolt:['#ffd0c8','#ff4a3a'],nozzles:[[-1.8,19],[1.8,19]]},
  marco:{name:'MARCO “DIAVOLO” FERRI',tag:'Stunt Ace · Italy',bio:'Flies the way he drives: too fast, always grinning.',perk:'DEMOLITION — starts with an extra bomb, carries up to 4',
    plane:'DIAVOLO',role:'Interceptor',spd:1.22,fire:1.25,dmg:.85,armor:2,hit:5,stats:[5,4,2,2],
    col:{main:0xf0ac22,second:0x1a1c21,dark:0x2a2d34,glow:0xffa63a},accent:'#ffb53d',bolt:['#fff4c8','#ffb02a'],nozzles:[[0,19.5]]},
  kofi:{name:'KOFI MENSAH',tag:'Flight Engineer · Ghana',bio:'Designed the squadron’s shields. Then tested them himself.',perk:'HARDENED SHIELDS — shields last 50% longer',
    plane:'BASTION',role:'Heavy gunship',spd:.84,fire:.85,dmg:1.6,armor:4,hit:7,stats:[2,2,5,4],
    col:{main:0x1a9884,second:0x2a3a40,dark:0x182024,glow:0x5effd6},accent:'#3fe0c0',bolt:['#d8fff4','#2ee0b4'],nozzles:[[-12,10],[12,10]]},
  zyx:{name:'ZYX',tag:'Exile · Vela Nebula',bio:'The Kraken burned his homeworld. Now it is personal.',perk:'RESONANCE — power-ups last 40% longer',
    plane:'NEBULA',role:'Xeno-craft',spd:1.12,fire:.95,dmg:1.2,armor:2,hit:5.5,stats:[4,3,4,2],
    col:{main:0x6a3fd8,second:0x1c1530,dark:0x120e20,glow:0x3ef0e0},accent:'#3ef0e0',bolt:['#d8fffc','#3ef0e0'],nozzles:[[-5,8],[5,8]]}
};
const PILOT_KEYS=Object.keys(PILOTS);
let CHOICE={pilot:'vega'};
try{const c=JSON.parse(localStorage.getItem('vr_pilot')||'null');if(c&&PILOTS[c.pilot])CHOICE=c}catch(e){}

export { CHOICE, NSTAGES, PILOTS, PILOT_KEYS, STAGES, levelLen, stageCfg };
