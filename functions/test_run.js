const { findRoute } = require('./src/routing');
const Graph = require('./src/graph');

const graph = new Graph();
graph.build();

console.log("Graph built. Nodes:", Object.keys(graph.nodes).length);

// Test 1: Kalma Chowk to Railway Station
const startLocation = { lat: 31.5120, lng: 74.3445 };
const endLocation = { lat: 31.5794, lng: 74.3373 };

const result = findRoute(graph, startLocation, endLocation);
console.log("\n--- Standard Transit Route ---");
console.log(JSON.stringify(result, null, 2));

// Test 2: Injected Chingchi
const chingchiTestStart = { lat: 31.5120, lng: 74.3445 };
const chingchiTestEnd = { lat: 31.6000, lng: 74.4500 }; // Far away
const result2 = findRoute(graph, chingchiTestStart, chingchiTestEnd);
console.log("\n--- Chingchi Link Route ---");
console.log(JSON.stringify(result2, null, 2));
