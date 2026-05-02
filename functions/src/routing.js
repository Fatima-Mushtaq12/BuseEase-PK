const PriorityQueue = require('./PriorityQueue');
const { calculateFare } = require('./fareEngine');
const { haversineDistance } = require('./utils');

// Average cruising speeds per mode (km/h)
const MODE_SPEED = {
    'Metro': 35,
    'Orange Line': 40,
    'Speedo': 25,
    'Walking': 5,
    'Transfer': 5,
    'Chingchi': 20,
};

// Relative fare penalty per km — used only in "cheapest" Dijkstra weight.
const MODE_FARE_WEIGHT = {
    'Metro': 1.5,
    'Orange Line': 2.0,
    'Speedo': 1.0,
    'Walking': 0.0,
    'Transfer': 0.0,
    'Chingchi': 8.0,
};

const getModeKey = (type, line) => {
    if (type === 'Walking') return 'Walking';
    if (!line) return 'Speedo';
    if (line.includes('Orange')) return 'Orange Line';
    if (line.includes('Metro')) return 'Metro';
    if (line.includes('Speedo')) return 'Speedo';
    return 'Speedo';
};

const getEdgeWeight = (neighbor, strategy) => {
    const distKm = neighbor.weight;
    const modeKey = getModeKey(neighbor.type, neighbor.line);

    switch (strategy) {
        case 'fastest': {
            const speed = MODE_SPEED[modeKey] || 25;
            const transferPenalty = neighbor.type === 'Walking' ? 3 : 0;
            return (distKm / speed) * 60 + transferPenalty;
        }
        case 'cheapest': {
            const fareWeight = MODE_FARE_WEIGHT[modeKey] ?? 1.0;
            return distKm * fareWeight;
        }
        case 'shortest':
        default:
            return distKm;
    }
};

const dijkstra = (graph, startId, endId, strategy, enabledModes = null) => {
    const dist = {};
    const prev = {};
    const pq = new PriorityQueue();

    Object.keys(graph.nodes).forEach(nodeId => {
        dist[nodeId] = Infinity;
        prev[nodeId] = null;
    });

    dist[startId] = 0;
    pq.enqueue(startId, 0);

    while (!pq.isEmpty()) {
        const { element: currentId } = pq.dequeue();
        if (currentId === endId) break;

        const neighbors = graph.adjacencyList[currentId] || [];
        for (const neighbor of neighbors) {
            if (enabledModes) {
                const modeKey = getModeKey(neighbor.type, neighbor.line);
                if (modeKey !== 'Walking' && modeKey !== 'Transfer' && !enabledModes.includes(modeKey)) {
                    continue;
                }
            }
            const edgeWeight = getEdgeWeight(neighbor, strategy);
            const alt = dist[currentId] + edgeWeight;
            if (alt < dist[neighbor.node]) {
                dist[neighbor.node] = alt;
                prev[neighbor.node] = {
                    node: currentId,
                    line: neighbor.line,
                    type: neighbor.type,
                    weight: neighbor.weight,
                };
                pq.enqueue(neighbor.node, alt);
            }
        }
    }

    return prev;
};

const reconstructPath = (graph, prev, startId, endId) => {
    if (prev[endId] === null && endId !== startId) return null;

    const path = [];
    let u = endId;

    while (u !== null) {
        if (prev[u]) {
            path.unshift({
                to: graph.nodes[u],
                from: graph.nodes[prev[u].node],
                line: prev[u].line,
                type: prev[u].type,
                distance_km: prev[u].weight,
            });
        }
        u = prev[u] ? prev[u].node : null;
    }

    return path;
};

