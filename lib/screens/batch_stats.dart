import 'dart:math';
import 'package:flutter/material.dart';
import '../services/app_theme.dart';

class BatchStats {
  final int count;
  final double mean;
  final double sd;
  final double min;
  final double max;

  const BatchStats({
    required this.count,
    required this.mean,
    required this.sd,
    required this.min,
    required this.max,
  });

  factory BatchStats.fromLevels(List<double> levels) {
    if (levels.isEmpty) {
      return BatchStats(count: 0, mean: 0, sd: 0, min: 0, max: 0);
    }
    final n = levels.length;
    final mean = levels.reduce((a, b) => a + b) / n;
    var sd = 0.0;
    if (n > 1) {
      final sumSq = levels.fold<double>(0, (acc, v) => acc + (v - mean) * (v - mean));
      sd = sqrt(sumSq / (n - 1));
    }
    return BatchStats(
      count: n,
      mean: mean,
      sd: sd,
      min: levels.reduce((a, b) => a < b ? a : b),
      max: levels.reduce((a, b) => a > b ? a : b),
    );
  }

  bool isOutlier(double value) {
    return count >= 5 && sd > 0 && (value - mean).abs() > 2 * sd;
  }
}

class BatchStatsCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<double> levels;

  const BatchStatsCard({
    super.key,
    required this.title,
    required this.levels,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final s = BatchStats.fromLevels(levels);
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
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF117a4b),
                  ),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
            ],
          ),
          SizedBox(height: 10),
          if (s.count == 0)
            Text(
              'No readings yet.',
              style: TextStyle(color: Colors.grey.shade600),
            )
          else
            Row(
              children: [
                _stat('Mean', s.mean.toStringAsFixed(4)),
                _stat('SD', s.count > 1 ? s.sd.toStringAsFixed(4) : 'need 2+'),
                _stat('Min', s.min.toStringAsFixed(4)),
                _stat('Max', s.max.toStringAsFixed(4)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
