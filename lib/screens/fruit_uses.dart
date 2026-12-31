import 'package:flutter/material.dart';
import '../services/app_theme.dart';
import 'fruit_info.dart';

class UseOption {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> ingredients;
  final List<String> steps;
  final String? note;

  const UseOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.ingredients = const [],
    required this.steps,
    this.note,
  });
}

UseOption _hastenOption(String f) => UseOption(
      title: 'How to hasten ripening',
      subtitle: 'Let the fruit finish ripening at home',
      icon: Icons.timelapse,
      note: f == 'papaya'
          ? 'Papaya ripens well after picking, so this works for it.'
          : 'Melons do not get much sweeter once picked, so this works best for papaya.',
      steps: [
        'Check that the $f has no bruises or soft spots.',
        'Place it in a paper bag, optionally with a banana or apple, which release ethylene and speed ripening.',
        'Fold the bag loosely and keep it at room temperature, away from direct sun.',
        'Check it every day. It is ready when it gives slightly when pressed and smells sweet.',
        'Move it to the fridge only after it is ripe, to slow further ripening.',
      ],
    );

List<UseOption> optionsFor(String fruit, String ripeness) {
  final f = fruit.toLowerCase();
  if (ripeness == 'Unripe') {
    return [
      _hastenOption(f),
      f == 'papaya' ? _atsaraOption() : _rindOption(f),
    ];
  }
  if (f != 'watermelon') {
    return _otherFruit(f, ripeness);
  }
  if (f == 'watermelon' && ripeness == 'Ripe') {
    return [
      UseOption(
        title: 'Watermelon vanilla ginger spritz',
        subtitle: 'Mocktail, add a spirit to make a cocktail',
        icon: Icons.local_bar,
        ingredients: [
          '4 cups watermelon cubes',
          '1 cup sugar',
          '1 cup water',
          '1 to 1 1/2 inch knob fresh ginger, peeled',
          '1 vanilla bean, seeds scraped',
          '1 cup club soda',
        ],
        steps: [
          'Blend the watermelon until pureed and liquified. Pour through a fine mesh sieve into a large pitcher, saving all the juice.',
          'Add the sugar, water, ginger, vanilla seeds and empty pod to a small saucepan. Heat over medium, whisking, until the sugar dissolves.',
          'Simmer until syrupy (about 20 minutes). Remove from heat and let cool.',
          'Fill a cup with crushed ice. Pour in a few ounces of the vanilla ginger syrup, then about 4 ounces of watermelon juice.',
          'Add about 2 ounces of club soda, taste, and adjust the syrup, juice or soda. Stir well and serve.',
        ],
      ),
      UseOption(
        title: 'Watermelon rind smoothie',
        subtitle: 'Icy, creamy and refreshing',
        icon: Icons.local_drink,
        ingredients: [
          '1/2 cup fresh or frozen watermelon cubes',
          '1/2 cup watermelon rind cubes',
          '1/2 cup fresh or frozen strawberries',
          '1/2 cup fresh or frozen peach slices',
          '1 small fresh or frozen banana',
          '2-3 fresh mint leaves',
          '3 tbsp hemp seeds (or flax seeds, nut butter, protein powder)',
          '1 1/2 to 2 cups milk (dairy or non-dairy) or coconut water',
        ],
        steps: [
          'Combine all ingredients in a high-power blender.',
          'Start on low speed, then gradually increase to high. Blend for 30 to 60 seconds until completely smooth, using a tamper if needed.',
        ],
      ),
      UseOption(
        title: 'Bruléed watermelon wedges with crème fraîche',
        subtitle: 'Caramelised watermelon served with crème fraîche',
        icon: Icons.whatshot,
        ingredients: [
          '1 mini watermelon',
          '1/4 cup packed brown sugar',
          'Crème fraîche or plain Greek yogurt',
          'Amaretto or shortbread cookies',
          'Sea salt',
        ],
        steps: [
          'Set an oven rack in the upper third and line a large baking sheet with foil. Set the broiler to high.',
          'Cut the watermelon into 1/2 inch rounds, then slice each round into 6 wedges. Cover the tops with brown sugar.',
          'Broil brown-sugar-side-up for 10 minutes, or until slightly charred, flipping once halfway through.',
          'Serve with crème fraîche and crumbled amaretto cookies, with a sprinkle of sea salt.',
        ],
      ),
    ];
  }
  if (f == 'watermelon' && ripeness == 'Overripe') {
    return [
      UseOption(
        title: 'Watermelon and chocolate fondue',
        subtitle: 'Sweet and spicy hot treat for Valentine\'s Day',
        icon: Icons.local_fire_department,
        ingredients: [
          '4 cups watermelon cut into 1" cubes',
          '1/2 cup fat-free half & half, plus extra reserved',
          '3/4 teaspoon cinnamon',
          '1/2 teaspoon chili powder',
          '1/8 teaspoon cayenne',
          '1/2 teaspoon coriander',
          '8 ounces dark chocolate (at least 60% cocoa)',
        ],
        steps: [
          'Wrap the watermelon cubes in paper towels to soak up excess fluid. Set aside.',
          'In a medium saucepan, bring the half & half and spices to almost a simmer. Remove from heat and stir in the chocolate. Let it melt, then stir until creamy. Adjust flavours.',
          'Transfer to a fondue pot and heat according to its directions. If it thickens, stir in extra half & half, 1 tablespoon at a time.',
          'Arrange the watermelon cubes on a platter with fondue forks or skewers.',
        ],
      ),
      UseOption(
        title: 'Roasted watermelon rind parmesan',
        subtitle: 'Rind-based appetiser, served warm',
        icon: Icons.restaurant,
        ingredients: [
          '5 cups peeled and chopped watermelon rind, 1 to 1 1/2 inch pieces',
          '2 tablespoons olive oil',
          '1 teaspoon kosher salt',
          '1/4 rounded teaspoon coarsely ground black pepper',
          '1/3 cup shredded Parmesan cheese',
          '1 tablespoon fresh lemon thyme leaves (or regular thyme)',
          '2 teaspoons finely chopped fresh rosemary leaves',
          '3/4 teaspoon sherry vinegar',
        ],
        steps: [
          'Preheat the oven to 400 °F (200 °C). Line a large baking sheet with foil, with 1-inch sides. Do not use a flat sheet.',
          'Stir the rind, olive oil, salt and pepper in a large bowl until coated. Spread in a single layer on the sheet.',
          'Roast for 1 hour, stirring every 15 minutes, until bite-tender (not mushy) and browning.',
          'Pour into a medium bowl and stir in the cheese, thyme, rosemary and vinegar.',
          'Garnish as desired and serve warm.',
        ],
      ),
    ];
  }
  return [];
}


