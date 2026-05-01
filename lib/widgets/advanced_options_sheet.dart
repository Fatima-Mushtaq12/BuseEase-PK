import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AdvancedOptionsSheet extends StatefulWidget {
  const AdvancedOptionsSheet({super.key});

  @override
  State<AdvancedOptionsSheet> createState() => _AdvancedOptionsSheetState();
}

class _AdvancedOptionsSheetState extends State<AdvancedOptionsSheet> {
  bool _showMetro = true;
  bool _showOrangeLine = true;
  bool _showSpeedo = true;
  bool _showTicketPrices = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Advanced Options',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.textLight),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'TRANSIT MODES',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          _buildCheckbox(
            'Metrobus',
            _showMetro,
            (val) => setState(() => _showMetro = val!),
          ),
          _buildCheckbox(
            'Orange Line',
            _showOrangeLine,
            (val) => setState(() => _showOrangeLine = val!),
          ),
          _buildCheckbox(
            'Speedo Feeder',
            _showSpeedo,
            (val) => setState(() => _showSpeedo = val!),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Show Ticket Prices',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
              Switch(
                value: _showTicketPrices,
                onChanged: (val) => setState(() => _showTicketPrices = val),
                activeThumbColor: AppTheme.primaryColor,
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Apply Filters',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildCheckbox(
    String title,
    bool value,
    void Function(bool?) onChanged,
  ) {
    return Theme(
      data: ThemeData(
        checkboxTheme: CheckboxThemeData(
          side: const BorderSide(color: AppTheme.borderLight, width: 2),
        ),
      ),
      child: CheckboxListTile(
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, color: AppTheme.textDark),
        ),
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }
}
