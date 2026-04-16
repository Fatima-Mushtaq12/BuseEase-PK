const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

// Initialize admin SDK. Process env variables (FIRESTORE_EMULATOR_HOST) will point it to local emulator if set.
admin.initializeApp({ projectId: 'buseasepk' });

const db = admin.firestore();

const seedData = async () => {
    try {
        console.log("Starting DB seeding...");

        // Load JSON data
        const metroData = JSON.parse(fs.readFileSync(path.join(__dirname, '../assests/data/metro.json'), 'utf8'));
        const orangeLineData = JSON.parse(fs.readFileSync(path.join(__dirname, '../assests/data/orange_line_train.json'), 'utf8'));
        const speedoData = JSON.parse(fs.readFileSync(path.join(__dirname, '../assests/data/speedo.json'), 'utf8'));

        const routesRef = db.collection('routes');
        let batch = db.batch();
        let operationCount = 0;

        const commitBatch = async () => {
            if (operationCount > 0) {
                await batch.commit();
                batch = db.batch();
                operationCount = 0;
            }
        };

        const addRouteToBatch = (mode, routeNo, originalStops) => {
            const stops = [];
            // Add stops with direction_id: 0 (original sequence)
            originalStops.forEach((stop, index) => {
                stops.push({
                    ...stop,
                    direction_id: 0,
                    sequence: index + 1
                });
            });

            // Add stops with direction_id: 1 (reversed sequence)
            const reversedStops = [...originalStops].reverse();
            reversedStops.forEach((stop, index) => {
                stops.push({
                    ...stop,
                    direction_id: 1,
                    sequence: index + 1
                });
            });

            // Make doc ref
            const docId = `${mode}_${routeNo}`.replace(/\s+/g, '_').toLowerCase();
            const docRef = routesRef.doc(docId);
            batch.set(docRef, {
                mode: mode,
                route_no: routeNo,
                stops: stops
            });
            operationCount++;
        };

        // 1. Seed Metro
        addRouteToBatch('metro', 'Metrobus', metroData.stations);

        // 2. Seed Orange Line
        addRouteToBatch('orange_line', 'Orange Line', orangeLineData.stations);

        // 3. Seed Speedo
        if (speedoData.routes) {
            for (const route of speedoData.routes) {
                addRouteToBatch('speedo', route.route_no, route.stops);
            }
        }

        await commitBatch();
        console.log("Database seeded successfully!");
        process.exit(0);

    } catch (error) {
        console.error("Error seeding database:", error);
        process.exit(1);
    }
};

// If run directly
if (require.main === module) {
    seedData();
}

module.exports = seedData;
