import { defineConfig } from 'vite';

export default defineConfig({
  base: './',
  esbuild: false,
  build: {
    minify: false,
    target: 'esnext'
  },
});
