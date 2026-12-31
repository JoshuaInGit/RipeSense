import 'package:flutter/material.dart';

class FruitInfo {
  static const List<String> fruits = [
    'Watermelon',
    'Cantaloupe',
    'Honeydew',
    'Papaya',
  ];

  static String asset(String fruit) {
    switch (fruit) {
      case 'Watermelon':
        return 'assets/watermelon.png';
      case 'Cantaloupe':
        return 'assets/cantaloupe.png';
      case 'Honeydew':
        return 'assets/honeydew.png';
      case 'Papaya':
        return 'assets/papaya.png';
      default:
        return '';
    }
  }

  static Widget fruitImage(String fruit, double size) {
    final path = asset(fruit);
    if (path.isEmpty) {
      return Icon(Icons.help_outline, size: size);
    }
    return Image.asset(path, width: size, height: size, fit: BoxFit.contain);
  }

  static Color cardColor(String fruit) {
    switch (fruit) {
      case 'Watermelon':
        return const Color(0xFFFCE4E6);
      case 'Cantaloupe':
        return const Color(0xFFFFF3D6);
      case 'Honeydew':
        return const Color(0xFFE3F2D9);
      case 'Papaya':
        return const Color(0xFFFFE3CC);
      default:
        return const Color(0xFFF2F2F2);
    }
  }

  static String code(String fruit) => fruit.toUpperCase();

  static String fromCode(String code) {
    for (final f in fruits) {
      if (f.toUpperCase() == code.toUpperCase()) return f;
    }
    return code;
  }

  static String ripenessLabel(String code) {
    switch (code.toUpperCase()) {
      case 'UNRIPE':
        return 'Unripe';
      case 'RIPE':
        return 'Ripe';
      case 'OVERRIPE':
        return 'Overripe';
      default:
        return code;
    }
  }

  static Color ripenessColor(String ripeness) {
    switch (ripeness) {
      case 'Unripe':
        return const Color(0xFFE08A00);
      case 'Ripe':
        return const Color(0xFF2E7D32);
      case 'Overripe':
        return const Color(0xFFC62828);
      default:
        return Colors.grey;
    }
  }
}