// Build a direct Chingchi (or walking) route between two coords.
// When chingchiEnabled=true, always uses Chingchi regardless of distance.
const buildDirectRoute = (startLoc, endLoc, chingchiEnabled) => {
    const distKm = haversineDistance(startLoc, endLoc);

    if (chingchiEnabled) {
        const t = (distKm / 20) * 60;
        const seg = {
            type: 'Chingchi', line: 'Chingchi',
            from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
            to:   { lat: endLoc.lat,   lng: endLoc.lng,   name: 'Your Destination' },
            intermediateStops: [],
            distance_km: distKm, duration_mins: t,
        };
        return {
            duration_mins: Math.round(t),
            total_fare_pkr: calculateFare([seg]),
            total_distance_km: Math.round(distKm * 10) / 10,
            segments: [seg],
        };
    }

    const t = (distKm / 5) * 60;
    const seg = {
        type: 'Walking', line: 'Walk',
        from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
        to:   { lat: endLoc.lat,   lng: endLoc.lng,   name: 'Your Destination' },
        intermediateStops: [],
        distance_km: distKm, duration_mins: t,
    };
    return {
        duration_mins: Math.round(t),
        total_fare_pkr: 0,
        total_distance_km: Math.round(distKm * 10) / 10,
        segments: [seg],
    };
};

