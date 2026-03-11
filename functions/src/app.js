const express = require('express');
const cors = require('cors');
const Graph = require('./graph');
const { findRoute } = require('./routing');

const app = express();
app.use(cors({ origin: true }));
app.use(express.json());

// Initialize Graph
const transitGraph = new Graph();
try {
    transitGraph.build();
    console.log("Transit graph built successfully!");
} catch (error) {
    console.error("Error building graph:", error);
}

app.post('/calculate-route', (req, res) => {
    try {
        const { startLocation, endLocation } = req.body;

        if (!startLocation || !endLocation || !startLocation.lat || !startLocation.lng || !endLocation.lat || !endLocation.lng) {
            return res.status(400).json({ error: "Invalid location parameters. Required: {startLocation: {lat, lng}, endLocation: {lat, lng}}" });
        }

        const result = findRoute(transitGraph, startLocation, endLocation);
        return res.status(200).json(result);

    } catch (error) {
        console.error("Routing error:", error);
        return res.status(500).json({ error: "Failed to calculate route." });
    }
});

module.exports = app;
