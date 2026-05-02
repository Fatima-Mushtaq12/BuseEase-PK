const { loadData } = require('./dataLoader');
const { haversineDistance } = require('./utils');

class Graph {
    constructor() {
        this.nodes = {};
        this.adjacencyList = {};
    }

    build() {
        const { nodes, edges } = loadData();
        this.nodes = nodes;

        Object.keys(nodes).forEach(id => {
            this.adjacencyList[id] = [];
        });

        edges.forEach(edge => {
            this.adjacencyList[edge.from].push({
                node: edge.to,
                weight: edge.weight, // using distance as weight for shortest path
                type: edge.type,
                line: edge.line
            });
        });
    }

    /**
     * Find the nearest transit stop.
     * @param {number} lat
     * @param {number} lng
     * @param {string[]|null} enabledModes - e.g. ['Metro','Speedo']. null = any mode.
     *   Chingchi is not in the graph so it is silently ignored here.
     */
    getNearestStation(lat, lng, enabledModes = null) {
        let minDistance = Infinity;
        let nearestNode = null;

        Object.values(this.nodes).forEach(node => {
            // Filter to enabled transit modes when specified
            if (enabledModes && enabledModes.length > 0) {
                const nodeMode = node.id.startsWith('Metro_')  ? 'Metro'
                               : node.id.startsWith('Orange_') ? 'Orange Line'
                               : node.id.startsWith('Speedo_') ? 'Speedo'
                               : null;
                // Skip nodes whose transit mode is not enabled
                if (nodeMode && !enabledModes.includes(nodeMode)) return;
            }

            const dist = haversineDistance({ lat, lng }, node);
            if (dist < minDistance) {
                minDistance = dist;
                nearestNode = node;
            }
        });

        return { nearestNode, distance: minDistance };
    }
}

module.exports = Graph;
