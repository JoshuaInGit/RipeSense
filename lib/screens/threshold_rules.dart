import 'package:flutter/material.dart';
import '../services/app_theme.dart';
import 'fruit_bands.dart';

class ThresholdRules extends StatelessWidget {
  final String fruit;

  const ThresholdRules({super.key, required this.fruit});

  @override
  Widget build(BuildContext context) {
    final band = fruitBands[fruit];
    if (band == null) return SizedBox.shrink();
    final rows = <Widget>[];
    if (band.min > 0) {
      rows.add(_row('Below ${band.min.toStringAsFixed(3)} g', band.below));
    }
    rows.add(_row(
        '${band.min.toStringAsFixed(3)} to ${band.max.toStringAsFixed(3)} g', 'Ripe'));
    rows.add(_row('Above ${band.max.toStringAsFixed(3)} g', band.above));

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ripeness criteria',
            style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF117a4b)),
          ),
          SizedBox(height: 8),
          ...rows,
        ],
      ),
    );
  }

  Widget _row(String range, String label) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(range)),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: label == 'Ripe'
                  ? Color(0xFF2E7D32)
                  : label == 'Unripe'
                      ? Color(0xFFE08A00)
                      : Color(0xFFC62828),
            ),
          ),
        ],
      ),
    );
  }
}
