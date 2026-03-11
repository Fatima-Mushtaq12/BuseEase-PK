const PriorityQueue = require('./PriorityQueue'); // We will need a simple PQ
const { calculateFare } = require('./fareEngine');
const { haversineDistance } = require('./utils');

const findRoute = (graph, startLoc, endLoc) => {
    const startStationInfo = graph.getNearestStation(startLoc.lat, startLoc.lng);
    const endStationInfo = graph.getNearestStation(endLoc.lat, endLoc.lng);

    if (!startStationInfo.nearestNode || !endStationInfo.nearestNode) {
        throw new Error("Could not find nearby transit stations.");
    }

    const startId = startStationInfo.nearestNode.id;
    const endId = endStationInfo.nearestNode.id;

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

        if (currentId === endId) break; // Found shortest path

        const neighbors = graph.adjacencyList[currentId] || [];
        for (const neighbor of neighbors) {
            // Adding a small penalty for transfers to prefer direct routes
            const penalty = neighbor.type === 'Walking' ? 0.2 : 0;
            const alt = dist[currentId] + neighbor.weight + penalty;

            if (alt < dist[neighbor.node]) {
                dist[neighbor.node] = alt;
                prev[neighbor.node] = {
                    node: currentId,
                    line: neighbor.line,
                    type: neighbor.type,
                    weight: neighbor.weight
                };
                pq.enqueue(neighbor.node, alt);
            }
        }
    }

    // Reconstruct path
    const path = [];
    let u = endId;

    if (prev[u] || u === startId) {
        while (u !== null) {
            if (prev[u]) {
                path.unshift({
                    to: graph.nodes[u],
                    from: graph.nodes[prev[u].node],
                    line: prev[u].line,
                    type: prev[u].type,
                    distance_km: prev[u].weight
                });
            }
            u = prev[u] ? prev[u].node : null;
        }
    }

    return processFinalRoute(path, startLoc, startStationInfo, endLoc, endStationInfo);
};

const processFinalRoute = (path, startLoc, startStationInfo, endLoc, endStationInfo) => {
    const segments = [];
    let durationMins = 0;

    // 1. Walk to start station
    if (startStationInfo.distance > 0.05) {
        const walkTime = (startStationInfo.distance / 5) * 60; // 5 km/h walking speed
        segments.push({
            type: 'Walking',
            line: 'Walk to Station',
            from: startLoc,
            to: startStationInfo.nearestNode,
            distance_km: startStationInfo.distance,
            duration_mins: walkTime
        });
        durationMins += walkTime;
    }

    // 2. Transit Path Processing (Collapse contiguous segments on the same line)
    let currentGroup = null;

    for (const step of path) {
        if (step.type === 'Walking') {
            if (currentGroup) {
                segments.push(currentGroup);
                currentGroup = null;
            }
            // Walking transfer between stations
            const transferTime = (step.distance_km / 5) * 60;
            segments.push({
                type: 'Transfer',
                line: 'Walking',
                from: step.from,
                to: step.to,
                distance_km: step.distance_km,
                duration_mins: transferTime
            });
            durationMins += transferTime;
            continue;
        }

        // Transit segment
        if (!currentGroup || currentGroup.line !== step.line) {
            if (currentGroup) {
                segments.push(currentGroup);
            }
            currentGroup = {
                type: 'Transit',
                line: step.line,
                from: step.from,
                to: step.to,
                distance_km: step.distance_km,
                duration_mins: (step.distance_km / 30) * 60 // average 30 km/h transit
            };
        } else {
            currentGroup.to = step.to;
            currentGroup.distance_km += step.distance_km;
            currentGroup.duration_mins += (step.distance_km / 30) * 60;
        }
    }

    if (currentGroup) {
        segments.push(currentGroup);
    }

    // Add time from segments to total
    for (const s of segments) {
        if (s.type === 'Transit') {
            durationMins += s.duration_mins;
        }
    }

    // 3. Last Mile (Chingchi vs Walk)
    if (endStationInfo.distance > 0.5) {
        // Chingchi injected
        const chingchiTime = (endStationInfo.distance / 20) * 60; // 20 km/h chingchi
        segments.push({
            type: 'Chingchi',
            line: 'Chingchi Link',
            from: endStationInfo.nearestNode,
            to: endLoc,
            distance_km: endStationInfo.distance,
            duration_mins: chingchiTime
        });
        durationMins += chingchiTime;
    } else {
        // Walk final stretch
        const walkTime = (endStationInfo.distance / 5) * 60;
        segments.push({
            type: 'Walking',
            line: 'Walk to Destination',
            from: endStationInfo.nearestNode,
            to: endLoc,
            distance_km: endStationInfo.distance,
            duration_mins: walkTime
        });
        durationMins += walkTime;
    }

    const totalFare = calculateFare(segments);

    return {
        duration_mins: Math.round(durationMins),
        total_fare_pkr: totalFare,
        segments: segments
    };
};

module.exports = {
    findRoute
};
