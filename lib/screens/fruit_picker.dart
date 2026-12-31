import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/app_theme.dart';
import '../services/bluetooth_service.dart';
import 'analyze.dart';
import 'database_helper.dart';
import 'fruit_camera.dart';
import 'fruit_info.dart';

const Map<String, Color> _cardColors = {
  'Watermelon': Color(0xFFFCE4E6),
  'Cantaloupe': Color(0xFFFFF3D6),
  'Honeydew': Color(0xFFE3F2D9),
  'Papaya': Color(0xFFFFE3CC),
};

class FruitPickerScreen extends StatefulWidget {
  const FruitPickerScreen({super.key});

  @override
  State<FruitPickerScreen> createState() => _FruitPickerScreenState();
}

class _FruitPickerScreenState extends State<FruitPickerScreen> with WidgetsBindingObserver {
  final BluetoothService _bt = BluetoothService();

  @override
  void initState() {
    super.initState();
    _bt.addListener(_onBt);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryConnectPaired());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tryConnectPaired();
  }

  @override
  void dispose() {
    _bt.removeListener(_onBt);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onBt() {
    if (mounted) setState(() {});
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _tryConnectPaired() async {
    if (!mounted || _bt.isConnected || _bt.isConnecting) return;
    if (!await Permission.bluetoothConnect.isGranted) return;
    final isEnabled = await FlutterBluetoothSerial.instance.isEnabled ?? false;
    if (!isEnabled) return;
    final devices = await FlutterBluetoothSerial.instance.getBondedDevices();
    await _bt.connect(devices);
  }

  Future<void> _openBluetoothSettings() async {
    final statuses = await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.bluetooth,
      Permission.location,
    ].request();
    final allGranted = statuses.values.every((s) => s.isGranted || s.isLimited);
    if (!allGranted) {
      _snack('Bluetooth & Location permissions required.');
      return;
    }
    await FlutterBluetoothSerial.instance.openSettings();
    _snack('Pair Device1_Sensor in Bluetooth settings, then come back to this screen.');
  }

  Future<bool> _historyFull() async {
    final rows = await DatabaseHelper.getAllResults();
    if (rows.length < kMaxHistory) return false;
    if (!mounted) return true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Can't test anymore"),
        content: Text(
            'The history limit is $kMaxHistory results. Delete some results in History to test again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
    return true;
  }

  PageRouteBuilder<void> _testRoute(String fruit) {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 550),
      reverseTransitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, __, ___) => AnalyzeScreen(initialFruit: fruit),
      transitionsBuilder: (_, animation, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );
  }

  Future<void> _go(String fruit) async {
    if (!_bt.isConnected) {
      _snack('Connect to Device 1 first.');
      return;
    }
    if (await _historyFull()) return;
    if (!mounted) return;
    Navigator.of(context).push(_testRoute(fruit));
  }

  Future<void> _useCamera() async {
    final fruit = await identifyFruitFromCamera(context);
    if (fruit != null) await _go(fruit);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final landscape = size.width > size.height;
    final columns = landscape ? 4 : 2;
    final gridWidth = size.width - pad.left - pad.right - 32;
    final cardWidth = (gridWidth - 12 * (columns - 1)) / columns;
    final double aspect;
    if (landscape) {
      final usable = size.height - pad.top - pad.bottom - kToolbarHeight - 150;
      final cardHeight = usable.clamp(110.0, cardWidth / 0.8);
      aspect = cardWidth / cardHeight;
    } else {
      aspect = 0.8;
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Ripe Sense')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16 + pad.left, 12, 16 + pad.right, 24),
        children: [
          _banner(),
          SizedBox(height: landscape ? 10 : 18),
          Text(
            'Select a fruit',
            style: TextStyle(
              fontSize: landscape ? 22 : 30,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a fruit to start a test',
            style: TextStyle(fontSize: 15, color: AppColors.muted),
          ),
          SizedBox(height: landscape ? 10 : 18),
          GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: aspect,
            children: [for (final f in FruitInfo.fruits) _fruitCard(f)],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _useCamera,
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Identify fruit with camera'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ],
      ),
    );
  }

  Widget _banner() {
    final ok = _bt.isConnected;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            ok ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
            color: ok ? Colors.green.shade700 : Colors.red.shade700,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ok ? 'Connected to ${_bt.connectedDevice?.name ?? 'Device1_Sensor'}' : 'Not connected',
              style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
            ),
          ),
          if (!ok)
            TextButton(onPressed: _openBluetoothSettings, child: const Text('Connect')),
        ],
      ),
    );
  }

  Widget _fruitCard(String fruit) {
    final bg = _cardColors[fruit] ?? const Color(0xFFF2F2F2);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _go(fruit),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Hero(
                      tag: 'fruit-$fruit',
                      child: FruitInfo.fruitImage(fruit, 110),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      fruit,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1C1C1E),
                      ),
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0B5A38),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
