import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

class BluetoothService extends ChangeNotifier {
  static final BluetoothService _instance = BluetoothService._internal();
  factory BluetoothService() => _instance;
  BluetoothService._internal();

  BluetoothConnection? connection;
  BluetoothDevice? connectedDevice;
  bool isConnected = false;
  bool isConnecting = false;
  int? batteryPercent;

  bool _autoReconnecting = false;
  Timer? _reconnectTimer;
  static const int _maxReconnectAttempts = 5;
  int _reconnectAttempts = 0;

  final StringBuffer _buffer = StringBuffer();
  final StreamController<String> _lineController =
      StreamController<String>.broadcast();

  Stream<String> get onLineReceivedStream => _lineController.stream;
  bool get isAutoReconnecting => _autoReconnecting;

  Future<void> connect(List<BluetoothDevice> devices) async {
    if (isConnected || isConnecting) return;

    isConnecting = true;
    notifyListeners();

    BluetoothDevice? target;
    for (final d in devices) {
      final name = (d.name ?? '').toLowerCase();
      if (name.contains('device1')) {
        target = d;
        break;
      }
    }
    if (target == null) {
      isConnecting = false;
      notifyListeners();
      return;
    }

    await _connectToDevice(target);

    isConnecting = false;
    notifyListeners();
  }

  Future<bool> _connectToDevice(BluetoothDevice device) async {
    try {
      connection = await BluetoothConnection.toAddress(device.address)
          .timeout(const Duration(seconds: 10));

      connection!.input!.listen(
        _onData,
        onDone: _onConnectionLost,
        onError: (_) => _onConnectionLost(),
        cancelOnError: true,
      );

      connectedDevice = device;
      isConnected = true;
      _reconnectAttempts = 0;
      _autoReconnecting = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('BT connect error: $e');
      isConnected = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> send(String line) async {
    if (!isConnected || connection == null) return false;
    try {
      connection!.output.add(Uint8List.fromList(utf8.encode('$line\n')));
      await connection!.output.allSent;
      return true;
    } catch (e) {
      debugPrint('BT send error: $e');
      return false;
    }
  }

  void _onConnectionLost() {
    connection?.dispose();
    connection = null;
    isConnected = false;
    batteryPercent = null;
    notifyListeners();
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_autoReconnecting) return;
    if (connectedDevice == null) return;
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      _autoReconnecting = false;
      _reconnectAttempts = 0;
      notifyListeners();
      return;
    }

    _autoReconnecting = true;
    notifyListeners();

    final delay = Duration(seconds: 2 * (_reconnectAttempts + 1));
    _reconnectAttempts++;

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () async {
      if (connectedDevice == null) return;
      final success = await _connectToDevice(connectedDevice!);
      if (!success && _reconnectAttempts < _maxReconnectAttempts) {
        _autoReconnecting = false;
        _scheduleReconnect();
      }
    });
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _autoReconnecting = false;
    _reconnectAttempts = 0;
    connection?.dispose();
    connection = null;
    connectedDevice = null;
    isConnected = false;
    isConnecting = false;
    batteryPercent = null;
    notifyListeners();
  }

  void _onData(Uint8List data) {
    _buffer.write(String.fromCharCodes(data));
    String buffered = _buffer.toString();
    while (buffered.contains('\n')) {
      final idx = buffered.indexOf('\n');
      final line = buffered.substring(0, idx).trim();
      buffered = buffered.substring(idx + 1);
      _buffer
        ..clear()
        ..write(buffered);

      if (line.startsWith('BATT:')) {
        final pct = int.tryParse(line.substring(5));
        if (pct != null && pct != batteryPercent) {
          batteryPercent = pct;
          notifyListeners();
        }
      }

      if (line.isNotEmpty && line != 'PING') {
        _lineController.add(line);
      }
    }
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _lineController.close();
    disconnect();
    super.dispose();
  }
}

Widget batteryChip(int pct) {
  final c = pct >= 60
      ? Colors.green.shade700
      : pct >= 20
          ? Colors.orange.shade800
          : Colors.red.shade700;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.battery_std, size: 16, color: c),
        const SizedBox(width: 4),
        Text('$pct%', style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    ),
  );
}