// noWalking=true: replace all walking/transfer segments with Chingchi (when chingchi enabled)
const processFinalRoute = (path, startLoc, startStationInfo, endLoc, endStationInfo, chingchiEnabled, noWalking = false) => {
    const segments = [];
    let durationMins = 0;

    // ── 1. First-mile ────────────────────────────────────────────────────────
    if (startStationInfo.distance > 0.05) {
        // Use Chingchi when: (a) chingchi enabled AND distance > 0.5km, OR (b) noWalking requested
        if (chingchiEnabled && (startStationInfo.distance > 0.5 || noWalking)) {
            const t = (startStationInfo.distance / 20) * 60;
            segments.push({
                type: 'Chingchi', line: 'Chingchi',
                from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
                to: startStationInfo.nearestNode,
                intermediateStops: [],
                distance_km: startStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        } else {
            const t = (startStationInfo.distance / 5) * 60;
            segments.push({
                type: 'Walking', line: 'Walk to Station',
                from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
                to: startStationInfo.nearestNode,
                intermediateStops: [],
                distance_km: startStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        }
    }

    // ── 2. Transit path ──────────────────────────────────────────────────────
    let currentGroup = null;

    for (const step of path) {
        if (step.type === 'Walking') {
            if (currentGroup) {
                segments.push(currentGroup);
                durationMins += currentGroup.duration_mins;
                currentGroup = null;
            }
            // Replace intermediate walk with Chingchi if noWalking requested
            if (noWalking && chingchiEnabled) {
                const t = (step.distance_km / 20) * 60;
                segments.push({
                    type: 'Chingchi', line: 'Chingchi',
                    from: step.from, to: step.to,
                    intermediateStops: [],
                    distance_km: step.distance_km, duration_mins: t,
                });
                durationMins += t;
            } else {
                const t = (step.distance_km / 5) * 60;
                segments.push({
                    type: 'Transfer', line: 'Walking',
                    from: step.from, to: step.to,
                    intermediateStops: [],
                    distance_km: step.distance_km, duration_mins: t,
                });
                durationMins += t;
            }
        } else {
            const modeKey = getModeKey(step.type, step.line);
            const speed = MODE_SPEED[modeKey] || 25;
            const segDuration = (step.distance_km / speed) * 60;

            if (!currentGroup || currentGroup.line !== step.line) {
                if (currentGroup) {
                    segments.push(currentGroup);
                    durationMins += currentGroup.duration_mins;
                }
                currentGroup = {
                    type: 'Transit', line: step.line,
                    from: step.from, to: step.to,
                    intermediateStops: [],
                    distance_km: step.distance_km, duration_mins: segDuration,
                };
            } else {
                currentGroup.intermediateStops.push(step.from);
                currentGroup.to = step.to;
                currentGroup.distance_km += step.distance_km;
                currentGroup.duration_mins += segDuration;
            }
        }
    }

    if (currentGroup) {
        segments.push(currentGroup);
        durationMins += currentGroup.duration_mins;
    }

    // ── 3. Last-mile ─────────────────────────────────────────────────────────
    if (endStationInfo.distance > 0.05) {
        if (chingchiEnabled && (endStationInfo.distance > 0.5 || noWalking)) {
            const t = (endStationInfo.distance / 20) * 60;
            segments.push({
                type: 'Chingchi', line: 'Chingchi',
                from: endStationInfo.nearestNode,
                to: { lat: endLoc.lat, lng: endLoc.lng, name: 'Your Destination' },
                intermediateStops: [],
                distance_km: endStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        } else {
            const t = (endStationInfo.distance / 5) * 60;
            segments.push({
                type: 'Walking', line: 'Walk to Destination',
                from: endStationInfo.nearestNode,
                to: { lat: endLoc.lat, lng: endLoc.lng, name: 'Your Destination' },
                intermediateStops: [],
                distance_km: endStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        }
    }

    // ── 4. Merge consecutive same-type walk/Chingchi segments ───────────────
    const isWalkType = (t) => t === 'Walking' || t === 'Transfer';
    const merged = [];
    for (const seg of segments) {
        const prev = merged[merged.length - 1];
        const sameWalk     = isWalkType(seg.type) && prev && isWalkType(prev.type);
        const sameChingchi = seg.type === 'Chingchi' && prev && prev.type === 'Chingchi';
        if (sameWalk || sameChingchi) {
            prev.to            = seg.to;
            prev.distance_km  += seg.distance_km;
            prev.duration_mins += seg.duration_mins;
        } else {
            merged.push({ ...seg, intermediateStops: [...(seg.intermediateStops || [])] });
        }
    }

    // ── 5. Drop micro-segments (< 0.5 min walk OR 0-min Chingchi) ────────────
    // A 0-duration Chingchi appears when noWalking replaces a 0-m transfer.
    const noMicro = merged.filter(s => {
        const dur = s.duration_mins || 0;
        if (isWalkType(s.type)   && dur < 0.5) return false;
        if (s.type === 'Chingchi' && dur < 0.5) return false;
        return true;
    });

    const final = [];
    for (const seg of noMicro) {
        const prev = final[final.length - 1];
        if (
            seg.type === 'Transit' && prev &&
            prev.type === 'Transit' && prev.line === seg.line
        ) {
            // Same transit line back-to-back → merge into the previous card
            if (seg.from) prev.intermediateStops.push(seg.from);
            (seg.intermediateStops || []).forEach(s => prev.intermediateStops.push(s));
            prev.to            = seg.to;
            prev.distance_km  += seg.distance_km;
            prev.duration_mins += seg.duration_mins;
        } else {
            final.push(seg);
        }
    }

    const totalFare     = calculateFare(final);
    const totalDistance = final.reduce((sum, s) => sum + (s.distance_km  || 0), 0);
    const totalDuration = final.reduce((sum, s) => sum + (s.duration_mins || 0), 0);

    return {
        duration_mins:      Math.round(totalDuration),
        total_fare_pkr:     totalFare,
        total_distance_km:  Math.round(totalDistance * 10) / 10,
        segments:           final,
    };
};

const findAllRoutes = (graph, startLoc, endLoc, chingchiEnabled = true, enabledModes = null, noWalking = false) => {
    // Chingchi effective flag
    const effectiveChingchi = enabledModes
        ? enabledModes.includes('Chingchi')
        : chingchiEnabled;

    // ── Only Chingchi selected: skip Dijkstra, return direct ride ────────────
    const onlyChingchi = enabledModes &&
        enabledModes.every(m => m === 'Chingchi') &&
        enabledModes.includes('Chingchi');
    if (onlyChingchi) {
        const route = buildDirectRoute(startLoc, endLoc, true);
        return { fastest: route, shortest: route, cheapest: route };
    }

    // Strip Chingchi — it is not a graph node, only a first/last-mile overlay.
    // Pass the remaining transit modes so getNearestStation skips stops on
    // disabled lines and finds the nearest stop the user can actually board.
    const transitModes = enabledModes
        ? enabledModes.filter(m => m !== 'Chingchi')
        : null;

    const startStationInfo = graph.getNearestStation(startLoc.lat, startLoc.lng, transitModes);
    const endStationInfo   = graph.getNearestStation(endLoc.lat,   endLoc.lng,   transitModes);

    if (!startStationInfo.nearestNode || !endStationInfo.nearestNode) {
        throw new Error("Could not find nearby transit stations.");
    }

    const startId = startStationInfo.nearestNode.id;
    const endId = endStationInfo.nearestNode.id;

    // Same station — return direct trip
    if (startId === endId) {
        const route = buildDirectRoute(startLoc, endLoc, effectiveChingchi);
        return { fastest: route, shortest: route, cheapest: route };
    }

    const results = {};

    // ── Multi-modal routes (fastest / shortest / cheapest) ────────────────────
    for (const strategy of ['fastest', 'shortest', 'cheapest']) {
        const prev = dijkstra(graph, startId, endId, strategy, enabledModes);
        const path = reconstructPath(graph, prev, startId, endId);
        if (path && path.length > 0) {
            results[strategy] = processFinalRoute(
                path, startLoc, startStationInfo, endLoc, endStationInfo,
                effectiveChingchi, noWalking
            );
        }
    }

    // ── Per-mode diversity routes ─────────────────────────────────────────────
    // fastest/shortest/cheapest can all end up on the same transit mode (e.g.
    // Speedo), hiding OL or Metro options entirely.  Run Dijkstra once per
    // individual enabled transit mode so each mode gets at least one shot.
    const ALL_TRANSIT = ['Metro', 'Speedo', 'Orange Line'];
    const modesForDiversity = (transitModes && transitModes.length > 0)
        ? transitModes
        : ALL_TRANSIT;

    for (const singleMode of modesForDiversity) {
        const modeFilter = [singleMode];
        const sStart = graph.getNearestStation(startLoc.lat, startLoc.lng, modeFilter);
        const sEnd   = graph.getNearestStation(endLoc.lat,   endLoc.lng,   modeFilter);
        if (!sStart.nearestNode || !sEnd.nearestNode) continue;
        if (sStart.nearestNode.id === sEnd.nearestNode.id) continue;

        const prev = dijkstra(graph, sStart.nearestNode.id, sEnd.nearestNode.id, 'fastest', modeFilter);
        const path = reconstructPath(graph, prev, sStart.nearestNode.id, sEnd.nearestNode.id);
        if (path && path.length > 0) {
            const key = `mode_${singleMode.replace(/\s+/g, '_')}`;
            results[key] = processFinalRoute(
                path, startLoc, sStart, endLoc, sEnd,
                effectiveChingchi, noWalking
            );
        }
    }

    // ── Fallback: no transit path found ──────────────────────────────────────
    if (Object.keys(results).length === 0) {
        if (effectiveChingchi) {
            // Chingchi enabled: direct Chingchi ride
            const route = buildDirectRoute(startLoc, endLoc, true);
            return { fastest: route, shortest: route, cheapest: route };
        }
        // Chingchi disabled but no transit path: show a walking direct route
        // so the user gets some result rather than a hard "no route" error.
        if (!noWalking) {
            const route = buildDirectRoute(startLoc, endLoc, false);
            return { fastest: route, shortest: route, cheapest: route };
        }
        // noWalking + no Chingchi + no transit → genuinely impossible
        return {};
    }

    return results;
};

// Backward-compat shim
const findRoute = (graph, startLoc, endLoc) => {
    const results = findAllRoutes(graph, startLoc, endLoc, true);
    return results.shortest || null;
};

module.exports = { findAllRoutes, findRoute };
