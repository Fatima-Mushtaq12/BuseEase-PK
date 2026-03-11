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

    getNearestStation(lat, lng) {
        let minDistance = Infinity;
        let nearestNode = null;

        Object.values(this.nodes).forEach(node => {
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
