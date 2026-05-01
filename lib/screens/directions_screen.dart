import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class DirectionsScreen extends StatelessWidget {
  final String destination;
  final Map<String, dynamic> plan;

  const DirectionsScreen({
    super.key,
    required this.destination,
    required this.plan,
  });

  @override
  Widget build(BuildContext context) {
    final List<dynamic> steps = plan['steps'] ?? [];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF34495E), // TFI Dark Blue/Grey
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Journey Details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // TFI Style Segmented Toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFF34495E),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                   Expanded(
                    child: _buildTab('Journey', true),
                  ),
                  Expanded(
                    child: _buildTab('Map', false),
                  ),
                ],
              ),
            ),
          ),
          
          // Journey overview row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${steps.first['time']} - ${steps.last['time']} (realtime)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  decoration: const BoxDecoration(
                    color: Color(0xFF34495E),
                  ),
                  child: Text(
                    '${plan['duration']} min',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 16, left: 8, right: 16),
              itemCount: steps.length,
              itemBuilder: (context, index) {
                final step = steps[index];
                final bool isLast = index == steps.length - 1;
                final String mode = step['mode']?.toString() ?? 'Walk';
                
                Color stepColor = Colors.grey;
                if (mode == 'Metro') {
                  stepColor = Colors.green;
                } else if (mode == 'Orange') stepColor = Colors.orange;
                else if (mode == 'Speedo') stepColor = Colors.blue;
                else if (mode == 'Chinchi' || mode == 'Chingchi') stepColor = AppTheme.accentColor;

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Time Column
                      SizedBox(
                        width: 70, // Increased from 60
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4, right: 12), // Increased right padding
                          child: Text(
                            step['time'] ?? '',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                      
                      // Timeline Column
                      Column(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black, width: 2),
                            ),
                          ),
                          if (!isLast)
                            Expanded(
                              child: Container(
                                width: 4, // 4px thick line
                                color: stepColor,
                              ),
                            ),
                        ],
                      ),
                      
                      const SizedBox(width: 16),
                      
                      // Content Column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildStepHeader(step, context),
                            if (step['details'] != null)
                              ... (step['details'] as List).map((detail) => Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  detail,
                                  style: TextStyle(
                                    fontSize: 13, 
                                    color: Colors.grey[500],
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              )),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(Map<String, dynamic> step, BuildContext context) {
     final mode = step['mode'];
     final String stopCountText = step['stopCount'] != null ? "${step['stopCount']} stops until exit" : "";
     
     return Column(
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
         Row(
           children: [
             Icon(_getIcon(mode), size: 20, color: mode == 'Walk' ? Colors.grey : AppTheme.primaryColor),
             const SizedBox(width: 8),
             Text(
               step['instruction'],
               style: Theme.of(context).textTheme.titleLarge?.copyWith(
                 fontWeight: FontWeight.bold,
                 fontSize: 16,
               ),
             ),
           ],
         ),
         if (step['platform'] != null && step['platform'].isNotEmpty) ... [
           const SizedBox(height: 4),
           Row(
             children: [
               const SizedBox(width: 28), // Icon width + spacing
               const Icon(Icons.arrow_forward, size: 14, color: AppTheme.textLight),
               const SizedBox(width: 4),
               Text(
                 step['platform'],
                 style: Theme.of(context).textTheme.titleMedium?.copyWith(
                   fontWeight: FontWeight.w600,
                   fontSize: 14,
                   color: AppTheme.textDark,
                 ),
               ),
             ],
           ),
         ],
         if (stopCountText.isNotEmpty) ... [
           const SizedBox(height: 4),
           Row(
             children: [
               const SizedBox(width: 28),
               Text(
                 stopCountText,
                 style: TextStyle(
                   color: Colors.grey[600],
                   fontSize: 13,
                   fontWeight: FontWeight.w400,
                 ),
               ),
             ],
           ),
         ],
       ],
     );
  }

  Widget _buildTab(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF34495E) : Colors.white70,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  IconData _getIcon(String mode) {
    switch (mode) {
      case 'Metro':
      case 'Speedo':
        return Icons.directions_bus;
      case 'Orange':
        return Icons.train;
      case 'Walk':
        return Icons.directions_walk;
      case 'Chinchi':
        return Icons.electric_rickshaw;
      default:
        return Icons.circle;
    }
  }
}
