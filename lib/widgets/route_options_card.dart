import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RouteOptionsCard extends StatelessWidget {
  final Map<String, dynamic>? destination;
  final List<Map<String, dynamic>> options;
  final Map<String, dynamic>? selectedPlan;
  final Function(Map<String, dynamic>) onSelect;
  final VoidCallback onDirectionsTap;

  const RouteOptionsCard({
    super.key,
    required this.destination,
    required this.options,
    required this.selectedPlan,
    required this.onSelect,
    required this.onDirectionsTap,
  });

  @override
  Widget build(BuildContext context) {
    if (destination == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TO DESTINATION',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textLight,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      destination!['name'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (selectedPlan != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Total Fare: ${selectedPlan!['totalFare']} PKR',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'RECOMMENDED ROUTES',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: options.length,
              itemBuilder: (context, index) {
                final opt = options[index];
                final bool isSelected = selectedPlan == opt;
                final bool isChinchi = opt['mode'] == 'Chinchi';
                
                return GestureDetector(
                  onTap: () => onSelect(opt),
                  child: Container(
                    width: opt['isFallback'] == true ? 240 : 150,
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected ? (opt['color'] as Color).withValues(alpha: 0.05) : Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? (opt['color'] as Color) : Colors.grey[200]!,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isChinchi ? Icons.electric_rickshaw : Icons.directions_bus,
                              size: 16,
                              color: opt['color'] ?? AppTheme.textDark,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              opt['mode'],
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: opt['color'] ?? AppTheme.textDark,
                              ),
                            ),
                            const Spacer(),
                            if (isSelected) const Icon(Icons.check_circle, size: 16, color: AppTheme.primaryColor),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          opt['recommendation'] ?? 'Best transit route',
                          style: const TextStyle(fontSize: 10, color: AppTheme.textDark, fontWeight: FontWeight.w500),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Fare: ${opt['totalFare']} PKR',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDirectionsTap,
                  icon: const Icon(Icons.directions, color: Colors.white, size: 18),
                  label: const Text('Directions'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    // This could open the Journey results or confirm the plan
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Book Trip'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
