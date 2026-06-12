Summary of responsive & UX fixes

What I changed:

- Search page markup: `src/pages/SearchPage.jsx`
  - Added body scroll lock when mobile filter drawer opens.
  - Close drawer on `Escape` key.
  - Added ARIA attributes and keyboard affordances (`role`, `tabIndex`, `aria-*`).
  - Mobile filter toggle now includes `aria-controls`/`aria-expanded`.

- Search page styles: `src/pages/SearchPage.css`
  - Added a `mobile-filter-overlay` backdrop and improved drawer transitions.
  - Dropdown menus flow on small screens (`position: static`) to avoid overflow.
  - RTL-aware drawer: when `dir="rtl"` the drawer slides from the left.
  - Logical icon placement (`inset-inline-end`) and small helpers.
  - Small responsive helpers: `.table-responsive`, `.form-row`.

Files edited:
- `src/pages/SearchPage.jsx`
- `src/pages/SearchPage.css`

How to test locally:

1. Start the client dev server (run from `waynoh-app/client`):

```bash
cd waynoh-app/client
npm install   # if you haven't already
npm run dev
```

2. Open the Search page and test breakpoints:
- Desktop: confirm filters appear as a sidebar and the mobile toggle is hidden.
- Mobile (<=768px): tap "تصفية النتائج" to open the drawer; check overlay appears and tapping outside or the close button dismisses it.
- Press `Escape` while the drawer is open — it should close.
- Verify dropdown menus under the search box open and are fully visible on small screens.
- Verify drawer slides from the left when the page has `dir="rtl"` (site is Arabic).
- Run a Lighthouse or responsive test to validate layout and accessibility improvements.

Next recommended steps:
- Run a Lighthouse audit and share the report so I can iterate further.
- Run the app on a real device/emulator for touch testing.
- Optionally: add focus-trap for the drawer to fully trap keyboard focus while open.

If you want, I can run additional repository-wide sweeps to find remaining images/tables and apply the same patterns, or implement a focus trap now.

-- PWA & Push Notifications (Firebase) --

I added a baseline PWA and Firebase Cloud Messaging integration:

- `vite.config.js`: configured `vite-plugin-pwa` (autoUpdate + runtime caching).
- `public/firebase-messaging-sw.js`: Firebase messaging service worker (background messages). Replace the placeholder `firebaseConfig` values with your project's keys.
- `src/hooks/useFCM.js`: React hook to request permission, register the FCM worker, obtain the FCM token, and listen for foreground messages.
- `src/components/EnableNotificationsButton.jsx`: small UI button that triggers permission flow and logs the token.

Developer notes / next steps to enable push fully:

1. Install plugin dependency:

```bash
cd waynoh-app/client
npm install vite-plugin-pwa
```

2. Ensure your Firebase ENV values are set in `client/.env` (VITE_FIREBASE_*) and set `VITE_FIREBASE_VAPID_KEY` (cloud messaging Web push key).

3. Replace placeholders in `public/firebase-messaging-sw.js` with your Firebase config OR copy the same keys into the file at build time.

4. Add proper app icons in `public/` named `lynk-logo-192.png`, `lynk-logo-512.png`, and `lynk-maskable.png` (or update `vite.config.js` manifest icons).

5. Start the dev server and open the console. Use the `EnableNotificationsButton` component to request permission and log the device token. Use the Firebase Console (Cloud Messaging) to send a test message targeting that token.

If you want, I can also register the `EnableNotificationsButton` into the header notifications UI and add a small server endpoint to store tokens linked to user profiles.
