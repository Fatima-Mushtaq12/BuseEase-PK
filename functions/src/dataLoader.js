const fs = require('fs');
const path = require('path');
const { haversineDistance } = require('./utils');

const loadData = () => {
    const metroPath = path.join(__dirname, 'data', 'metro.json');
    const orangePath = path.join(__dirname, 'data', 'orange_line_train.json');
    const speedoPath = path.join(__dirname, 'data', 'speedo.json');

    const metroData = JSON.parse(fs.readFileSync(metroPath, 'utf-8'));
    const orangeData = JSON.parse(fs.readFileSync(orangePath, 'utf-8'));
    const speedoData = JSON.parse(fs.readFileSync(speedoPath, 'utf-8'));

    const nodes = {};
    const edges = [];

    const addNode = (id, name, lat, lng, line) => {
        if (!nodes[id]) {
            nodes[id] = { id, name, lat, lng, line };
        }
    };

    const addEdge = (from, to, type, line, distance) => {
        edges.push({ from, to, type, line, weight: distance });
        // Bi-directional
        edges.push({ from: to, to: from, type, line, weight: distance });
    };

    // 1. Process Metro
    for (let i = 0; i < metroData.stations.length; i++) {
        const st = metroData.stations[i];
        const id = `Metro_${st.id}`;
        addNode(id, st.name, st.lat, st.lng, 'Metro');

        if (i > 0) {
            const prevSt = metroData.stations[i - 1];
            const prevId = `Metro_${prevSt.id}`;
            const dist = haversineDistance(
                { lat: prevSt.lat, lng: prevSt.lng },
                { lat: st.lat, lng: st.lng }
            );
            addEdge(prevId, id, 'Transit', 'Metro', dist);
        }
    }

    // 2. Process Orange Line
    for (let i = 0; i < orangeData.stations.length; i++) {
        const st = orangeData.stations[i];
        const id = `Orange_${st.id}`;
        addNode(id, st.name, st.lat, st.lng, 'Orange Line');

        if (i > 0) {
            const prevSt = orangeData.stations[i - 1];
            const prevId = `Orange_${prevSt.id}`;
            const dist = haversineDistance(
                { lat: prevSt.lat, lng: prevSt.lng },
                { lat: st.lat, lng: st.lng }
            );
            addEdge(prevId, id, 'Transit', 'Orange Line', dist);
        }
    }

    // 3. Process Speedo
    speedoData.routes.forEach(route => {
        for (let i = 0; i < route.stops.length; i++) {
            const st = route.stops[i];
            // Create a unique ID for speedo stop on this specific route
            // Speedo stops might exist on multiple routes, so using name + route as ID
            const safeName = st.name.replace(/[^a-zA-Z0-9]/g, '_');
            const id = `Speedo_${route.route_no}_${safeName}`;

            addNode(id, st.name, st.lat, st.lng, `Speedo ${route.route_no}`);

            if (i > 0) {
                const prevSt = route.stops[i - 1];
                const prevSafeName = prevSt.name.replace(/[^a-zA-Z0-9]/g, '_');
                const prevId = `Speedo_${route.route_no}_${prevSafeName}`;
                const dist = haversineDistance(
                    { lat: prevSt.lat, lng: prevSt.lng },
                    { lat: st.lat, lng: st.lng }
                );
                addEdge(prevId, id, 'Transit', `Speedo ${route.route_no}`, dist);
            }
        }
    });

    // 4. Add Walking Transfers (Nodes physically close (< 0.4km) are connected by walking)
    const nodeKeys = Object.keys(nodes);
    for (let i = 0; i < nodeKeys.length; i++) {
        for (let j = i + 1; j < nodeKeys.length; j++) {
            const n1 = nodes[nodeKeys[i]];
            const n2 = nodes[nodeKeys[j]];

            if (n1.line !== n2.line) {
                const dist = haversineDistance(n1, n2);
                if (dist < 0.4) {
                    addEdge(n1.id, n2.id, 'Walking', 'Transfer', dist);
                }
            }
        }
    }

    return { nodes, edges };
};

module.exports = {
    loadData
};
