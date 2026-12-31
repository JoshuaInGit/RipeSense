import 'dart:async';
import 'package:flutter/material.dart';
import '../services/app_theme.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';
import 'database_helper.dart';
import 'fruit_info.dart';
import 'threshold_rules.dart';
import 'fruit_bands.dart';
import 'breakdown_screen.dart';
import 'fruit_camera.dart';
import 'fruit_uses.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/bluetooth_service.dart';

enum AnalyzeStep { selectFruit, sending, waiting, result, error }

int kMaxHistory = 10;
const int kBeepsPerTest = 3;

final FlutterTts _tts = FlutterTts();

class AnalyzeScreen extends StatefulWidget {
  final String? initialFruit;

  const AnalyzeScreen({super.key, this.initialFruit});

  @override
  State<AnalyzeScreen> createState() => _AnalyzeScreenState();
}

class _AnalyzeScreenState extends State<AnalyzeScreen> with WidgetsBindingObserver {
  late BluetoothService _bt;
  StreamSubscription<String>? _sub;
  Timer? _timeout;

  bool _isConnecting = false;
  bool _isConnected = false;
  String _deviceName = '';

  AnalyzeStep _step = AnalyzeStep.selectFruit;
  String? _fruit;
  String _statusText = '';
  String _errorText = '';

  double _resultLevel = 0;
  String _resultRipeness = '';
  final List<double> _batchLevels = [];
  final List<String> _beepLabels = [];
  final List<List<double>> _beepPeaks = [];
  final List<List<List<int>>> _beepRaw = [];
  final List<double?> _beepAmp = [];
  bool _beepDisagreed = false;
  bool _batchDone = false;
  bool _detected = false;
  bool _deviceReady = false;
  List<double> _detailPeaks = [];
  List<List<int>> _rawBlock = [];
  double? _deviceBlockAmp;
  String _liveText = 'Idle';
  Color _liveColor = Colors.grey;

  static Duration _waitTimeout = Duration(seconds: 60);

