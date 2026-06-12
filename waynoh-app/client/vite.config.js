import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig({
  plugins: [react()],
  
  // Build Optimization
  build: {
    target: 'es2022',
    cssMinify: true,
    reportCompressedSize: false,
    rollupOptions: {
      output: {
        manualChunks: {
          'vendor-react': ['react', 'react-dom', 'react-router-dom'],
          'vendor-firebase': ['firebase/app', 'firebase/auth', 'firebase/firestore', 'firebase/storage'],
          'vendor-ui': ['react-icons', 'sweetalert2', 'recharts'],
        },
      },
    },
    chunkSizeWarningLimit: 600,
    cssCodeSplit: true,
    sourcemap: false,
  },

  // Development Server
  server: {
    host: '0.0.0.0',
    port: 5000,
    allowedHosts: true,
    // HMR config for Replit's reverse proxy
    hmr: process.env.REPLIT_DEV_DOMAIN ? {
      host: process.env.REPLIT_DEV_DOMAIN,
      protocol: 'wss',
      clientPort: 443,
    } : true,
    proxy: {
      // Proxy all /api calls to the external backend (bypasses CORS in dev)
      '/api': {
        target: 'https://api.lynkjo.com',
        changeOrigin: true,
        secure: true,
        rewrite: (path) => path.replace(/^\/api/, ''),
      },
    },
  },
  
  optimizeDeps: {
    include: ['react', 'react-dom', 'react-router-dom'],
  },
})
