const express = require('express');
const cors = require('cors');
const Graph = require('./graph');
const { findRoute } = require('./routing');
const { haversineDistance } = require('./utils');
const admin = require('firebase-admin');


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

app.get('/routes/:type', async (req, res) => {
    try {
        const routeType = req.params.type;
        const db = admin.firestore();
        const routesRef = db.collection('routes');
        const snapshot = await routesRef.where('mode', '==', routeType).get();
        
        if (snapshot.empty) {
            return res.status(200).json([]);
        }

        const data = [];
        snapshot.forEach(doc => {
            data.push({ id: doc.id, ...doc.data() });
        });

        return res.status(200).json(data);
    } catch (error) {
        console.error("Error fetching routes by mode:", error);
        return res.status(500).json({ error: "Failed to fetch routes." });
    }
});

app.post('/chinchi/calculate-fare', (req, res) => {
    try {
        const { origin, destination } = req.body;
        if (!origin || !destination || !origin.lat || !origin.lng || !destination.lat || !destination.lng) {
            return res.status(400).json({ error: "Invalid location parameters. Required: {origin: {lat, lng}, destination: {lat, lng}}" });
        }

        const distanceKm = haversineDistance(origin, destination);
        const ratePerKm = 10;
        const totalFare = Math.round(distanceKm * ratePerKm);

        return res.status(200).json({ distanceKm, fare: totalFare });
    } catch (error) {
        console.error("Error calculating Chinchi fare:", error);
        return res.status(500).json({ error: "Failed to calculate fare." });
    }
});

module.exports = app;
