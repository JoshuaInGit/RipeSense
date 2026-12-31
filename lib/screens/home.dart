import 'package:flutter/material.dart';
import '../services/app_theme.dart';
import 'database_helper.dart';
import 'fruit_info.dart';

Color get _ink => AppColors.ink;
Color get _muted => AppColors.muted;
Color _tint = Color(0xFF117A4B);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _latest;

  @override
  void initState() {
    super.initState();
    _loadLatest();
  }

  Future<void> _loadLatest() async {
    try {
      final r = await DatabaseHelper.getLatestResult();
      if (mounted) setState(() => _latest = r);
    } catch (e) {
      debugPrint('Load error: $e');
    }
  }

  void _open(String route) {
    Navigator.pushNamed(context, route).then((_) => _loadLatest());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Ripe Sense')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _Hero(onStart: () => _open('/analyze')),
          SizedBox(height: 24),
          if (_latest != null) ...[
            _SectionLabel('Most recent'),
            _buildMostRecent(),
            SizedBox(height: 24),
          ],
          _SectionLabel('Get started'),
          _GroupedCard(children: [
            _NavRow(
              icon: Icons.play_circle_fill_rounded,
              title: 'Start analyzing',
              subtitle: 'Test a fruit with Device 1 and Device 2',
              onTap: () => _open('/analyze'),
            ),
            _NavRow(
              icon: Icons.menu_book_rounded,
              title: 'Tutorial',
              subtitle: 'How to place the sensor and run a test',
              onTap: () => _open('/tutorial'),
            ),
          ]),
          SizedBox(height: 24),
          _SectionLabel('Records'),
          _GroupedCard(children: [
            _NavRow(
              icon: Icons.history_rounded,
              title: 'History',
              subtitle: 'Past results, filters and statistics',
              onTap: () => _open('/history'),
            ),
          ]),
          SizedBox(height: 24),
          _SectionLabel('Preferences'),
          _GroupedCard(children: [
            _NavRow(
              icon: Icons.settings_rounded,
              title: 'Settings',
              subtitle: 'Appearance: system, light or dark',
              onTap: () => _open('/settings'),
            ),
          ]),
          SizedBox(height: 24),

          _SectionLabel('About'),
          _GroupedCard(children: [
            _NavRow(
              icon: Icons.groups_rounded,
              title: 'About us',
              subtitle: 'Meet the team behind the project',
              onTap: () => _open('/aboutUs'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildMostRecent() {
    final r = _latest!;
    final ts = DateTime.parse(r['timestamp'] as String);
    final timeStr =
        '${ts.month}/${ts.day}/${ts.year}  ${ts.hour}:${ts.minute.toString().padLeft(2, '0')}';
    final fruit = r['fruit'] as String? ?? '';
    final ripeness = r['ripeness'] as String? ?? '';
    final level = (r['level'] as num?)?.toDouble() ?? 0.0;
    final color = FruitInfo.ripenessColor(ripeness);

    return _GroupedCard(children: [
      InkWell(
        onTap: () => _open('/history'),
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: FruitInfo.fruitImage(fruit, 44),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ripeness,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '$fruit  ·  ${level.toStringAsFixed(4)} g',
                      style: TextStyle(fontSize: 14, color: _muted),
                    ),
                    SizedBox(height: 2),
                    Text(
                      timeStr,
                      style: TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Color(0xFFC7C7CC)),
            ],
          ),
        ),
      ),
    ]);
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _muted,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        items.add(Divider(height: 1, indent: 68, color: Color(0xFFE5E5EA)));
      }
      items.add(children[i]);
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: items),
    );
  }
}

class _NavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: _ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 13, color: _muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Color(0xFFC7C7CC)),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final VoidCallback onStart;

  const _Hero({required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E8F5E), Color(0xFF0B5A38)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Color(0x33117A4B), blurRadius: 20, offset: Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.eco_rounded, color: Colors.white, size: 36),
          SizedBox(height: 14),
          Text(
            'Ripeness check',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Acoustic analysis for fruit',
            style: TextStyle(color: Color(0xDDFFFFFF), fontSize: 15),
          ),
          SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStart,
              icon: Icon(Icons.play_arrow_rounded),
              label: Text('Start analyzing'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Color(0xFF117A4B),
                minimumSize: Size.fromHeight(48),
                textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
