import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

// Average skin colour (RGB) of each fruit. Each fruit can have several reference
// colours. These are ESTIMATES by eye, not measurements. Replace them with the RGB
// values shown in the app's confirm dialog, using your own photos.
const Map<String, List<List<int>>> _referenceColors = {
  'Watermelon': [
    [75, 120, 60], // striped dark green
  ],
  'Cantaloupe': [
    [235, 225, 180], // ripe: cream / pale beige
    [200, 205, 150], // unripe: green-beige
  ],
  'Honeydew': [
    [200, 225, 150], // green honeydew
    [240, 215, 60], // golden honeydew
  ],
  'Papaya': [
    [235, 150, 40], // ripe: orange-yellow
    [60, 110, 50], // unripe: green
  ],
};

// Tune these on your own photos before the demo.
const double _maxColourDistance = 60; // farther than this from every reference = "not sure"
const double _stripeThreshold = 0.12; // brightness spread above this = striped (watermelon)

class _Sample {
  final List<int> avg;
  final double stripe;
  const _Sample(this.avg, this.stripe);
}

class _Match {
  final String name;
  final List<int> ref;
  final double distance;
  const _Match(this.name, this.ref, this.distance);
}

Future<String?> identifyFruitFromCamera(BuildContext context) async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.camera,
    maxWidth: 600,
    imageQuality: 85,
  );
  if (picked == null) return null;

  final decoded = img.decodeImage(await picked.readAsBytes());
  if (decoded == null) {
    _snack(context, 'Could not read the photo. Try again.');
    return null;
  }

  final sample = _sampleCentre(decoded);
  final match = _nearest(sample.avg);

  String? guess;
  String reason;
  if (match.distance > _maxColourDistance) {
    reason = 'No clear colour match.';
  } else if (match.name == 'Watermelon' ||
      (match.name == 'Papaya' && match.ref[1] > match.ref[0])) {
    // Green fruit: watermelon and unripe papaya look alike, so stripes decide.
    guess = sample.stripe > _stripeThreshold ? 'Watermelon' : 'Papaya';
    reason = 'Green fruit. The stripe check decides between watermelon and papaya.';
  } else {
    guess = match.name;
    reason = 'Closest colour match.';
  }

  final avg = sample.avg;
  if (!context.mounted) return null;

  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(guess == null ? 'Unable to identify' : 'Fruit guess'),
      content: Text(
        '${guess == null ? 'No clear match. Pick the fruit manually.' : 'Guess: $guess.'}\n'
        '$reason\n'
        'Average colour: RGB(${avg[0]}, ${avg[1]}, ${avg[2]})\n'
        'Stripe score: ${sample.stripe.toStringAsFixed(2)}\n\n'
        'The guess is based on colour and stripes only. Check it before you test.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Pick manually'),
        ),
        if (guess != null)
          FilledButton(
            onPressed: () => Navigator.pop(ctx, guess),
            child: Text('Use $guess'),
          ),
      ],
    ),
  );
}

_Sample _sampleCentre(img.Image image) {
  final x0 = image.width ~/ 4;
  final x1 = image.width * 3 ~/ 4;
  final y0 = image.height ~/ 4;
  final y1 = image.height * 3 ~/ 4;
  var r = 0, g = 0, b = 0, n = 0;
  var sumL = 0.0, sumL2 = 0.0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final p = image.getPixel(x, y);
      final pr = p.r.toInt();
      final pg = p.g.toInt();
      final pb = p.b.toInt();
      r += pr;
      g += pg;
      b += pb;
      n++;
      final l = 0.299 * pr + 0.587 * pg + 0.114 * pb;
      sumL += l;
      sumL2 += l * l;
    }
  }
  if (n == 0) return const _Sample([0, 0, 0], 0);
  final mean = sumL / n;
  final sd = sqrt(max(0, sumL2 / n - mean * mean));
  final stripe = mean == 0 ? 0.0 : sd / mean;
  return _Sample([r ~/ n, g ~/ n, b ~/ n], stripe);
}

_Match _nearest(List<int> avg) {
  String? name;
  List<int> bestRef = const [0, 0, 0];
  var bestDist = double.infinity;
  _referenceColors.forEach((fruit, refs) {
    for (final ref in refs) {
      var d = 0;
      for (var i = 0; i < 3; i++) {
        final diff = avg[i] - ref[i];
        d += diff * diff;
      }
      final dist = sqrt(d.toDouble());
      if (dist < bestDist) {
        bestDist = dist;
        name = fruit;
        bestRef = ref;
      }
    }
  });
  return _Match(name ?? 'Unknown', bestRef, bestDist);
}

void _snack(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
