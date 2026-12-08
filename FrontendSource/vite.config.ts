import preact from '@preact/preset-vite'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  // The pages go into ../Sources/Frontend, which Scripts/Run.py packs into the cassette. Vite doesn't empty that
  // directory, because that would remove its .gitignore: Scripts/BuildFrontend.py does, keeping the .gitignore.
  base: './',
  build: {
    outDir: '../Sources/Frontend',
    emptyOutDir: false,
    // The licences of the packages that the pages bundle, which go with them.
    license: { fileName: 'Licenses.md' },
  },
  // `npm run dev` serves the pages at http://localhost:5173, which the application shows with its HotReloadable trait,
  // on that port and no other.
  server: {
    host: 'localhost',
    port: 5173,
    strictPort: true,
  },
  plugins: [preact()],
})