  @override
  void initState() {
    super.initState();
    _bt = BluetoothService();
    _isConnected = _bt.isConnected;
    _deviceName = _bt.connectedDevice?.name ?? '';
    _bt.addListener(_onBtChanged);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryConnectPaired());
    _sub = _bt.onLineReceivedStream.listen(_onLine);
    _liveText = _isConnected ? 'Idle: select a fruit' : 'Not connected';
    _liveColor = _isConnected ? Colors.green.shade700 : Colors.red.shade700;
    final initial = widget.initialFruit;
    if (initial != null) {
      _fruit = initial;
      _step = AnalyzeStep.sending;
      _statusText = 'Sending fruit selection to Device 1...';
      _liveText = 'Sending fruit to Device 1...';
      _liveColor = Colors.blue.shade700;
      WidgetsBinding.instance.addPostFrameCallback((_) => _sendSelection(initial));
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timeout?.cancel();
    _tts.stop();
    _bt.removeListener(_onBtChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onBtChanged() {
    if (!mounted) return;
    setState(() {
      _isConnected = _bt.isConnected;
      _isConnecting = _bt.isConnecting;
      _deviceName = _bt.connectedDevice?.name ?? '';
      if (!_isConnected) {
        _liveText = 'Disconnected';
        _liveColor = Colors.red.shade700;
      } else if (_step == AnalyzeStep.selectFruit) {
        _liveText = 'Idle: select a fruit';
        _liveColor = Colors.green.shade700;
      }
    });
    if (!_isConnected &&
        (_step == AnalyzeStep.sending || _step == AnalyzeStep.waiting)) {
      _fail('Connection to Device 1 was lost.');
    }
  }

  void _onLine(String line) {
    debugPrint('BT line: $line');
    final upper = line.toUpperCase();

    if (upper.startsWith('PEAKS:')) {
      _rawBlock = [];
      _detailPeaks = line
          .substring(6)
          .split(',')
          .map((e) => double.tryParse(e.trim()) ?? 0.0)
          .toList();
      return;
    }

    if (upper.startsWith('BESTAMP:')) {
      _deviceBlockAmp = double.tryParse(line.substring(8).trim());
      return;
    }

    if (upper.startsWith('RAW:')) {
      final p = line.substring(4).split(',');
      if (p.length == 3) {
        _rawBlock.add([for (final v in p) int.tryParse(v.trim()) ?? 0]);
      }
      return;
    }

    if (upper.startsWith('ACK:')) {
      if (_step == AnalyzeStep.sending) {
        _timeout?.cancel();
        _timeout = Timer(_waitTimeout, () => _fail('No tone was detected. Make sure Device 2 is placed on the fruit and press its button.'));
        setState(() {
          _step = AnalyzeStep.waiting;
          _deviceReady = true;
          _statusText = 'Device ready. Tap Start beep (beep 1 of $kBeepsPerTest).';
          _liveText = 'Waiting for beep 1 of $kBeepsPerTest';
          _liveColor = Colors.blue.shade700;
        });
      }
      return;
    }

    if (upper.startsWith('STATUS:')) {
      final s = upper.substring(7).trim();
      if (!mounted) return;
      setState(() {
        if (s == 'DETECTED') _statusText = 'Vibration detected, analyzing...';
        if (s == 'DETECTED') _detected = true;
        if (s == 'WAITING') _statusText = 'Device ready. Press the button on Device 2.';
        if (s == 'READY') _statusText = 'Ready for the next beep. Tap Start beep.';
        if (s == 'READY') _deviceReady = true;
        if (s == 'DETECTED') _deviceReady = false;
        if (s == 'BATCH_DONE') _batchDone = true;
        if (s == 'DETECTED') {
          _liveText = 'Tone detected, analyzing';
          _liveColor = Colors.orange.shade800;
        }
        if (s == 'READY') {
          _liveText = 'Ready for beep ${_batchLevels.length + 1} of $kBeepsPerTest';
          _liveColor = Colors.blue.shade700;
        }
        if (s == 'BATCH_DONE') {
          _liveText = 'Test complete ($kBeepsPerTest of $kBeepsPerTest)';
          _liveColor = Colors.green.shade700;
        }
      });
      return;
    }

    if (upper.startsWith('RESULT:')) {
      final parts = line.substring(7).split(',');
      if (parts.length < 3) return;
      final fruit = FruitInfo.fromCode(parts[0].trim());
      final level = double.tryParse(parts[1].trim()) ?? 0;
      final ripeness = FruitInfo.ripenessLabel(parts[2].trim());
      if (_step != AnalyzeStep.waiting && _step != AnalyzeStep.sending) return;
      _timeout?.cancel();
      _batchLevels.add(level);
      _beepLabels.add(ripeness);
      _beepPeaks.add(List.of(_detailPeaks));
      _beepRaw.add(List.of(_rawBlock));
      _beepAmp.add(_deviceBlockAmp);
      if (_batchLevels.length < kBeepsPerTest) {
        if (mounted) {
          setState(() {
            _detected = false;
            _statusText = 'Beep ${_batchLevels.length} of $kBeepsPerTest done. Wait for Ready, then tap Start beep.';
            _liveText = 'Beep ${_batchLevels.length} of $kBeepsPerTest received';
            _liveColor = Colors.green.shade700;
          });
        }
        _timeout = Timer(_waitTimeout, () => _fail('No tone was detected. Make sure Device 2 is placed on the fruit and press its button.'));
        return;
      }
      _finishTest(fruit);
      return;
    }

    if (upper.startsWith('ERROR:')) {
      final msg = line.substring(6).trim();
      _fail(msg == 'NO_DETECTION'
          ? 'No tone was detected. Make sure Device 2 is placed on the fruit and press its button.'
          : 'Device reported: $msg');
    }
  }

  void _finishTest(String fruit) {
    _bt.send('CANCEL');
    final order = List<int>.generate(_batchLevels.length, (i) => i)
      ..sort((a, b) => _batchLevels[a].compareTo(_batchLevels[b]));
    final mid = order[order.length ~/ 2];
    if (_beepLabels.toSet().length == _beepLabels.length && _beepLabels.length >= 3) {
      final readings = _batchLevels.map((v) => v.toStringAsFixed(4)).join(', ');
      _fail('The $kBeepsPerTest beeps disagreed ($readings g: ${_beepLabels.join(', ')}). Re-place both devices firmly and test again.');
      return;
    }
    _beepDisagreed = _beepLabels.toSet().length > 1;
    _detailPeaks = _beepPeaks[mid];
    _rawBlock = _beepRaw[mid];
    _deviceBlockAmp = _beepAmp[mid];
    if (mounted) {
      setState(() {
        _batchDone = true;
        _liveText = 'Test complete ($kBeepsPerTest of $kBeepsPerTest)';
        _liveColor = Colors.green.shade700;
      });
    }
    _saveAndShow(fruit, _batchLevels[mid], _beepLabels[mid]);
  }

  String get _beepSummary =>
      'Median of $kBeepsPerTest beeps: ${_batchLevels.map((v) => v.toStringAsFixed(4)).join(', ')} g';

  Future<void> _saveAndShow(String fruit, double level, String ripeness) async {
    try {
      await DatabaseHelper.insertResult(
        fruit: fruit,
        level: level,
        ripeness: ripeness,
      );
    } catch (e) {
      debugPrint('DB insert error: $e');
    }
    if (!mounted) return;
    setState(() {
      _fruit = fruit;
      _resultLevel = level;
      _resultRipeness = ripeness;
      _step = AnalyzeStep.result;
    });
    _speakResult(fruit, ripeness);
  }

  Future<void> _speakResult(String fruit, String ripeness) async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.speak('$ripeness $fruit');
    } catch (e) {
      debugPrint('TTS error: $e');
    }
  }

