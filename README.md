# BusEase PK

A modern, fast, and interactive transit application built with Flutter, focused on real-time routing and dynamic location search in Pakistan.

## Features
- Dynamic Location Search via Google Places API Autocomplete.
- Real-time route mock engine logic via local Node.js server.
- Interactive transit directions UI with timelines, cost approximations, and Chingchi alternatives.

## Getting Started for Developers

### Prerequisites
1. **Flutter SDK** - Ensure Flutter is installed and configured (Java 17/21 compatibility handled in gradle).
2. **Node.js** - Used to run the mock routing server.
3. **Google Maps API Key** - Already integrated for testing.

### Running the App Locally

To run the whole project end-to-end, you need to spin up the mock routing server first, and then the Flutter app.

#### 1. Start the Routing Server
The routing server provides the calculated transit graphs when a user requests directions.
```bash
# From the root of the project
npm install
node local_server.js
```
The server will run on `http://localhost:5001`.

#### 2. Start the Flutter App
Make sure your emulator is running, or a physical device is connected.
```bash
flutter pub get
flutter run
```

*Note: The Flutter app points to `10.0.2.2:5001` which maps to your localhost `5001` port on Android Emulators. If testing on iOS or physical device, update the IP in `lib/services/routing_service.dart`.*
