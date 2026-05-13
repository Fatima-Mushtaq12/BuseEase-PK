// ── Chingchi (rickshaw) distance-based fare ───────────────────────────────────
// Rs. 20 per km, minimum Rs. 20, rounded to nearest Rs. 5
// e.g. 1 km → Rs. 20 | 2 km → Rs. 40 | 2.3 km → Rs. 45 | 3 km → Rs. 60
const getChingchiFare = (distKm) => {
    const raw     = distKm * 20;
    const rounded = Math.round(raw / 5) * 5; // snap to nearest Rs. 5
    return Math.max(20, rounded);
};

// ── Orange Line distance-based fare ──────────────────────────────────────────
// 00–04 km → Rs. 25 | >04–08 km → Rs. 30 | >08–12 km → Rs. 35
// >12–16 km → Rs. 40 | >16–30 km → Rs. 45
const getOrangeFare = (distKm) => {
    if (distKm <= 4)  return 25;
    if (distKm <= 8)  return 30;
    if (distKm <= 12) return 35;
    if (distKm <= 16) return 40;
    return 45;
};

const calculateFare = (segments) => {
    let totalFare = 0;
    let hasMetro  = false;
    let hasOrange = false;
    let hasSpeedo = false;

    for (const segment of segments) {
        if (segment.type === 'Transit') {
            if (segment.line.includes('Metro')) {
                if (!hasMetro) {
                    totalFare += 30; // Metro Bus — flat Rs. 30
                    hasMetro = true;
                }
            } else if (segment.line.includes('Orange')) {
                if (!hasOrange) {
                    // Orange Line — distance-based fare
                    totalFare += getOrangeFare(segment.distance_km || 0);
                    hasOrange = true;
                } else {
                    // Additional Orange Line segments (extended ride) — add incremental fare
                    totalFare += getOrangeFare(segment.distance_km || 0);
                }
            } else if (segment.line.includes('Speedo')) {
                if (!hasSpeedo) {
                    totalFare += 20; // Speedo / Feeder — Rs. 20 per journey
                    hasSpeedo = true;
                }
            }
        } else if (segment.type === 'Chingchi') {
            // Distance-based: Rs. 40 per 6 km, minimum Rs. 20
            totalFare += getChingchiFare(segment.distance_km || 0);
        }
    }

    return totalFare;
};

module.exports = { calculateFare, getOrangeFare, getChingchiFare };
