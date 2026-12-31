import 'package:flutter/material.dart';
import '../services/app_theme.dart';
import 'fruit_bands.dart';
import 'fruit_info.dart';

class ResultDetailScreen extends StatelessWidget {
  final Map<String, dynamic> result;

  const ResultDetailScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final fruit = result['fruit'] as String? ?? '';
    final ripeness = result['ripeness'] as String? ?? '';
    final level = (result['level'] as num?)?.toDouble() ?? 0.0;
    final ts = DateTime.parse(result['timestamp'] as String);
    final color = FruitInfo.ripenessColor(ripeness);
    final band = fruitBands[fruit];
    final dateStr = '${ts.month}/${ts.day}/${ts.year}';
    final timeStr = '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(fruit),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                FruitInfo.fruitImage(fruit, 160),
                SizedBox(height: 8),
                Text(
                  ripeness,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color),
                ),
                SizedBox(height: 4),
                Text(
                  '${level.toStringAsFixed(4)} g',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          _infoRow('Date', dateStr),
          _infoRow('Time', timeStr),
          _infoRow('Fruit', fruit),
          SizedBox(height: 20),
          Text(
            'Threshold used',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF117a4b)),
          ),
          SizedBox(height: 8),
          if (band == null)
            Text('No threshold set for this fruit.')
          else ...[
            _BandBar(level: level, band: band),
            SizedBox(height: 12),
            ..._rules(band),
          ],
        ],
      ),
    );
  }

  List<Widget> _rules(FruitBand band) {
    final rows = <Widget>[];
    if (band.min > 0) {
      rows.add(_ruleRow('Below ${band.min.toStringAsFixed(3)} g', band.below));
    }
    rows.add(_ruleRow(
        '${band.min.toStringAsFixed(3)} to ${band.max.toStringAsFixed(3)} g', 'Ripe'));
    rows.add(_ruleRow('Above ${band.max.toStringAsFixed(3)} g', band.above));
    return rows;
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
          ),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _ruleRow(String range, String label) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(range)),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: FruitInfo.ripenessColor(label),
            ),
          ),
        ],
      ),
    );
  }
}

class _BandBar extends StatelessWidget {
  final double level;
  final FruitBand band;

  const _BandBar({required this.level, required this.band});

  @override
  Widget build(BuildContext context) {
    final scale = [0.8, level * 1.2, band.max * 1.2].reduce((a, b) => a > b ? a : b);
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        double x(double v) => (v / scale).clamp(0.0, 1.0) * w;
        final left = x(band.min);
        final right = x(band.max);
        final marker = x(level);
        return SizedBox(
          height: 36,
          child: Stack(
            children: [
              Positioned(
                top: 12,
                left: 0,
                width: left,
                child: Container(
                  height: 12,
                  color: FruitInfo.ripenessColor(band.below),
                ),
              ),
              Positioned(
                top: 12,
                left: left,
                width: right - left,
                child: Container(
                  height: 12,
                  color: FruitInfo.ripenessColor('Ripe'),
                ),
              ),
              Positioned(
                top: 12,
                left: right,
                right: 0,
                child: Container(
                  height: 12,
                  color: FruitInfo.ripenessColor(band.above),
                ),
              ),
              Positioned(
                top: 4,
                left: (marker - 1.5).clamp(0.0, w - 3),
                child: Container(width: 3, height: 28, color: Colors.black87),
              ),
            ],
          ),
        );
      },
    );
  }
}
