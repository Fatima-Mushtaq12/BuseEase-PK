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
// Speedo is the reference (1.0). Higher = more expensive per km used.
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
            // Add a small fixed penalty for walking transfers to prefer fewer transfers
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

const dijkstra = (graph, startId, endId, strategy) => {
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
            const edgeWeight = getEdgeWeight(neighbor, strategy);
            const alt = dist[currentId] + edgeWeight;
            if (alt < dist[neighbor.node]) {
                dist[neighbor.node] = alt;
                prev[neighbor.node] = {
                    node: currentId,
                    line: neighbor.line,
                    type: neighbor.type,
                    weight: neighbor.weight, // always raw km distance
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

const findAllRoutes = (graph, startLoc, endLoc, chingchiEnabled = true) => {
    const startStationInfo = graph.getNearestStation(startLoc.lat, startLoc.lng);
    const endStationInfo = graph.getNearestStation(endLoc.lat, endLoc.lng);

    if (!startStationInfo.nearestNode || !endStationInfo.nearestNode) {
        throw new Error("Could not find nearby transit stations.");
    }

    const startId = startStationInfo.nearestNode.id;
    const endId = endStationInfo.nearestNode.id;

    // If origin and destination map to the same station, return a direct trip
    if (startId === endId) {
        const directRoute = buildDirectRoute(startLoc, endLoc, chingchiEnabled);
        return { fastest: directRoute, shortest: directRoute, cheapest: directRoute };
    }

    const results = {};
    for (const strategy of ['fastest', 'shortest', 'cheapest']) {
        const prev = dijkstra(graph, startId, endId, strategy);
        const path = reconstructPath(graph, prev, startId, endId);
        if (path && path.length > 0) {
            results[strategy] = processFinalRoute(
                path, startLoc, startStationInfo, endLoc, endStationInfo, chingchiEnabled
            );
        }
    }

    return results;
};

const buildDirectRoute = (startLoc, endLoc, chingchiEnabled) => {
    const distKm = haversineDistance(startLoc, endLoc);
    const segments = [];

    if (chingchiEnabled && distKm > 0.5) {
        const t = (distKm / 20) * 60;
        segments.push({
            type: 'Chingchi', line: 'Chingchi',
            from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
            to:   { lat: endLoc.lat,   lng: endLoc.lng,   name: 'Your Destination' },
            distance_km: distKm, duration_mins: t,
        });
    } else {
        const t = (distKm / 5) * 60;
        segments.push({
            type: 'Walking', line: 'Walk',
            from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
            to:   { lat: endLoc.lat,   lng: endLoc.lng,   name: 'Your Destination' },
            distance_km: distKm, duration_mins: t,
        });
    }

    return {
        duration_mins: Math.round(segments[0].duration_mins),
        total_fare_pkr: calculateFare(segments),
        total_distance_km: Math.round(distKm * 10) / 10,
        segments,
    };
};

const processFinalRoute = (path, startLoc, startStationInfo, endLoc, endStationInfo, chingchiEnabled) => {
    const segments = [];
    let durationMins = 0;

    // 1. First-mile: get to the first transit station
    if (startStationInfo.distance > 0.05) {
        if (chingchiEnabled && startStationInfo.distance > 0.5) {
            const t = (startStationInfo.distance / 20) * 60;
            segments.push({
                type: 'Chingchi', line: 'Chingchi',
                from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
                to: startStationInfo.nearestNode,
                distance_km: startStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        } else {
            const t = (startStationInfo.distance / 5) * 60;
            segments.push({
                type: 'Walking', line: 'Walk to Station',
                from: { lat: startLoc.lat, lng: startLoc.lng, name: 'Your Location' },
                to: startStationInfo.nearestNode,
                distance_km: startStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        }
    }

    // 2. Main transit path — collapse consecutive edges on the same line into one segment
    let currentGroup = null;

    for (const step of path) {
        if (step.type === 'Walking') {
            if (currentGroup) {
                segments.push(currentGroup);
                durationMins += currentGroup.duration_mins;
                currentGroup = null;
            }
            const t = (step.distance_km / 5) * 60;
            segments.push({
                type: 'Transfer', line: 'Walking',
                from: step.from, to: step.to,
                distance_km: step.distance_km, duration_mins: t,
            });
            durationMins += t;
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
                    distance_km: step.distance_km, duration_mins: segDuration,
                };
            } else {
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

    // 3. Last-mile: reach the final destination
    if (endStationInfo.distance > 0.05) {
        if (chingchiEnabled && endStationInfo.distance > 0.5) {
            const t = (endStationInfo.distance / 20) * 60;
            segments.push({
                type: 'Chingchi', line: 'Chingchi',
                from: endStationInfo.nearestNode,
                to: { lat: endLoc.lat, lng: endLoc.lng, name: 'Your Destination' },
                distance_km: endStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        } else {
            const t = (endStationInfo.distance / 5) * 60;
            segments.push({
                type: 'Walking', line: 'Walk to Destination',
                from: endStationInfo.nearestNode,
                to: { lat: endLoc.lat, lng: endLoc.lng, name: 'Your Destination' },
                distance_km: endStationInfo.distance, duration_mins: t,
            });
            durationMins += t;
        }
    }

    const totalFare = calculateFare(segments);
    const totalDistance = segments.reduce((sum, s) => sum + (s.distance_km || 0), 0);

    return {
        duration_mins: Math.round(durationMins),
        total_fare_pkr: totalFare,
        total_distance_km: Math.round(totalDistance * 10) / 10,
        segments,
    };
};

// Backward-compat shim used by legacy routes
const findRoute = (graph, startLoc, endLoc) => {
    const results = findAllRoutes(graph, startLoc, endLoc, true);
    return results.shortest || null;
};

module.exports = { findAllRoutes, findRoute };
