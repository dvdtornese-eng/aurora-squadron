// Adapter no-op del renderer: mantiene il contratto dei moduli esistenti
// senza importare Three.js, WebGL o il paesaggio 3D.
import { ctx0 } from './core.js';
const stato3D = Object.freeze({ok:false,fallito:true,renderer:'native-canvas-2d'});
const attivo3D = () => false;
const avvia3D = () => false;
const contestoTerreno = () => ctx0;
const disegna3D = () => {};
export { attivo3D, avvia3D, contestoTerreno, disegna3D, stato3D };
