class FruitBand {
  final double min;
  final double max;
  final String below;
  final String above;

  const FruitBand(this.min, this.max, this.below, this.above);
}

const Map<String, FruitBand> fruitBands = {
  'Watermelon': FruitBand(0.10, 0.38, 'Overripe', 'Unripe'),
  'Cantaloupe': FruitBand(0.03, 0.20, 'Overripe', 'Unripe'),
  'Honeydew': FruitBand(0.10, 0.34, 'Overripe', 'Unripe'),
  'Papaya': FruitBand(0.10, 0.24, 'Overripe', 'Unripe'),
};
