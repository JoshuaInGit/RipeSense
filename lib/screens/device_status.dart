import 'package:flutter/material.dart';
import '../services/bluetooth_service.dart';

class FloatingDeviceStatus extends StatefulWidget {
  const FloatingDeviceStatus({super.key});

  static final ValueNotifier<int> _outsideTap = ValueNotifier<int>(0);

  static void collapse() => _outsideTap.value++;

  @override
  State<FloatingDeviceStatus> createState() => _FloatingDeviceStatusState();
}

class _FloatingDeviceStatusState extends State<FloatingDeviceStatus> {
  final BluetoothService _bt = BluetoothService();
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    FloatingDeviceStatus._outsideTap.addListener(_onOutsideTap);
  }

  @override
  void dispose() {
    FloatingDeviceStatus._outsideTap.removeListener(_onOutsideTap);
    super.dispose();
  }

  void _onOutsideTap() {
    if (_expanded && mounted) setState(() => _expanded = false);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      right: 12,
      child: ListenableBuilder(
        listenable: _bt,
        builder: (context, _) {
          if (!_bt.isConnected) return const SizedBox.shrink();
          final pct = _bt.batteryPercent;
          final color = pct == null
              ? Colors.grey.shade700
              : pct >= 60
                  ? Colors.green.shade700
                  : pct >= 20
                      ? Colors.orange.shade800
                      : Colors.red.shade700;
          return Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(
                  horizontal: _expanded ? 14 : 10,
                  vertical: _expanded ? 10 : 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(_expanded ? 16 : 14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.battery_std, size: _expanded ? 20 : 16, color: color),
                        const SizedBox(width: 4),
                        Text(
                          pct == null ? '--%' : '$pct%',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w700,
                            fontSize: _expanded ? 16 : 13,
                          ),
                        ),
                      ],
                    ),
                    if (_expanded) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Device 1: ON',
                        style: TextStyle(
                          color: Colors.green.shade800,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
