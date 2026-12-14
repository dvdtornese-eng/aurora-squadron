// Compatibilità del contratto modelli per il runtime Canvas 2D.
// Nessuna geometria 3D, texture GPU o inizializzazione WebGL viene caricata.
const SPR = null;
const HAS3D = false;
const PALFAM = Object.freeze({spring:'fixed',alpine:'fixed',ice:'fixed',day:'fixed',tropic:'fixed',storm:'fixed',abyss:'fixed',autumn:'fixed',gold:'fixed',red:'fixed',dusk:'fixed'});
const EFAM = Object.freeze({});
const ALTFAM = Object.freeze({});
const TX = Object.freeze({});
const EC = null;
const GM = 0;
const noop = () => {};
const identity = x => x;
const empty = () => null;
const zero = () => 0;
export {
  ALTFAM, EC, EFAM, GM, HAS3D, PALFAM, SPR, TX,
  blob as bomb, blob, box, canopy, cd3, chev, cone, cyl,
  dShadow, dSpr, disc, ebank, ext, fin, initSprites, lathe,
  lines, mCamo, mEmi, mGlass, mSkin, mStd, mirror, missile,
  mkBossModel, mkEnemy, mkHeroModel, navLights, ngon, nozzle,
  pylonStore, rbox, rollOf, rrShape, sh3, shapeOf, slab, texCanvas,
  txCamo, txPanel
};
function blob(){return null}
function box(){return null}
function canopy(){return null}
function cd3(x){return x}
function chev(){}
function cone(){return null}
function cyl(){return null}
function dShadow(){}
function dSpr(){}
function disc(){return null}
function ebank(){return 0}
function ext(){return null}
function fin(){return null}
function initSprites(){}
function lathe(){return null}
function lines(){}
function mCamo(){return null}
function mEmi(){return null}
function mGlass(){return null}
function mSkin(){return null}
function mStd(){return null}
function mirror(x){return x}
function missile(){}
function mkBossModel(){return null}
function mkEnemy(){return null}
function mkHeroModel(){return null}
function navLights(){}
function ngon(){return []}
function nozzle(){}
function pylonStore(){}
function rbox(){return null}
function rollOf(s){return s}
function rrShape(){return null}
function sh3(x){return x}
function shapeOf(){return null}
function slab(){return null}
function texCanvas(){return null}
function txCamo(){return null}
function txPanel(){return null}
