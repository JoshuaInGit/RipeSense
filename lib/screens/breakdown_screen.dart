import 'dart:math';
import 'package:flutter/material.dart';
import '../services/app_theme.dart';
import 'fruit_bands.dart';
import 'fruit_info.dart';

Color get _ink => AppColors.ink;
Color get _muted => AppColors.muted;
Color _tint = Color(0xFF117A4B);

class BreakdownScreen extends StatelessWidget {
  final String fruit;
  final double level;
  final String ripeness;
  final List<double> peaks;
  final List<List<int>> rawBlock;
  final double? deviceAmp;

  const BreakdownScreen({
    super.key,
    required this.fruit,
    required this.level,
    required this.ripeness,
    required this.peaks,
    required this.rawBlock,
    required this.deviceAmp,
  });

  static final double _coeff = 2 * cos(2 * pi * 300 / 1600);

  static List<double> _amps(List<List<int>> raw) {
    final n = raw.length;
    final amps = <double>[];
    for (var a = 0; a < 3; a++) {
      double s1 = 0;
      double s2 = 0;
      for (final sample in raw) {
        final s0 = sample[a] * 0.0039 + _coeff * s1 - s2;
        s2 = s1;
        s1 = s0;
      }
      var p = s1 * s1 + s2 * s2 - _coeff * s1 * s2;
      if (p < 0) p = 0;
      amps.add(2 * sqrt(p) / n);
    }
    amps.add(sqrt(amps[0] * amps[0] + amps[1] * amps[1] + amps[2] * amps[2]));
    return amps;
  }

  static List<List<double>> _running(List<List<int>> raw, int axis) {
    final rows = <List<double>>[];
    double s1 = 0;
    double s2 = 0;
    for (final sample in raw) {
      final v = sample[axis] * 0.0039;
      final s0 = v + _coeff * s1 - s2;
      rows.add([v, s0]);
      s2 = s1;
      s1 = s0;
    }
    return rows;
  }

  String _g(int counts) => (counts * 0.0039).toStringAsFixed(3);

