// Build della prova di volo di Aurora Squadron 3D (Fase 1): finisce in js/dist/volo/, che sul sito diventa
// /apps/aurora-squadron/volo/ (e /p/<token>/volo/ dal link pubblico del gioco).
// Va eseguita DOPO la build del gioco 2D, che svuota js/dist/. Le due build non condividono codice:
// il gioco 2D resta identico a prima.
import { defineConfig } from 'vite';
import { resolve } from 'node:path';

const qui = import.meta.dirname;

export default defineConfig({
  root: qui,
  base: './',
  publicDir: false,
  build: {
    outDir: resolve(qui, '../dist/volo'),
    emptyOutDir: true,
    target: 'es2020',
    assetsInlineLimit: 0,
    chunkSizeWarningLimit: 900,
  },
});