  void _fail(String msg) {
    _timeout?.cancel();
    if (!mounted) return;
    setState(() {
      _errorText = msg;
      _liveText = 'Error: $msg';
      _liveColor = Colors.red.shade700;
      _step = AnalyzeStep.error;
    });
  }

  Future<bool> _historyFull() async {
    final rows = await DatabaseHelper.getAllResults();
    if (rows.length < kMaxHistory) return false;
    if (!mounted) return true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Can't test anymore"),
        content: Text(
            'The history limit is $kMaxHistory results. Delete some results in History to test again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('OK')),
        ],
      ),
    );
    return true;
  }

  Future<void> _useCamera() async {
    if (!_isConnected) {
      _showSnack('Connect to Device 1 first.', isError: true);
      return;
    }
    final fruit = await identifyFruitFromCamera(context);
    if (fruit != null) _selectFruit(fruit);
  }

  Future<void> _sendSelection(String fruit) async {
    final ok = await _bt.send('FRUIT:${FruitInfo.code(fruit)}');
    if (!ok) {
      _fail('Could not send to Device 1.');
      return;
    }
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 8), () {
      if (_step == AnalyzeStep.sending) {
        _fail('Device 1 did not respond. Check that it is on and connected.');
      }
    });
  }

  Future<void> _selectFruit(String fruit) async {
    if (!_isConnected) {
      _showSnack('Connect to Device 1 first.', isError: true);
      return;
    }
    if (await _historyFull()) return;
    setState(() {
      _fruit = fruit;
      _batchLevels.clear();
      _beepLabels.clear();
      _beepPeaks.clear();
      _beepRaw.clear();
      _beepAmp.clear();
      _beepDisagreed = false;
      _batchDone = false;
      _detected = false;
      _deviceReady = false;
      _detailPeaks = [];
      _rawBlock = [];
      _deviceBlockAmp = null;
      _step = AnalyzeStep.sending;
      _statusText = 'Sending fruit selection to Device 1...';
      _liveText = 'Sending fruit to Device 1...';
      _liveColor = Colors.blue.shade700;
    });

    final ok = await _bt.send('FRUIT:${FruitInfo.code(fruit)}');
    if (!ok) {
      _fail('Could not send to Device 1.');
      return;
    }

    _timeout?.cancel();
    _timeout = Timer(Duration(seconds: 8), () {
      if (_step == AnalyzeStep.sending) {
        _fail('Device 1 did not respond. Check that it is on and connected.');
      }
    });
  }

  Future<void> _nextBeep() async {
    if (await _historyFull()) {
      _reset();
      return;
    }
    setState(() {
      _detected = false;
      _step = AnalyzeStep.waiting;
      _statusText = 'Tap Start beep for the next beep.';
      _liveText = 'Waiting for a beep on Device 2';
      _liveColor = Colors.blue.shade700;
    });
    _timeout?.cancel();
    _timeout = Timer(_waitTimeout, () => _fail('No tone was detected. Make sure Device 2 is placed on the fruit and press its button.'));
  }

  Future<void> _startBeep() async {
    if (!_deviceReady) return;
    setState(() {
      _deviceReady = false;
      _statusText = 'Beeping...';
      _liveText = 'Beep ${_batchLevels.length + 1} of $kBeepsPerTest started';
      _liveColor = Colors.orange.shade800;
    });
    final ok = await _bt.send('SCAN');
    if (!ok) _fail('Could not send to Device 1.');
  }

  void _reset() {
    _timeout?.cancel();
    _bt.send('CANCEL');
    if (widget.initialFruit != null) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _step = AnalyzeStep.selectFruit;
      _fruit = null;
      _statusText = '';
      _liveText = _isConnected ? 'Idle: select a fruit' : 'Not connected';
      _liveColor = _isConnected ? Colors.green.shade700 : Colors.red.shade700;
      _errorText = '';
      _resultLevel = 0;
      _resultRipeness = '';
    });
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
      _showSnack('Bluetooth & Location permissions required.', isError: true);
      return;
    }

    await FlutterBluetoothSerial.instance.openSettings();
    _showSnack('Pair Device1_Sensor in Bluetooth settings, then come back to this screen.');
  }

  Future<void> _tryConnectPaired() async {
    if (!mounted || _isConnected || _isConnecting) return;
    if (!await Permission.bluetoothConnect.isGranted) return;
    final isEnabled = await FlutterBluetoothSerial.instance.isEnabled ?? false;
    if (!isEnabled) return;
    final devices = await FlutterBluetoothSerial.instance.getBondedDevices();
    await _bt.connect(devices);
    if (_bt.isConnected) {
      _showSnack('Connected to ${_bt.connectedDevice?.name ?? 'Device1_Sensor'}');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tryConnectPaired();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Analyze Fruit'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildConnectionBanner(),
          _buildLiveStatus(),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_step) {
      case AnalyzeStep.selectFruit:
        return _buildFruitSelection();
      case AnalyzeStep.sending:
      case AnalyzeStep.waiting:
      case AnalyzeStep.result:
        return _buildTestScreen();
      case AnalyzeStep.error:
        return _buildError();
    }
  }

  Widget _buildFruitSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 8),
        Text(
          'Select a fruit',
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Choose the fruit you are testing',
          style: TextStyle(fontSize: 15, color: AppColors.muted),
        ),
        SizedBox(height: 20),
        for (final f in FruitInfo.fruits) ...[
          _buildFruitButton(f),
          SizedBox(height: 10),
        ],
        SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: _useCamera,
          icon: Icon(Icons.camera_alt_outlined),
          label: Text('Identify fruit with camera'),
          style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(48)),
        ),
      ],
    );
  }

  Widget _buildFruitButton(String name) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _selectFruit(name),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              SizedBox(width: 44, height: 44, child: FruitInfo.fruitImage(name, 44)),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Color(0xFFC7C7CC)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTestScreen() {
    final showSheet = _step == AnalyzeStep.result || _detected;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16, 20, 16, 52),
          decoration: BoxDecoration(
            color: _topColor(),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
              bottom: Radius.circular(showSheet ? 0 : 28),
            ),
          ),
          child: _buildGreenTop(showSheet),
        ),
        if (showSheet)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (context, v, child) => Opacity(
              opacity: v,
              child: Transform.translate(offset: Offset(0, -28 + (1 - v) * 40), child: child),
            ),
            child: _buildSheet(),
          ),
      ],
    );
  }

  Color _topColor() {
    if (_step == AnalyzeStep.result) {
      switch (_resultRipeness) {
        case 'Ripe':
          return const Color(0xFFCBEBC2);
        case 'Unripe':
          return const Color(0xFFFFD9A8);
        case 'Overripe':
          return const Color(0xFFF9C3C3);
      }
    }
    return const Color(0xFF9AD872);
  }

  Widget _buildGreenTop(bool showSheet) {
    final waiting = _step == AnalyzeStep.sending || _step == AnalyzeStep.waiting;
    return Column(
      children: [
        SizedBox(
          height: 150,
          child: Center(
            child: Hero(
              tag: 'fruit-${_fruit ?? ''}',
              child: FruitInfo.fruitImage(_fruit ?? '', 140),
            ),
          ),
        ),
        SizedBox(height: 6),
        Text(
          _fruit ?? '',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        SizedBox(height: 10),
        if (waiting) ...[
          _buildBeepDots(),
          SizedBox(height: 10),
        ],
        if (waiting && !_detected) ...[
          Text(
            _statusText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.ink),
          ),
          SizedBox(height: 4),
          Text(
            'Keep both devices still on the fruit.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          if (_step == AnalyzeStep.waiting) ...[
            SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _deviceReady ? _startBeep : null,
                icon: Icon(Icons.graphic_eq),
                label: Text(
                  _deviceReady ? 'Start beep' : 'Wait for Ready...',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF117a4b),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ] else
          Text(
            _step == AnalyzeStep.result ? 'Result ready' : 'Vibration detected',
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
        if (!showSheet) ...[
          SizedBox(height: 18),
          ThresholdRules(fruit: _fruit ?? ''),
          SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _reset,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF117A4B),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text('Choose another fruit'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSheet() {
    if (_step != AnalyzeStep.result) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(20, 28, 20, 32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            CircularProgressIndicator(strokeWidth: 3.5, color: Color(0xFF117a4b)),
            SizedBox(height: 14),
            Text(
              'Analyzing beep ${_batchLevels.length + 1} of $kBeepsPerTest...',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
            ),
            SizedBox(height: 6),
            Text(
              _batchLevels.length + 1 < kBeepsPerTest
                  ? 'Keep the devices still. Press the button again after this beep.'
                  : 'The result will appear after this last beep.',
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ],
        ),
      );
    }
    final color = FruitInfo.ripenessColor(_resultRipeness);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 24, 20, 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(
              _resultRipeness,
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: color),
            ),
          ),
          SizedBox(height: 4),
          Center(
            child: Text(
              'Vibration level: ${_resultLevel.toStringAsFixed(4)} g  ·  Saved to history',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
          SizedBox(height: 4),
          Center(
            child: Text(
              _beepSummary,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
          if (_isOutlierResult)
            Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                '1 of $kBeepsPerTest beeps disagreed and was outvoted by the other two.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.orange.shade800, fontWeight: FontWeight.w600),
              ),
            ),
          SizedBox(height: 18),
          _buildReadingComparison(),
          SizedBox(height: 14),
          ThresholdRules(fruit: _fruit ?? ''),
          SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FruitUsesScreen(fruit: _fruit ?? '', ripeness: _resultRipeness),
              ),
            ),
            icon: Icon(Icons.restaurant_menu),
            label: Text('See what you can do'),
          ),
          SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BreakdownScreen(
                  fruit: _fruit ?? '',
                  level: _resultLevel,
                  ripeness: _resultRipeness,
                  peaks: _detailPeaks,
                  rawBlock: _rawBlock,
                  deviceAmp: _deviceBlockAmp,
                ),
              ),
            ),
            child: Text('See how this was calculated'),
          ),
          SizedBox(height: 18),
          ElevatedButton(
            onPressed: _reset,
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF117a4b),
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 16),
            ),
            child: Text(
              'Choose another fruit',
              style: TextStyle(fontSize: 16),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/history'),
            child: Text('View history'),
          ),
        ],
      ),
    );
  }

  Widget _buildBeepDots() {
    const green = Color(0xFF117a4b);
    final done = _batchLevels.length;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(kBeepsPerTest, (i) {
            final filled = i < done;
            final current = i == done;
            final active = current && _detected;
            final Color fill = filled
                ? green
                : active
                    ? Colors.orange.shade700
                    : Colors.transparent;
            final Color border = filled
                ? green
                : current
                    ? (active ? Colors.orange.shade700 : green)
                    : Colors.grey.shade400;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 300),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill,
                  border: Border.all(color: border, width: 3),
                ),
                alignment: Alignment.center,
                child: filled
                    ? Icon(Icons.check, color: Colors.white, size: 24)
                    : active
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: current ? green : Colors.grey.shade500,
                            ),
                          ),
              ),
            );
          }),
        ),
        SizedBox(height: 8),
        Text(
          'Beep ${done < kBeepsPerTest ? done + 1 : kBeepsPerTest} of $kBeepsPerTest',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _buildWaiting() {
    return Column(
      children: [
        SizedBox(height: 4),
        SizedBox(
          height: 150,
          width: double.infinity,
          child: Center(
            child: Hero(
              tag: 'fruit-${_fruit ?? ''}',
              child: FruitInfo.fruitImage(_fruit ?? '', 140),
            ),
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Analyzing $_fruit',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        SizedBox(height: 16),
        _buildBeepDots(),
        SizedBox(height: 14),
        Text(
          _statusText,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.ink),
        ),
        SizedBox(height: 4),
        Text(
          'Keep both devices still on the fruit.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        SizedBox(height: 20),
        ThresholdRules(fruit: _fruit ?? ''),
        SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _reset,
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF117a4b),
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Choose another fruit',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReadingComparison() {
    final band = fruitBands[_fruit ?? ''];
    if (band == null) return SizedBox.shrink();
    final String position;
    if (_resultLevel > band.max) {
      position = 'Above the ripe range by ${(_resultLevel - band.max).toStringAsFixed(4)} g';
    } else if (_resultLevel < band.min) {
      position = 'Below the ripe range by ${(band.min - _resultLevel).toStringAsFixed(4)} g';
    } else {
      position = 'Inside the ripe range';
    }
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
          Text(
            'Where your reading falls',
            style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF117a4b)),
          ),
          SizedBox(height: 8),
          _cmpRow('Your reading', '${_resultLevel.toStringAsFixed(4)} g', bold: true),
          _cmpRow('Ripe range', '${band.min.toStringAsFixed(3)} to ${band.max.toStringAsFixed(3)} g'),
          SizedBox(height: 6),
          Text(
            position,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
        ],
      ),
    );
  }

  Widget _cmpRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: AppColors.label),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  bool get _isOutlierResult => _beepDisagreed;

  Widget _buildResult() {
    final color = FruitInfo.ripenessColor(_resultRipeness);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              children: [
                FruitInfo.fruitImage(_fruit ?? '', 130),
                SizedBox(height: 4),
                Text(
                  _fruit ?? '',
                  style: TextStyle(fontSize: 16, color: AppColors.ink),
                ),
                SizedBox(height: 8),
                Text(
                  _resultRipeness,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Vibration level: ${_resultLevel.toStringAsFixed(4)} g',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                SizedBox(height: 4),
                Text(
                  _beepSummary,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Saved to history',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          SizedBox(height: 16),
          if (_isOutlierResult)
            Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                '1 of $kBeepsPerTest beeps disagreed and was outvoted by the other two.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.orange.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SizedBox(height: 16),
          _buildReadingComparison(),
          SizedBox(height: 16),
          ThresholdRules(fruit: _fruit ?? ''),
          SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BreakdownScreen(
                  fruit: _fruit ?? '',
                  level: _resultLevel,
                  ripeness: _resultRipeness,
                  peaks: _detailPeaks,
                  rawBlock: _rawBlock,
                  deviceAmp: _deviceBlockAmp,
                ),
              ),
            ),
            child: Text('See how this was calculated'),
          ),
          SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _reset,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF117a4b),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                'Choose another fruit',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
          SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/history'),
            child: Text('View history'),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 56, color: Colors.red.shade700),
          SizedBox(height: 16),
          Text(
            _errorText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.ink),
          ),
          SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _reset,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF117a4b),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text('Try again', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveStatus() {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: _liveColor, shape: BoxShape.circle),
          ),
          SizedBox(width: 10),
          Text('Status: ', style: TextStyle(fontWeight: FontWeight.w600)),
          Expanded(
            child: Text(
              _liveText,
              style: TextStyle(color: _liveColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionBanner() {
    if (_isConnecting) {
      return Container(
        color: AppColors.tint(Colors.blue),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 12),
            Text('Connecting to Device 1...'),
          ],
        ),
      );
    }

    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      color: _isConnected ? AppColors.tint(Colors.green) : AppColors.tint(Colors.red),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            _isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
            color: _isConnected ? Colors.green.shade700 : Colors.red.shade700,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              _isConnected ? 'Connected to $_deviceName' : 'Not connected',
              style: TextStyle(
                color: _isConnected ? Colors.green.shade800 : Colors.red.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (!_isConnected)
            ElevatedButton(
              onPressed: _openBluetoothSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF117a4b),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: Text('Connect'),
            ),
        ],
      ),
    );
  }
}
