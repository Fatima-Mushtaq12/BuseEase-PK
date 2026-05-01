const fs   = require('fs');
const path = require('path');
const { haversineDistance } = require('./utils');

const DATA_DIR = path.join(__dirname, 'data');

/**
 * Try to read and parse one JSON file.
 * Returns the parsed object, or null if the file is missing or malformed.
 * Logs a warning so the developer always knows what happened.
 */
const readJsonSafe = (filename) => {
    const filePath = path.join(DATA_DIR, filename);
    if (!fs.existsSync(filePath)) {
        console.warn(`[dataLoader] Missing file: ${filePath}`);
        return null;
    }
    try {
        return JSON.parse(fs.readFileSync(filePath, 'utf-8'));
    } catch (err) {
        console.error(`[dataLoader] Failed to parse ${filePath}: ${err.message}`);
        return null;
    }
};

const loadData = () => {
    const metroData  = readJsonSafe('metro.json');
    const orangeData = readJsonSafe('orange_line_train.json');
    const speedoData = readJsonSafe('speedo.json');

    if (!metroData && !orangeData && !speedoData) {
        throw new Error(
            `No transit data files found in ${DATA_DIR}. ` +
            'Copy metro.json, orange_line_train.json, speedo.json into functions/src/data/'
        );
    }

    const nodes = {};
    const edges = [];

    const addNode = (id, name, lat, lng, line) => {
        if (!nodes[id]) nodes[id] = { id, name, lat, lng, line };
    };

    const addEdge = (from, to, type, line, distance) => {
        // Bidirectional transit graph
        edges.push({ from, to,   type, line, weight: distance });
        edges.push({ from: to, to: from, type, line, weight: distance });
    };

    // ── 1. Metro ──────────────────────────────────────────────────────────────
    if (metroData && Array.isArray(metroData.stations)) {
        for (let i = 0; i < metroData.stations.length; i++) {
            const st = metroData.stations[i];
            const id = `Metro_${st.id}`;
            addNode(id, st.name, st.lat, st.lng, 'Metro');

            if (i > 0) {
                const prev   = metroData.stations[i - 1];
                const prevId = `Metro_${prev.id}`;
                addEdge(prevId, id, 'Transit', 'Metro',
                    haversineDistance(prev, st));
            }
        }
    } else {
        console.warn('[dataLoader] metro.json missing or has no stations array.');
    }

    // ── 2. Orange Line ────────────────────────────────────────────────────────
    if (orangeData && Array.isArray(orangeData.stations)) {
        for (let i = 0; i < orangeData.stations.length; i++) {
            const st = orangeData.stations[i];
            const id = `Orange_${st.id}`;
            addNode(id, st.name, st.lat, st.lng, 'Orange Line');

            if (i > 0) {
                const prev   = orangeData.stations[i - 1];
                const prevId = `Orange_${prev.id}`;
                addEdge(prevId, id, 'Transit', 'Orange Line',
                    haversineDistance(prev, st));
            }
        }
    } else {
        console.warn('[dataLoader] orange_line_train.json missing or has no stations array.');
    }

    // ── 3. Speedo Feeder Routes ───────────────────────────────────────────────
    // speedo.json structure: { routes: [ { route_no, stops: [{name,lat,lng}] } ] }
    if (speedoData && Array.isArray(speedoData.routes)) {
        for (const route of speedoData.routes) {
            if (!Array.isArray(route.stops)) continue;
            const routeNo = route.route_no || 'Unknown';

            for (let i = 0; i < route.stops.length; i++) {
                const st       = route.stops[i];
                const safeName = st.name.replace(/[^a-zA-Z0-9]/g, '_');
                const id       = `Speedo_${routeNo}_${safeName}`;
                addNode(id, st.name, st.lat, st.lng, `Speedo ${routeNo}`);

                if (i > 0) {
                    const prev       = route.stops[i - 1];
                    const prevSafe   = prev.name.replace(/[^a-zA-Z0-9]/g, '_');
                    const prevId     = `Speedo_${routeNo}_${prevSafe}`;
                    addEdge(prevId, id, 'Transit', `Speedo ${routeNo}`,
                        haversineDistance(prev, st));
                }
            }
        }
    } else {
        console.warn('[dataLoader] speedo.json missing or has no routes array.');
    }

    // ── 4. Walking transfers (nodes on different lines within 400 m) ──────────
    const nodeKeys = Object.keys(nodes);
    for (let i = 0; i < nodeKeys.length; i++) {
        for (let j = i + 1; j < nodeKeys.length; j++) {
            const n1 = nodes[nodeKeys[i]];
            const n2 = nodes[nodeKeys[j]];
            if (n1.line === n2.line) continue;
            const dist = haversineDistance(n1, n2);
            if (dist < 0.4) {
                addEdge(n1.id, n2.id, 'Walking', 'Transfer', dist);
            }
        }
    }

    console.log(`[dataLoader] Loaded ${Object.keys(nodes).length} nodes, ${edges.length} edges.`);
    return { nodes, edges };
};

module.exports = { loadData };
