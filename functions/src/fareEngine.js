const calculateFare = (segments) => {
    let totalFare = 0;
    let hasMetro = false;
    let hasOrange = false;
    let hasSpeedo = false;

    // A simplified fare calculation primarily based on segment type
    for (const segment of segments) {
        if (segment.type === 'Transit') {
            if (segment.line.includes('Metro')) {
                if (!hasMetro) {
                    totalFare += 30; // Flat 30 Rs
                    hasMetro = true;
                }
            } else if (segment.line.includes('Orange')) {
                if (!hasOrange) {
                    // Orange line is technically distance based (25-45). 
                    // For simplicity we will use the maximum block if we don't have cumulative line distance,
                    // or a flat 40 as mentioned in the prompt. Let's use 40.
                    totalFare += 40;
                    hasOrange = true;
                }
            } else if (segment.line.includes('Speedo')) {
                if (!hasSpeedo) {
                    totalFare += 20; // 1 journey is 20
                    hasSpeedo = true;
                }
            }
        } else if (segment.type === 'Chingchi') {
            totalFare += 50; // Flat 50 Rs for Chingchi
        }
    }

    return totalFare;
};

module.exports = {
    calculateFare
};
