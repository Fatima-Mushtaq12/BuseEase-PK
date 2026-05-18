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

// ── Transit graph (lazy init — built on first request, not at module load) ────
let transitGraph = null;
function getGraph() {
    if (!transitGraph) {
        transitGraph = new Graph();
        try {
            transitGraph.build();
            console.log('[app] Transit graph built successfully.');
        } catch (error) {
            console.error('[app] Error building transit graph:', error.message);
            transitGraph = null;
            throw error;
        }
    }
    return transitGraph;
}

// ── Helpers ───────────────────────────────────────────────────────────────────

/**
 * Read the Google Maps API key from the environment.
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

// ── Operating hours (Pakistan Standard Time, UTC+5) ──────────────────────────
// Returns true when the given transit mode is running at the given Date.
const OPERATING_HOURS = {
    'Metro':       { open: 6, close: 22 },  // 6:00 AM – 10:00 PM
    'Orange Line': { open: 6, close: 22 },  // 6:00 AM – 10:00 PM
    'Speedo':      { open: 6, close: 23 },  // 6:00 AM – 11:00 PM
};

const isModeOpen = (modeName, date) => {
    const hours = OPERATING_HOURS[modeName];
    if (!hours) return true; // Chingchi / unknown — always available
    // Convert UTC time to PKT (UTC+5)
    const pktHour = (date.getUTCHours() + 5) % 24;
    const pktMin  = date.getUTCMinutes();
    const minuteOfDay = pktHour * 60 + pktMin;
    return minuteOfDay >= hours.open * 60 && minuteOfDay < hours.close * 60;
};

// ── POST /calculate-route ─────────────────────────────────────────────────────
// Body:    { startLocation: {lat, lng}, endLocation: {lat, lng},
//           chingchiEnabled?: bool, enabledModes?: string[],
//           noWalking?: bool, departureTime?: ISO-8601 string }
// Returns: { fastest: Route, shortest: Route, cheapest: Route, ... }
//          OR { error, closedModes: string[] } when all transit is closed.
app.post('/calculate-route', (req, res) => {
    try {
        const {
            startLocation, endLocation,
            chingchiEnabled = true,
            enabledModes: rawModes,
            noWalking = false,
            departureTime,
        } = req.body;

        if (
            !startLocation || !endLocation ||
            startLocation.lat == null || startLocation.lng == null ||
            endLocation.lat == null   || endLocation.lng == null
        ) {
            return res.status(400).json({
                error: 'Invalid parameters. Expected: { startLocation: {lat, lng}, endLocation: {lat, lng} }'
            });
        }

        // Convert Flutter mode keys to backend mode names
        const modeMap = { metro: 'Metro', speedo: 'Speedo', orange: 'Orange Line', chingchi: 'Chingchi' };
        let backendModes = Array.isArray(rawModes)
            ? rawModes.map(m => modeMap[m]).filter(Boolean)
            : null;

        // ── Operating hours filter ────────────────────────────────────────────
        const depDate = departureTime ? new Date(departureTime) : new Date();
        const closedModes = [];

        if (backendModes) {
            const openModes = backendModes.filter(m => {
                if (isModeOpen(m, depDate)) return true;
                if (m !== 'Chingchi') closedModes.push(m);
                return false;
            });
            backendModes = openModes;
        } else {
            // All modes requested — filter out closed transit modes
            const allTransit = ['Metro', 'Orange Line', 'Speedo'];
            allTransit.forEach(m => {
                if (!isModeOpen(m, depDate)) closedModes.push(m);
            });
        }

        const results = findAllRoutes(
            getGraph(), startLocation, endLocation, Boolean(chingchiEnabled),
            backendModes, Boolean(noWalking)
        );

        // Attach closed-modes info so Flutter can show a notice
        if (closedModes.length > 0) {
            results._closedModes = closedModes;
        }

        return res.status(200).json(results);

    } catch (error) {
        console.error('[/calculate-route]', error.message);
        return res.status(500).json({ error: 'Failed to calculate route: ' + error.message });
    }
});

// ── GET /location/autocomplete ────────────────────────────────────────────────
// Query:   ?query=<user input>
// Returns: Array<{ description, placeId, main_text, secondary_text }>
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

// ── Decode Google-encoded polyline → [[lat, lng], …] ─────────────────────────
const decodePolyline = (encoded) => {
    const points = [];
    let index = 0, lat = 0, lng = 0;
    while (index < encoded.length) {
        let shift = 0, result = 0, b;
        do { b = encoded.charCodeAt(index++) - 63; result |= (b & 0x1f) << shift; shift += 5; } while (b >= 0x20);
        lat += (result & 1) ? ~(result >> 1) : (result >> 1);
        shift = 0; result = 0;
        do { b = encoded.charCodeAt(index++) - 63; result |= (b & 0x1f) << shift; shift += 5; } while (b >= 0x20);
        lng += (result & 1) ? ~(result >> 1) : (result >> 1);
        points.push([lat / 1e5, lng / 1e5]);
    }
    return points;
};

// Strip HTML tags from Google Directions step instructions
const stripHtml = (s) => s.replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim();

// ── GET /directions ───────────────────────────────────────────────────────────
// Query: originLat, originLng, destLat, destLng, mode (driving|walking)
// Returns: { polyline: [[lat,lng],…], steps: [{instruction, distance, duration, maneuver}], duration_text, distance_text }
app.get('/directions', async (req, res) => {
    const { originLat, originLng, destLat, destLng, mode = 'driving' } = req.query;

    if (!originLat || !originLng || !destLat || !destLng) {
        return res.status(400).json({ error: 'Missing parameters: originLat, originLng, destLat, destLng' });
    }

    const apiKey = getMapsApiKey();
    if (!apiKey) return res.status(503).json({ error: 'Maps API key not configured.' });

    try {
        const travelMode = mode === 'walking' ? 'walking' : 'driving';
        const params = new URLSearchParams({
            origin:      `${originLat},${originLng}`,
            destination: `${destLat},${destLng}`,
            mode:        travelMode,
            key:         apiKey,
        });
        const url = `https://maps.googleapis.com/maps/api/directions/json?${params}`;
        const data = await fetchJson(url);

        if (data.status !== 'OK') {
            console.error('[/directions] Directions API error:', data.status, data.error_message);
            return res.status(502).json({ error: `Directions API returned: ${data.status}` });
        }

        const route = data.routes[0];
        const leg   = route.legs[0];

        const points = decodePolyline(route.overview_polyline.points);

        const steps = leg.steps.map(step => ({
            instruction: stripHtml(step.html_instructions),
            distance:    step.distance ? step.distance.text : '',
            duration:    step.duration ? step.duration.text : '',
            maneuver:    step.maneuver || 'straight',
        }));

        return res.status(200).json({
            polyline:      points,
            steps,
            duration_text: leg.duration.text,
            distance_text: leg.distance.text,
        });

    } catch (error) {
        console.error('[/directions]', error.message);
        return res.status(500).json({ error: 'Failed to fetch directions.' });
    }
});

// ── GET /routes/:type ─────────────────────────────────────────────────────────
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
        const fare = Math.round(Math.max(30, distanceKm * 10));
        return res.status(200).json({ distanceKm: Math.round(distanceKm * 100) / 100, fare });

    } catch (error) {
        console.error('[/chinchi/calculate-fare]', error.message);
        return res.status(500).json({ error: 'Failed to calculate fare.' });
    }
});

module.exports = app;
