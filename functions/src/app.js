const https = require('https');
const express = require('express');
const cors = require('cors');
const Graph = require('./graph');
const { findAllRoutes } = require('./routing');
const { haversineDistance } = require('./utils');
const admin = require('firebase-admin');

const app = express();
app.use(cors({ origin: true }));
app.use(express.json());

// ── Transit graph ─────────────────────────────────────────────────────────────
const transitGraph = new Graph();
try {
    transitGraph.build();
    console.log('[app] Transit graph built successfully.');
} catch (error) {
    console.error('[app] Error building transit graph:', error.message);
}

// ── Helpers ───────────────────────────────────────────────────────────────────

/**
 * Read the Google Maps API key from the environment.
 * Set it via the Firebase CLI before deploying:
 *
 *   firebase functions:config:set maps.api_key="AIza..."
 *   # or with the newer dotenv approach, add to functions/.env:
 *   GOOGLE_MAPS_API_KEY=AIza...
 *
 * For local emulator, add to functions/.env.local:
 *   GOOGLE_MAPS_API_KEY=AIza...
 */
const getMapsApiKey = () => {
    const key = process.env.GOOGLE_MAPS_API_KEY;
    if (!key) {
        console.warn('[app] GOOGLE_MAPS_API_KEY is not set. Location endpoints will fail.');
    }
    return key || '';
};

/** Minimal HTTPS GET that returns a parsed JSON object. */
const fetchJson = (url) => new Promise((resolve, reject) => {
    https.get(url, (res) => {
        let raw = '';
        res.on('data', chunk => { raw += chunk; });
        res.on('end', () => {
            try { resolve(JSON.parse(raw)); }
            catch (e) { reject(new Error('Invalid JSON from upstream: ' + e.message)); }
        });
    }).on('error', reject);
});

// ── POST /calculate-route ─────────────────────────────────────────────────────
// Body:    { startLocation: {lat, lng}, endLocation: {lat, lng}, chingchiEnabled?: bool }
// Returns: { fastest: Route, shortest: Route, cheapest: Route }
//   Route: { duration_mins, total_fare_pkr, total_distance_km, segments[] }
app.post('/calculate-route', (req, res) => {
    try {
        const { startLocation, endLocation, chingchiEnabled = true } = req.body;

        if (
            !startLocation || !endLocation ||
            startLocation.lat == null || startLocation.lng == null ||
            endLocation.lat == null   || endLocation.lng == null
        ) {
            return res.status(400).json({
                error: 'Invalid parameters. Expected: { startLocation: {lat, lng}, endLocation: {lat, lng} }'
            });
        }

        const results = findAllRoutes(
            transitGraph, startLocation, endLocation, Boolean(chingchiEnabled)
        );
        return res.status(200).json(results);

    } catch (error) {
        console.error('[/calculate-route]', error.message);
        return res.status(500).json({ error: 'Failed to calculate route: ' + error.message });
    }
});

// ── GET /location/autocomplete ────────────────────────────────────────────────
// Query:   ?query=<user input>
// Returns: Array<{ description, placeId, main_text, secondary_text }>
//
// This is a thin server-side proxy so the Maps API key never ships in the app.
app.get('/location/autocomplete', async (req, res) => {
    const { query } = req.query;
    if (!query || !query.trim()) {
        return res.status(200).json([]);
    }

    const apiKey = getMapsApiKey();
    if (!apiKey) {
        return res.status(503).json({ error: 'Maps API key not configured on server.' });
    }

    try {
        const params = new URLSearchParams({
            input: query.trim(),
            key: apiKey,
            // Bias results toward Lahore (lat,lng) within 50 km
            location: '31.5204,74.3587',
            radius: '50000',
            components: 'country:pk',
        });
        const url = `https://maps.googleapis.com/maps/api/place/autocomplete/json?${params}`;
        const data = await fetchJson(url);

        if (data.status !== 'OK' && data.status !== 'ZERO_RESULTS') {
            console.error('[/location/autocomplete] Places API error:', data.status, data.error_message);
            return res.status(502).json({ error: `Places API returned: ${data.status}` });
        }

        const suggestions = (data.predictions || []).map(p => ({
            description:    p.description,
            placeId:        p.place_id,
            main_text:      p.structured_formatting?.main_text ?? p.description,
            secondary_text: p.structured_formatting?.secondary_text ?? '',
        }));

        return res.status(200).json(suggestions);

    } catch (error) {
        console.error('[/location/autocomplete]', error.message);
        return res.status(500).json({ error: 'Failed to fetch autocomplete suggestions.' });
    }
});

// ── GET /location/place-details ───────────────────────────────────────────────
// Query:   ?placeId=<Google place_id>
// Returns: { name, lat, lng }
app.get('/location/place-details', async (req, res) => {
    const { placeId } = req.query;
    if (!placeId) {
        return res.status(400).json({ error: 'Missing required query param: placeId' });
    }

    const apiKey = getMapsApiKey();
    if (!apiKey) {
        return res.status(503).json({ error: 'Maps API key not configured on server.' });
    }

    try {
        const params = new URLSearchParams({
            place_id: placeId,
            key:      apiKey,
            fields:   'name,geometry',
        });
        const url = `https://maps.googleapis.com/maps/api/place/details/json?${params}`;
        const data = await fetchJson(url);

        if (data.status !== 'OK') {
            console.error('[/location/place-details] Places API error:', data.status);
            return res.status(502).json({ error: `Places API returned: ${data.status}` });
        }

        const location = data.result.geometry.location;
        return res.status(200).json({
            name: data.result.name,
            lat:  location.lat,
            lng:  location.lng,
        });

    } catch (error) {
        console.error('[/location/place-details]', error.message);
        return res.status(500).json({ error: 'Failed to fetch place details.' });
    }
});

// ── GET /routes/:type ─────────────────────────────────────────────────────────
// Fetch all routes for a transit mode from Firestore.
app.get('/routes/:type', async (req, res) => {
    try {
        const routeType = req.params.type;
        const db = admin.firestore();
        const snapshot = await db.collection('routes').where('mode', '==', routeType).get();

        if (snapshot.empty) return res.status(200).json([]);

        const data = [];
        snapshot.forEach(doc => data.push({ id: doc.id, ...doc.data() }));
        return res.status(200).json(data);

    } catch (error) {
        console.error('[/routes/:type]', error.message);
        return res.status(500).json({ error: 'Failed to fetch routes.' });
    }
});

// ── POST /chinchi/calculate-fare ──────────────────────────────────────────────
// Body:    { origin: {lat, lng}, destination: {lat, lng} }
// Returns: { distanceKm, fare }
app.post('/chinchi/calculate-fare', (req, res) => {
    try {
        const { origin, destination } = req.body;
        if (
            !origin || !destination ||
            origin.lat == null || origin.lng == null ||
            destination.lat == null || destination.lng == null
        ) {
            return res.status(400).json({
                error: 'Invalid parameters. Expected: { origin: {lat, lng}, destination: {lat, lng} }'
            });
        }

        const distanceKm = haversineDistance(origin, destination);
        // Rs.30 minimum + Rs.10 per km
        const fare = Math.round(Math.max(30, distanceKm * 10));
        return res.status(200).json({ distanceKm: Math.round(distanceKm * 100) / 100, fare });

    } catch (error) {
        console.error('[/chinchi/calculate-fare]', error.message);
        return res.status(500).json({ error: 'Failed to calculate fare.' });
    }
});

module.exports = app;