List<UseOption> _otherFruit(String f, String ripeness) {
  if (ripeness == 'Ripe') {
    return [
      _shakeOption(f),
      if (f == 'papaya') _smoothieBowlOption(f),
      if (f == 'honeydew') _popsicleOption(f),
      if (f == 'cantaloupe') _fruitSaladOption(f),
    ];
  }
  if (ripeness == 'Overripe') {
    return [_muffinOption(f), _shakeOption(f)];
  }
  return [];
}

UseOption _shakeOption(String f) => UseOption(
      title: 'Fruit shake',
      subtitle: 'Cold and creamy, ready in 5 minutes',
      icon: Icons.local_drink,
      ingredients: [
        '1 cup ripe $f, cubed',
        '1/2 cup cold milk or yoghurt',
        '1 tbsp sugar or honey (optional)',
        '1/2 cup ice',
      ],
      steps: [
        'Peel the $f, remove the seeds, and cut it into cubes.',
        'Put the fruit, milk, sugar and ice into a blender.',
        'Blend for 30 to 45 seconds until smooth.',
        'Taste and add sugar if needed, then blend for 5 more seconds.',
        'Pour into a glass and serve cold.',
      ],
    );

UseOption _smoothieBowlOption(String f) => UseOption(
      title: 'Smoothie bowl',
      subtitle: 'Thick and topped with fruit and granola',
      icon: Icons.breakfast_dining,
      ingredients: [
        '1 cup ripe $f, cubed',
        '1 frozen banana',
        '1/2 cup yoghurt',
        'Granola and honey for topping',
      ],
      steps: [
        'Freeze the cubed $f for at least 2 hours.',
        'Blend the frozen fruit, banana and yoghurt until thick, using as little liquid as possible.',
        'Spoon into a bowl.',
        'Top with sliced $f, granola and a drizzle of honey.',
      ],
    );

UseOption _popsicleOption(String f) => UseOption(
      title: 'Frozen popsicles',
      subtitle: 'Blend, pour into moulds, and freeze',
      icon: Icons.icecream,
      ingredients: [
        '2 cups ripe $f',
        '1/4 cup sugar or honey',
        '1 tbsp lime juice',
      ],
      steps: [
        'Blend the $f, sugar and lime juice until smooth.',
        'Pour into popsicle moulds, leaving a little space at the top.',
        'Insert the sticks and freeze for 4 to 6 hours.',
        'To release, run the mould under warm water for a few seconds.',
      ],
    );

