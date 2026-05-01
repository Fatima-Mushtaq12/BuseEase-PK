const admin = require('firebase-admin');
const fs    = require('fs');
const path  = require('path');

// Must be set BEFORE initializeApp so the SDK connects to the local emulator.
process.env.FIRESTORE_EMULATOR_HOST =
    process.env.FIRESTORE_EMULATOR_HOST || 'localhost:8080';

if (!admin.apps.length) {
    admin.initializeApp({ projectId: 'buseasepk' });
}

const db = admin.firestore();

const seedData = async () => {
    try {
        console.log('Starting DB seeding...');

        const dataDir = path.join(__dirname, '../assets/data');

        const metroData      = JSON.parse(fs.readFileSync(path.join(dataDir, 'metro.json'), 'utf8'));
        const orangeLineData = JSON.parse(fs.readFileSync(path.join(dataDir, 'orange_line_train.json'), 'utf8'));
        const speedoData     = JSON.parse(fs.readFileSync(path.join(dataDir, 'speedo.json'), 'utf8'));

        const routesRef = db.collection('routes');
        let batch = db.batch();
        let operationCount = 0;

        const flushBatch = async () => {
            if (operationCount > 0) {
                await batch.commit();
                batch = db.batch();
                operationCount = 0;
            }
        };

        const addRoute = async (mode, routeNo, originalStops) => {
            if (!Array.isArray(originalStops) || originalStops.length === 0) return;

            const forward  = originalStops.map((s, i) => ({ ...s, direction_id: 0, sequence: i + 1 }));
            const backward = [...originalStops].reverse().map((s, i) => ({ ...s, direction_id: 1, sequence: i + 1 }));

            const docId  = `${mode}_${routeNo}`.replace(/\s+/g, '_').toLowerCase();
            const docRef = routesRef.doc(docId);

            batch.set(docRef, { mode, route_no: routeNo, stops: [...forward, ...backward] });
            operationCount++;

            // Firestore batches cap at 500 writes — flush early to be safe.
            if (operationCount >= 400) await flushBatch();
        };

        await addRoute('metro',       'Metrobus',    metroData.stations);
        await addRoute('orange_line', 'Orange Line', orangeLineData.stations);

        if (Array.isArray(speedoData.routes)) {
            for (const route of speedoData.routes) {
                await addRoute('speedo', route.route_no, route.stops);
            }
        }

        await flushBatch();
        console.log('Database seeded successfully!');
        process.exit(0);

    } catch (err) {
        console.error('Error seeding database:', err);
        process.exit(1);
    }
};

if (require.main === module) {
    seedData();
}

module.exports = seedData;
