# BusEasePK

A Flutter-based public transit journey planner for Lahore, Pakistan. Supports Metro Bus, Speedo Bus, Orange Line, and Chingchi Rickshaw (last-mile).

---

## Features

- **Journey Planner** — Plan routes between any two locations in Lahore
- **Multiple transport modes** — Metro Bus, Speedo, Orange Line, Chingchi
- **Smart filters** — No walking (Chingchi replaces walks), walk time limits, mode selection
- **Journey Details** — Step-by-step timeline with intermediate stops, departure times, fare
- **Interactive Map** — Per-segment colored polylines (Google Maps)
- **Earlier / Later** — Browse departures with 10 PM end-of-service cutoff
- **Favourites** — Save frequent journeys
- **GPS location** — Use current location as origin or destination

---

## Prerequisites

| Tool | Version |
|---|---|
| Flutter | 3.x (stable) |
| Dart | 3.x |
| Node.js | 18+ |
| Google Maps API key | Required (Maps JS + Places APIs enabled) |

---

## Setup

### 1. Clone the repository

```bash
git clone https://github.com/Fatima-Mushtaq12/BuseEase-PK.git
cd BuseEase-PK
```

### 2. Install Flutter dependencies

```bash
flutter pub get
```

### 3. Install backend dependencies

```bash
cd functions
npm install
cd ..
```

### 4. Add your Google Maps API key

Open `web/index.html` and replace `YOUR_API_KEY` in the Google Maps script tag:

```html
<script src="https://maps.googleapis.com/maps/api/js?key=YOUR_API_KEY"></script>
```

Also set your key in `lib/config/app_config.dart` if required for the Places autocomplete API.

---

## Running the App

You need **two terminal windows** running simultaneously.

### Terminal 1 — Start the backend server

```bash
node functions/dev_server.js
```

You should see:
```
Server running on port 5001
```

Leave this running. The backend provides route calculation and location search APIs.

### Terminal 2 — Run the Flutter app

**Option A — Run directly in Chrome (recommended for development):**

```bash
flutter run -d chrome
```

**Option B — Build and serve (use this after any code changes):**

```bash
# Build the web app
flutter build web --dart-define=BACKEND_ENV=emulator --dart-define=FIREBASE_PROJECT_ID=buseasepk

# Serve the built files
cd build/web
python -m http.server 3000
```

Then open `http://localhost:3000` in Chrome.

> **Important:** After making any code changes, re-run `flutter build web ...` and hard-refresh the browser (`Ctrl+Shift+R`) to clear the cache.

---

## Project Structure

```
busease_pk/
├── lib/
│   ├── screens/
│   │   ├── home_screen.dart             # Journey planner (main tab)
│   │   ├── journey_results_screen.dart  # Route options list
│   │   ├── timeline_screen.dart         # Step-by-step journey detail + map
│   │   ├── search_location_screen.dart  # Location search with GPS
│   │   ├── favourites_screen.dart       # Saved journeys/stops
│   │   ├── map_explorer_screen.dart     # Map explore tab
│   │   └── profile_screen.dart          # User profile tab
│   ├── services/
│   │   ├── routing_service.dart         # Calls backend route API
│   │   ├── location_service.dart        # Google Places autocomplete
│   │   └── storage_service.dart         # Local favourites/recents storage
│   ├── theme/
│   │   └── app_theme.dart               # Colors and styles
│   └── widgets/
│       ├── main_drawer.dart
│       └── chingchi_suggestion.dart
├── functions/
│   ├── dev_server.js                    # Local Express server (port 5001)
│   └── src/
│       ├── app.js                       # API route handlers
│       ├── routing.js                   # Dijkstra route engine
│       ├── graph.js                     # Transit graph builder
│       ├── dataLoader.js                # GTFS/stop data loader
│       └── fareEngine.js                # Fare calculation
└── web/
    └── index.html                       # Google Maps script tag goes here
```

---

## Filter Behaviour

| Filter selection | Result |
|---|---|
| Any walking + Chingchi | Normal routes, Chingchi for first/last mile > 0.5 km |
| No walking + Chingchi | All walking segments replaced by Chingchi |
| No walking + no Chingchi | Only routes with zero walking (usually none) |
| Only Chingchi selected | Direct Chingchi ride, no transit |
| Transit mode deselected | Re-fetches routes without that mode; falls back to Chingchi if no path found |

---

## Backend API (port 5001)

| Endpoint | Method | Description |
|---|---|---|
| `/buseasepk/us-central1/api/calculate-route` | POST | Calculate fastest/shortest/cheapest routes |
| `/buseasepk/us-central1/api/location/autocomplete` | GET | Places autocomplete search |
| `/buseasepk/us-central1/api/location/details` | GET | Place details (lat/lng) |
| `/buseasepk/us-central1/api/chinchi/calculate-fare` | POST | Chingchi fare estimate |