  @override
  Widget build(BuildContext context) {
    final color = FruitInfo.ripenessColor(ripeness);
    final band = fruitBands[fruit];
    final hasRaw = rawBlock.isNotEmpty;
    final amps = hasRaw ? _amps(rawBlock) : <double>[];
    final sum = peaks.fold<double>(0, (a, b) => a + b);
    final shown = min(5, rawBlock.length);
    final xRows = hasRaw ? _running(rawBlock, 0) : <List<double>>[];
    final matches = hasRaw && deviceAmp != null && (amps[3] - deviceAmp!).abs() < 0.0005;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('How this was calculated')),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          _card(
            context,
            'Result',
            null,
            [
              Text(
                '$fruit · $ripeness',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color),
              ),
              SizedBox(height: 4),
              Text(
                'Final level: ${level.toStringAsFixed(4)} g',
                style: TextStyle(fontSize: 15, color: _muted),
              ),
            ],
          ),
          SizedBox(height: 12),
          _card(
            context,
            'Step 1: Counts to g',
            'The ADXL345 reports one whole number per axis (counts). The app multiplies each count by 0.0039 to get g. '
                '0.0039 g per count is the sensor\'s scale in full-resolution mode, from its datasheet.',
            [
              Text('Formula:  g = counts × 0.0039', style: TextStyle(fontSize: 14, color: _ink)),
              SizedBox(height: 8),
              if (!hasRaw)
                Text('No raw data received. Flash device firmware v6.', style: TextStyle(color: _muted))
              else ...[
                _tableRow(['#', 'x counts → g', 'y counts → g', 'z counts → g'], header: true),
                for (var i = 0; i < shown; i++)
                  _tableRow([
                    '${i + 1}',
                    '${rawBlock[i][0]} → ${_g(rawBlock[i][0])}',
                    '${rawBlock[i][1]} → ${_g(rawBlock[i][1])}',
                    '${rawBlock[i][2]} → ${_g(rawBlock[i][2])}',
                  ]),
                SizedBox(height: 4),
                Text('Showing first $shown of ${rawBlock.length} samples', style: TextStyle(fontSize: 12, color: _muted)),
              ],
            ],
          ),
          SizedBox(height: 12),
          _card(
            context,
            'Step 2: Running 300 Hz filter (x axis)',
            'The filter keeps the two previous values (s1 and s2). Each new sample updates them. '
                'The coefficient 0.7654 = 2 × cos(2π × 300 ÷ 1600), fixed for 300 Hz at a 1600 Hz sample rate. '
                'The y and z axes use the same steps.',
            [
              Text(
                'Formula:  new s = input g + ${_coeff.toStringAsFixed(4)} × s1 − s2',
                style: TextStyle(fontSize: 14, color: _ink),
              ),
              SizedBox(height: 8),
              if (!hasRaw)
                Text('No raw data.', style: TextStyle(color: _muted))
              else ...[
                _tableRow(['#', 'input g', 'new s'], header: true),
                for (var i = 0; i < min(5, xRows.length); i++)
                  _tableRow([
                    '${i + 1}',
                    xRows[i][0].toStringAsFixed(3),
                    xRows[i][1].toStringAsFixed(4),
                  ]),
                SizedBox(height: 4),
                Text(
                  'Showing first ${min(5, xRows.length)} of ${rawBlock.length} samples',
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
              ],
            ],
          ),
          SizedBox(height: 12),
          _card(
            context,
            'Step 3: Strength of the 300 Hz wave in this block',
            'After all 160 samples, s1 and s2 give the strength of the 300 Hz wave on each axis. '
                'The three axes are combined the same way a 3D length is calculated. '
                'The device calculates this on the board. The phone repeats it from the raw counts to check.',
            [
              Text(
                'Formula per axis:  power = s1² + s2² − 0.7654 × s1 × s2',
                style: TextStyle(fontSize: 14, color: _ink),
              ),
              Text(
                'amplitude = 2 × √power ÷ 160',
                style: TextStyle(fontSize: 14, color: _ink),
              ),
              Text(
                'combined = √(x² + y² + z²)',
                style: TextStyle(fontSize: 14, color: _ink),
              ),
              SizedBox(height: 8),
              if (!hasRaw)
                Text('No raw data.', style: TextStyle(color: _muted))
              else ...[
                _valueRow('x amplitude', '${amps[0].toStringAsFixed(4)} g'),
                _valueRow('y amplitude', '${amps[1].toStringAsFixed(4)} g'),
                _valueRow('z amplitude', '${amps[2].toStringAsFixed(4)} g'),
                _valueRow('Combined (phone)', '${amps[3].toStringAsFixed(4)} g'),
                _valueRow(
                  'Device calculated',
                  deviceAmp == null ? '-' : '${deviceAmp!.toStringAsFixed(4)} g',
                ),
                SizedBox(height: 6),
                Text(
                  deviceAmp == null
                      ? ''
                      : matches
                          ? 'Match: the device value comes from this raw data.'
                          : 'Mismatch: check the firmware.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: matches ? Color(0xFF2E7D32) : Color(0xFFC62828),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 12),
          _card(
            context,
            'Step 4: Group peaks',
            'Every 0.5 s (5 blocks), the largest block strength is kept as one peak. Peaks below 0.03 g are ignored.',
            [
              if (peaks.isEmpty)
                Text('No peaks received.', style: TextStyle(color: _muted))
              else
                for (var i = 0; i < peaks.length; i++)
                  _valueRow('Peak ${i + 1}', '${peaks[i].toStringAsFixed(4)} g'),
            ],
          ),
          SizedBox(height: 12),
          _card(
            context,
            'Step 5: Average of the peaks',
            'The average of all peaks in the beep. This is the level the app received in the RESULT line.',
            [
              Text(
                'Formula:  average = (p1 + p2 + … + pn) ÷ n',
                style: TextStyle(fontSize: 14, color: _ink),
              ),
              SizedBox(height: 8),
              Text(
                peaks.isEmpty
                    ? 'No peaks, so no average.'
                    : '(${sum.toStringAsFixed(4)}) ÷ ${peaks.length} = ${level.toStringAsFixed(4)} g',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink),
              ),
            ],
          ),
          SizedBox(height: 12),
          _card(
            context,
            'Step 6: Compare with the ripe range',
            'The app compares the average to the fruit\'s range from the firmware thresholds.',
            [
              if (band == null)
                Text('No threshold set for this fruit.', style: TextStyle(color: _muted))
              else ...[
                _valueRow('Ripe range', '${band.min.toStringAsFixed(3)} to ${band.max.toStringAsFixed(3)} g'),
                _valueRow('Your average', '${level.toStringAsFixed(4)} g'),
                SizedBox(height: 6),
                Text(
                  level < band.min
                      ? 'Below the ripe range, so it is labelled ${band.below}.'
                      : level > band.max
                          ? 'Above the ripe range, so it is labelled ${band.above}.'
                          : 'Inside the ripe range, so it is labelled Ripe.',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
    String title,
    String? info,
    List<Widget> children,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _tint),
                ),
              ),
              if (info != null)
                _infoButton(context, title, info),
            ],
          ),
          SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _infoButton(BuildContext context, String title, String body) {
    return IconButton(
      icon: Icon(Icons.help_outline, size: 20, color: _muted),
      visualDensity: VisualDensity.compact,
      tooltip: 'Where this comes from',
      onPressed: () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableRow(List<String> cells, {bool header = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          for (final c in cells)
            Expanded(
              child: Text(
                c,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: header ? FontWeight.w700 : FontWeight.w400,
                  color: header ? _muted : _ink,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _valueRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 14, color: AppColors.label)),
          ),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
        ],
      ),
    );
  }
}
