// Aurora Squadron — three.js dal pacchetto npm, impostato come il vecchio r128 per gli sprite cotti e l'hangar:
// colori senza gestione sRGB e intensità delle luci "classiche" (dalla r155 le luci puntiformi sono fisiche: ×π).
import * as THREE from 'three';

THREE.ColorManagement.enabled = false;

// renderer che scrive i colori così come sono (come r128 con outputEncoding lineare)
function rendererClassico(opzioni) {
  const r = new THREE.WebGLRenderer(opzioni);
  r.outputColorSpace = THREE.LinearSRGBColorSpace;
  return r;
}
// intensità di una luce scritta per r128
const luce = k => k * Math.PI;

export { THREE, rendererClassico, luce };
