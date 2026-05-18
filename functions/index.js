const { onRequest } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

admin.initializeApp();

const app = require('./src/app');

// Expose the Express app as a single Cloud Function (Gen 2 / Cloud Run).
// invoker: 'public' allows unauthenticated requests — without this Cloud Run
// returns 403 for every call from the mobile app.
exports.api = onRequest(
    { invoker: 'public', cors: true, timeoutSeconds: 60 },
    app
);