UseOption _fruitSaladOption(String f) => UseOption(
      title: 'Fruit salad',
      subtitle: 'Simple, fresh and easy to share',
      icon: Icons.eco,
      ingredients: [
        '2 cups ripe $f, cubed',
        '1 cup other fresh fruit, cubed',
        '1 tbsp honey (optional)',
        '1 tbsp lime juice',
      ],
      steps: [
        'Cut the $f and other fruit into bite-sized cubes.',
        'Mix the honey and lime juice in a small bowl.',
        'Toss the fruit with the dressing and chill for 15 minutes before serving.',
      ],
    );

UseOption _muffinOption(String f) => UseOption(
      title: 'Fruit muffins',
      subtitle: 'Soft overripe fruit works well in baking',
      icon: Icons.bakery_dining,
      ingredients: [
        '1 cup mashed overripe $f',
        '1 egg',
        '1/3 cup oil',
        '1/2 cup sugar',
        '1 cup flour',
        '1 tsp baking powder',
        'A pinch of salt',
      ],
      steps: [
        'Preheat the oven to 180 °C and line a muffin tin.',
        'Whisk the mashed $f, egg, oil and sugar together.',
        'In another bowl, mix the flour, baking powder and salt.',
        'Fold the dry ingredients into the wet ones, stirring only until combined.',
        'Spoon the batter into the cups and bake for 20 to 25 minutes.',
        'Cool for 10 minutes before serving.',
      ],
    );

UseOption _atsaraOption() => UseOption(
      title: 'Atsara (pickled papaya)',
      subtitle: 'Unripe papaya in a sweet and sour pickle',
      icon: Icons.kitchen,
      ingredients: [
        '2 cups grated unripe papaya',
        '1 carrot, julienned',
        '1 onion, sliced',
        '1/2 cup vinegar',
        '1/4 cup sugar',
        '1 tsp salt',
        'Raisins (optional)',
      ],
      steps: [
        'Peel the papaya and grate it. Peel and julienne the carrot.',
        'Sprinkle the papaya with salt, let it sit for 15 minutes, then squeeze out the liquid.',
        'In a pan, heat the vinegar, sugar and salt until the sugar dissolves.',
        'Add the papaya, carrot, onion and raisins. Simmer for 5 minutes.',
        'Cool, then store in a clean jar in the fridge.',
      ],
    );

UseOption _rindOption(String f) => UseOption(
      title: 'Pickled rind',
      subtitle: 'Unripe melon rind in a sweet and sour pickle',
      icon: Icons.kitchen,
      ingredients: [
        'Rind of 1 unripe $f',
        '1 cup vinegar',
        '1/2 cup sugar',
        '1 tsp salt',
        'A few peppercorns',
      ],
      steps: [
        'Peel off the green skin and cut the white rind into strips.',
        'Soak the strips in salted water for 2 hours, then rinse.',
        'Simmer the vinegar, sugar and peppercorns for 2 minutes.',
        'Add the rind and simmer for 10 minutes until slightly translucent.',
        'Cool, then store in a clean jar in the fridge.',
      ],
    );

class FruitUsesScreen extends StatelessWidget {
  final String fruit;
  final String ripeness;

  const FruitUsesScreen({super.key, required this.fruit, required this.ripeness});

  @override
  Widget build(BuildContext context) {
    final options = optionsFor(fruit, ripeness);
    final color = FruitInfo.ripenessColor(ripeness);
    return Scaffold(
      appBar: AppBar(
        title: const Text('What you can do'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                FruitInfo.fruitImage(fruit, 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$fruit · $ripeness',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (options.isEmpty)
            Text('No suggestions for this result.', style: TextStyle(color: AppColors.muted))
          else
            for (final o in options) ...[
              Card(
                color: AppColors.surface,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(o.icon, color: color),
                  ),
                  title: Text(o.title, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
                  subtitle: Text(o.subtitle, style: TextStyle(color: AppColors.muted)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => UseDetailScreen(fruit: fruit, option: o)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class UseDetailScreen extends StatelessWidget {
  final String fruit;
  final UseOption option;

  const UseDetailScreen({super.key, required this.fruit, required this.option});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(option.title),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(option.icon, size: 56, color: AppColors.muted),
                const SizedBox(height: 8),
                Text(
                  'Photo placeholder',
                  style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (option.note != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(option.note!, style: TextStyle(color: AppColors.ink)),
            ),
            const SizedBox(height: 16),
          ],
          if (option.ingredients.isNotEmpty) ...[
            Text('Ingredients', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
            const SizedBox(height: 8),
            for (final item in option.ingredients)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• $item', style: TextStyle(color: AppColors.ink)),
              ),
            const SizedBox(height: 16),
          ],
          Text('Steps', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 8),
          for (var i = 0; i < option.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: const Color(0xFF117A4B),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(option.steps[i], style: TextStyle(color: AppColors.ink, height: 1.4)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
