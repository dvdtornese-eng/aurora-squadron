// Build indipendente del runtime Canvas 2D: il grafo esclude Three.js/WebGL.
import { defineConfig } from 'vite';
import { resolve } from 'node:path';

const qui = import.meta.dirname;
const src = resolve(qui, 'src');
const forbidden = ['/node_modules/three/', '/src/tre.js', '/src/models.js', '/src/render3d.js', '/src/paesaggio3d.js'];

export default defineConfig({
  root: qui,
  base: './',
  publicDir: resolve(qui, 'public'),
  resolve: {
    alias: [
      { find: './models.js', replacement: resolve(src, 'models2d.js') },
      { find: './render3d.js', replacement: resolve(src, 'render3d2d.js') },
      { find: './tre.js', replacement: resolve(src, 'tre2d.js') },
    ],
  },
  plugins: [{
    name: 'aurora-native-2d-graph-guard',
    enforce: 'post',
    generateBundle() {
      const ids = [...this.getModuleIds()];
      const blocked = ids.filter(id => forbidden.some(part => id.replaceAll('\\\\', '/').includes(part)));
      if (blocked.length) throw new Error('Native 2D build contains forbidden 3D modules: ' + blocked.join(', '));
    },
  }],
  build: {
    outDir: resolve(qui, '../../dist/_privato/apps/aurora-squadron-native2d'),
    emptyOutDir: true,
    target: 'es2020',
    assetsInlineLimit: 0,
    rollupOptions: { input: resolve(qui, 'native2d.html') },
  },
});
