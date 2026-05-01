/**
 * Local development server for BusEasePK backend.
 *
 * Wraps functions/src/app.js and serves it at the same URL path
 * that the Flutter app (AppConfig.apiBaseUrl) expects:
 *   http://localhost:5001/buseasepk/us-central1/api
 *
 * Usage (from project root):
 *   node functions/dev_server.js
 *
 * Or from the functions/ directory:
 *   node dev_server.js
 */

const fs   = require('fs');
const path = require('path');

// ── Load .env.local (no dotenv dependency needed) ─────────────────────────────
const envFile = path.resolve(__dirname, '.env.local');
if (fs.existsSync(envFile)) {
    const lines = fs.readFileSync(envFile, 'utf8').split('\n');
    for (const line of lines) {
        const trimmed = line.trim();
        if (!trimmed || trimmed.startsWith('#')) continue;
        const eqIdx = trimmed.indexOf('=');
        if (eqIdx === -1) continue;
        const key = trimmed.slice(0, eqIdx).trim();
        const val = trimmed.slice(eqIdx + 1).trim().replace(/^['"]|['"]$/g, '');
        if (!process.env[key]) process.env[key] = val;
    }
    console.log('[dev_server] Loaded environment from .env.local');
} else {
    console.warn('[dev_server] .env.local not found — GOOGLE_MAPS_API_KEY may be missing');
}

// ── Minimal firebase-admin stub so app.js doesn't crash ──────────────────────
// The /routes/:type endpoint uses Firestore; all others don't need it.
// We stub just enough to avoid a crash on import.
try {
    const admin = require('firebase-admin');
    if (!admin.apps.length) {
        // Initialize without credentials — Firestore calls will fail gracefully
        process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
        admin.initializeApp({ projectId: 'buseasepk' });
    }
} catch (e) {
    console.warn('[dev_server] firebase-admin init skipped:', e.message);
}

// ── Mount the real Express app ────────────────────────────────────────────────
const express = require('express');
const cors    = require('cors');
const appRouter = require('./src/app');

const server = express();

// Allow requests from Flutter web (localhost:8080) and any other local origin
server.use(cors({
    origin: (origin, cb) => cb(null, true),
    methods: ['GET', 'POST', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
}));

// Mount under the same prefix AppConfig builds:
//   http://localhost:5001/buseasepk/us-central1/api
server.use('/buseasepk/us-central1/api', appRouter);

// Health check at root
server.get('/', (_req, res) => res.json({ status: 'BusEasePK dev server running' }));

const PORT = 5001;
server.listen(PORT, () => {
    console.log(`\n✅  BusEasePK backend running at http://localhost:${PORT}`);
    console.log(`   API base: http://localhost:${PORT}/buseasepk/us-central1/api`);
    console.log(`   Location autocomplete: GET /buseasepk/us-central1/api/location/autocomplete?query=…`);
    console.log(`   Route planning:        POST /buseasepk/us-central1/api/calculate-route\n`);
});
