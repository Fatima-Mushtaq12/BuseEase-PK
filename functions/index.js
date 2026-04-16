const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

const app = require('./src/app');

// Expose the Express app as a single Firebase Cloud Function named 'api'
exports.api = functions.https.onRequest(app);
