import preact from '@preact/preset-vite'
import { fileURLToPath } from 'node:url'
import { defineConfig } from 'vite'

// The HTML file of one window's page, at the root of the frontend: a CassettePage serves only the directory of its
// index file, so the three pages sit side by side, and share the assets folder that Vite writes beside them.
const page = (name: string) => fileURLToPath(new URL(`${name}.html`, import.meta.url))

export default defineConfig({
  // The pages go into ../Sources/Frontend, which Scripts/Run.py packs into the cassette. Vite doesn't empty that
  // directory, because that would remove its .gitignore: Scripts/BuildFrontend.py does, keeping the .gitignore.
  base: './',
  build: {
    outDir: '../Sources/Frontend',
    emptyOutDir: false,
    // One page for each window.
    rollupOptions: {
      input: {
        developer: page('developer'),
        user: page('user'),
        instance: page('instance'),
      },
    },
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
