/**
 * Standalone local server for BusEasePK backend.
 *
 * Run:  node functions/server.js
 *
 * Listens on 0.0.0.0:5001 so any device on the same Wi-Fi can reach it at
 *   http://<YOUR_PC_IP>:5001/buseasepk/us-central1/api
 */

const express = require('express');
const admin   = require('firebase-admin');

// ── Google Maps API key (same key used in AndroidManifest) ────────────────────
// Set before requiring app.js so getMapsApiKey() picks it up
process.env.GOOGLE_MAPS_API_KEY =
  process.env.GOOGLE_MAPS_API_KEY || 'AIzaSyAWUiPfDzirbV2ZnJ24cv358Wr-7-DknqA';

// Initialise Firebase Admin (uses project defaults / service account if set)
if (!admin.apps.length) {
  try {
    admin.initializeApp();
  } catch (_) {
    // Running without a service account is fine for local API testing
  }
}

const app    = require('./src/app');
const server = express();

// Mount at the same path the Firebase emulator uses so the APK URL works
server.use('/buseasepk/us-central1/api', app);

const PORT = 5001;
server.listen(PORT, '0.0.0.0', () => {
  console.log('');
  console.log('╔══════════════════════════════════════════════════╗');
  console.log('║        BusEasePK Backend — LOCAL SERVER          ║');
  console.log('╠══════════════════════════════════════════════════╣');
  console.log(`║  Listening on  http://0.0.0.0:${PORT}               ║`);
  console.log(`║  Phone URL     http://192.168.1.13:${PORT}           ║`);
  console.log('║  Keep this window open while testing on phone    ║');
  console.log('╚══════════════════════════════════════════════════╝');
  console.log('');
});
