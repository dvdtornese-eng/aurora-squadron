// Build di Aurora Squadron: finisce in dist/_privato/apps/aurora-squadron, accanto alle altre app del portale
// (la build principale del portale svuota dist/ e copia apps/, questa va eseguita dopo).
import { defineConfig } from 'vite';
import { resolve } from 'node:path';

const qui = import.meta.dirname;

export default defineConfig({
  root: qui,
  base: './',
  publicDir: resolve(qui, 'public'),
  build: {
    outDir: resolve(qui, '../../dist/_privato/apps/aurora-squadron'),
    emptyOutDir: true,
    target: 'es2020',
    assetsInlineLimit: 0,
    chunkSizeWarningLimit: 900,
  },
});
