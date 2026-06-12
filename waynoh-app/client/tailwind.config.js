/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  corePlugins: {
    preflight: false,
  },
  theme: {
    extend: {
      colors: {
        primary: '#202644',
        'primary-dark': '#141930',
        'primary-light': '#2e3662',
        secondary: '#1e293b',
        accent: '#C9A84C',
        'accent-light': '#e0c47a',
        'accent-dark': '#a8872d',
        bg: 'var(--bg-secondary)',
        surface: '#ffffff',
        textMain: 'var(--text-primary)',
        textMuted: 'var(--text-muted)',
        gold: '#C9A84C',
      },
      fontFamily: {
        tajawal: ["'Cairo'", "sans-serif"],
        cairo: ["'Cairo'", "sans-serif"],
      },
      boxShadow: {
        'primary': '0 6px 24px rgba(32, 38, 68, 0.30), 0 2px 8px rgba(32, 38, 68, 0.14)',
        'gold': '0 4px 20px rgba(201, 168, 76, 0.38)',
        'card': '0 1px 3px rgba(0, 0, 0, 0.04), 0 1px 2px rgba(0, 0, 0, 0.02)',
        'card-hover': '0 16px 40px rgba(0, 0, 0, 0.11), 0 4px 12px rgba(0, 0, 0, 0.06)',
      },
      borderRadius: {
        'xs': '4px',
        'sm': '8px',
        'md': '12px',
        'lg': '16px',
        'xl': '20px',
        '2xl': '24px',
        '3xl': '32px',
      },
      backgroundImage: {
        'gradient-primary': 'linear-gradient(135deg, #202644 0%, #141930 100%)',
        'gradient-gold': 'linear-gradient(135deg, #e0c47a 0%, #C9A84C 50%, #a8872d 100%)',
        'gradient-hero': 'linear-gradient(135deg, #0f1220 0%, #202644 45%, #2a3066 100%)',
      },
    },
  },
  plugins: [],
}
