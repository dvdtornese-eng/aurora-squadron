// Build di Aurora Squadron: finisce in js/dist/, che sul sito diventa _privato/apps/aurora-squadron/
import { defineConfig } from 'vite';
import { resolve } from 'node:path';

const qui = import.meta.dirname;

export default defineConfig({
  root: qui,
  base: './',
  publicDir: resolve(qui, 'public'),
  build: {
    outDir: resolve(qui, 'dist'),
    emptyOutDir: true,
    target: 'es2020',
    assetsInlineLimit: 0,
    chunkSizeWarningLimit: 900,
  },
});
