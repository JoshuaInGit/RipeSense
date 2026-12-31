import 'package:flutter/material.dart';
import '../services/app_theme.dart';

Color _green = Color(0xFF117a4b);

class TutorialScreen extends StatelessWidget {
  const TutorialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Tutorial'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          _Heading('How to Use the Ripe Sense Device and App'),
          _Heading2('What you need'),
          _Bullet('Device 1 (the sensor unit, placed on top of the fruit)'),
          _Bullet('Device 2 (the vibration source, held at the side of the fruit)'),
          _Bullet('An Android phone with Bluetooth'),
          _Bullet('The Ripe Sense app'),
          _Image('Device setup', 'assets/tutorial_overview.png'),
          _Step(1, 'Turn on both devices',
              'Slide the power switch on Device 1 and on Device 2 to ON.'),
          _Image('Turn on both devices', 'assets/tutorial_step1.png'),
          _Step(2, 'Pair Device 1 with your phone (first time only)',
              '1. Open your phone\'s Bluetooth settings.\n'
              '2. Tap Device1_Sensor in the list of available devices.\n'
              '3. Accept the pairing request.\n\n'
              'You only need to do this once. After that, the phone remembers the device.'),
          _Image('Phone Bluetooth settings, Device1_Sensor', 'assets/tutorial_step2.png'),
          _Step(3, 'Connect in the app',
              '1. Open Ripe Sense and tap Start Analyzing.\n'
              '2. Allow the Bluetooth and Location permissions when asked.\n'
              '3. Tap the connect button. Wait until the screen says "Connected to Device1_Sensor".'),
          _Image('Connect screen with Connected to Device1_Sensor', 'assets/tutorial_step3.png'),
          _Step(4, 'Choose the fruit',
              'Tap the fruit you are testing: Watermelon, Cantaloupe, Honeydew or Papaya. '
              'The app sends the choice to Device 1 and shows "Device ready. Press the button on Device 2 (beep 1 of 3)."'),
          _Image('Fruit selection screen', 'assets/tutorial_step4.png'),
          _Step(5, 'Set up the fruit',
              '1. Remove any plastic, net or other packaging, and wipe the fruit dry. Packaging and water change how the devices touch the skin.\n'
              '2. Place the fruit on a hard, flat table. Use the same kind of surface every time. Do not test on a crate, an uneven surface, a cloth, a towel or your lap.\n'
              '3. Test one fruit on its own. Move it away so it does not touch other fruits, which would absorb or add vibration.\n'
              '4. Stand the fruit upright with the stem end facing up. Do not lay it on its side.\n'
              '5. Make sure the fruit does not rock. If it tilts, turn it slightly until it stands steady.'),
          _Step(6, 'Place Device 1 (sensor) on top',
              '1. Rest Device 1 flat on the top of the fruit, at the stem end.\n'
              '2. Let it sit by its own weight. Do not press it down or hold it.\n'
              '3. Do not touch Device 1 while the test is running.'),
          _Image('Device 1 on top of the fruit', 'assets/tutorial_step6.png'),
          _Step(7, 'Hold Device 2 (vibration source) at the side',
              '1. Hold Device 2 against the side of the fruit, halfway between the top and the bottom.\n'
              '2. Keep the speaker side flat against the skin, with no gap.\n'
              '3. Press with steady, firm pressure, just enough to keep the speaker flat on the skin without denting the fruit.\n'
              '4. Keep the same spot and the same pressure for all 3 beeps.'),
          _Image('Device 2 held at the side of the fruit', 'assets/tutorial_step7.png'),
          _Step(8, 'Run the 3-beep test',
              '1. Press Device 2\'s button once. It beeps for about 1.5 seconds.\n'
              '2. Keep both devices still until the beep ends. The first circle on the screen fills.\n'
              '3. When the app says "Press the button on Device 2 again", press it for beep 2, then beep 3.\n'
              '4. Do not move either device between beeps.'),
          _Image('Three beep circles on the test screen', 'assets/tutorial_step8.png'),
          _Step(9, 'Read the result',
              'After the third beep, the app shows the fruit, the vibration level and the ripeness. '
              'The result is the middle (median) of the 3 beeps, so one bad beep cannot change it. '
              'If all 3 beeps disagree, the app asks you to place the devices again and repeat the test.'),
          _Heading2('If something goes wrong'),
          _Bullet('"Connection failed" or the connect button does not work: turn Device 1 off and on, '
              'then tap connect again. If it still fails, forget Device1_Sensor in phone settings and pair it again.'),
          _Bullet('"No paired devices": pair Device1_Sensor in the phone\'s Bluetooth settings (Step 2).'),
          _Bullet('"Device 1 did not respond": check Device 1\'s power switch is ON, then try again.'),
          _Bullet('"No tone was detected": press Device 2\'s button again, with Device 2 pressed firmly against the fruit.'),
          _Bullet('"The 3 beeps disagreed": check that the fruit stands steady, Device 1 sits flat on top and Device 2 is flat against the side, then test again.'),
          _Heading2('Tips for consistent results'),
          _Bullet('Follow Steps 5 to 8 exactly every time: same surface, same position, same pressure.'),
          _Bullet('Test one fruit at a time.'),
          _Bullet('Charge Device 2 before testing. A low battery makes the beep weaker and lowers the reading.'),
          _Bullet('Keep the table still during the beeps. Do not bump or lean on it.'),
          _Bullet('Only use Device 2\'s beep. Tapping the fruit by hand does not give a valid result.'),
          SizedBox(height: 12),
          _Note('The results apply only to the fruits tested. Readings can change with placement, '
              'pressure and battery level.'),
          SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _green),
      ),
    );
  }
}

class _Heading2 extends StatelessWidget {
  const _Heading2(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6),
      child: Text('•  $text', style: TextStyle(fontSize: 15, height: 1.4)),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.title, this.body);
  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step $number: $title',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: _green),
          ),
          SizedBox(height: 6),
          Text(body, style: TextStyle(fontSize: 15, height: 1.45)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, height: 1.4),
      ),
    );
  }
}

class _Image extends StatelessWidget {
  const _Image(this.label, [this.asset]);
  final String label;
  final String? asset;

  @override
  Widget build(BuildContext context) {
    final path = asset;
    if (path != null) {
      return Container(
        width: double.infinity,
        margin: EdgeInsets.only(top: 8, bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          path,
          fit: BoxFit.contain,
          semanticLabel: label,
        ),
      );
    }
    return Container(
      height: 160,
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade400),
      ),
      child: Text('Picture: $label', style: TextStyle(color: Colors.grey.shade600)),
    );
  }
}
