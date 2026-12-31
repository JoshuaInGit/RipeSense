import 'package:flutter/material.dart';
import '../services/app_theme.dart';
import 'batch_stats.dart';
import 'database_helper.dart';
import 'fruit_info.dart';
import 'result_detail.dart';

Color _green = Color(0xFF117a4b);

List<String> _ripenessOptions = ['Ripe', 'Unripe', 'Overripe'];

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = true;
  String? _selectedFruit;
  String? _selectedRipeness;
  bool _sortByRipeness = false;
  String _searchText = '';
  DateTimeRange? _dateRange;
  bool _selectMode = false;
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final data = await DatabaseHelper.getAllResults();
      if (mounted) setState(() => _results = data);
    } catch (e) {
      debugPrint('Load results error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double _levelOf(Map<String, dynamic> r) => (r['level'] as num?)?.toDouble() ?? 0.0;

  List<Map<String, dynamic>> get _fruitResults {
    if (_selectedFruit == null) return _results;
    return _results.where((r) => r['fruit'] == _selectedFruit).toList();
  }

  List<Map<String, dynamic>> get _visible {
    var items = _fruitResults;
    final query = _searchText.trim().toLowerCase();
    if (query.isNotEmpty) {
      items = items.where((r) {
        final fruit = (r['fruit'] as String? ?? '').toLowerCase();
        final ripeness = (r['ripeness'] as String? ?? '').toLowerCase();
        return fruit.contains(query) || ripeness.contains(query);
      }).toList();
    }
    final range = _dateRange;
    if (range != null) {
      final start = DateTime(range.start.year, range.start.month, range.start.day);
      final end = DateTime(range.end.year, range.end.month, range.end.day + 1);
      items = items.where((r) {
        final ts = DateTime.tryParse(r['timestamp'] as String? ?? '');
        return ts != null && !ts.isBefore(start) && ts.isBefore(end);
      }).toList();
    }
    if (_selectedRipeness != null) {
      items = items.where((r) => r['ripeness'] == _selectedRipeness).toList();
    }
    if (_sortByRipeness) {
      int rank(Map<String, dynamic> r) {
        final i = _ripenessOptions.indexOf(r['ripeness'] as String? ?? '');
        return i < 0 ? 99 : i;
      }
      items = [...items]..sort((a, b) {
          final byRank = rank(a).compareTo(rank(b));
          return byRank != 0 ? byRank : (b['id'] as int).compareTo(a['id'] as int);
        });
    }
    return items;
  }

  Future<void> _deleteOne(int id) async {
    await DatabaseHelper.deleteResult(id);
    _load();
  }

  Future<void> _deleteSelected() async {
    final count = _selectedIds.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete results'),
        content: Text('Delete $count selected result${count == 1 ? '' : 's'}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    for (final id in _selectedIds.toList()) {
      await DatabaseHelper.deleteResult(id);
    }
    _exitSelectMode();
    _load();
  }

  Future<void> _confirmClearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Clear history'),
        content: Text('Delete all saved results?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.deleteAll();
      _exitSelectMode();
      _load();
    }
  }

  void _enterSelectMode(int id) {
    setState(() {
      _selectMode = true;
      _selectedIds
        ..clear()
        ..add(id);
    });
  }

  void _toggleSelected(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
      if (_selectedIds.isEmpty) _selectMode = false;
    });
  }

  void _exitSelectMode() {
    setState(() {
      _selectMode = false;
      _selectedIds.clear();
    });
  }

  void _openDetail(Map<String, dynamic> r) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultDetailScreen(result: r)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _selectMode ? _selectAppBar() : _normalAppBar(),
      bottomNavigationBar: _selectMode
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/analyze'),
                  icon: Icon(Icons.science_outlined),
                  label: Text('Test another fruit'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    minimumSize: Size.fromHeight(48),
                  ),
                ),
              ),
            ),
      body: MediaQuery.orientationOf(context) == Orientation.landscape
          ? _buildLandscapeBody(items)
          : Column(
        children: [
          _buildFilterBars(),
          if (_selectedFruit != null && _results.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: BatchStatsCard(
                title: '$_selectedFruit statistics',
                levels: _fruitResults.map(_levelOf).toList(),
              ),
            ),
          Expanded(child: _buildContent(items)),
        ],
      ),
    );
  }

  Widget _buildLandscapeBody(List<Map<String, dynamic>> items) {
    final List<Widget> content;
    if (_isLoading) {
      content = [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    } else if (_results.isEmpty) {
      content = [
        Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history, size: 48, color: Colors.grey.shade300),
              SizedBox(height: 12),
              Text(
                'No results yet.\nAnalyze a fruit to see it here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ];
    } else if (items.isEmpty) {
      content = [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text(
              _emptyMessage(),
              style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
            ),
          ),
        ),
      ];
    } else {
      final stats = BatchStats.fromLevels(_fruitResults.map(_levelOf).toList());
      content = [
        for (final r in items)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: _buildCard(r, stats),
          ),
      ];
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.only(bottom: 12),
        children: [
          _buildFilterBars(),
          if (_selectedFruit != null && _results.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: BatchStatsCard(
                title: '$_selectedFruit statistics',
                levels: _fruitResults.map(_levelOf).toList(),
              ),
            ),
          SizedBox(height: 12),
          ...content,
        ],
      ),
    );
  }

  AppBar _normalAppBar() {
    return AppBar(
      title: Text('History'),
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      actions: [
        IconButton(
          tooltip: _sortByRipeness ? 'Sort by date' : 'Sort by ripeness',
          icon: Icon(_sortByRipeness ? Icons.schedule : Icons.sort),
          onPressed: () => setState(() => _sortByRipeness = !_sortByRipeness),
        ),
        IconButton(icon: Icon(Icons.refresh), onPressed: _load),
        if (_results.isNotEmpty)
          IconButton(
            icon: Icon(Icons.delete_sweep),
            onPressed: _confirmClearAll,
          ),
        const SizedBox(width: 96),
      ],
    );
  }

  AppBar _selectAppBar() {
    return AppBar(
      title: Text('${_selectedIds.length} selected'),
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      leading: IconButton(
        icon: Icon(Icons.close),
        onPressed: _exitSelectMode,
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.delete),
          onPressed: _selectedIds.isEmpty ? null : _deleteSelected,
        ),
        const SizedBox(width: 96),
      ],
    );
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _dateRange,
    );
    if (picked != null) setState(() => _dateRange = picked);
  }

  Widget _buildFilterBars() {
    final fruitOptions = <String?>[null, ...FruitInfo.fruits];
    final ripenessOptions = <String?>[null, ..._ripenessOptions];
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _searchText = v),
                    decoration: InputDecoration(
                      hintText: 'Search fruit or ripeness',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Filter by date',
                  icon: Icon(_dateRange == null ? Icons.date_range : Icons.event_available),
                  onPressed: _pickDateRange,
                ),
                if (_dateRange != null)
                  IconButton(
                    tooltip: 'Clear date filter',
                    icon: Icon(Icons.close),
                    onPressed: () => setState(() => _dateRange = null),
                  ),
              ],
            ),
          ),
          SizedBox(height: 8),
          _chipRow(
            fruitOptions,
            _selectedFruit,
            (v) => setState(() => _selectedFruit = v),
            showFruitImages: true,
          ),
          SizedBox(height: 8),
          _chipRow(
            ripenessOptions,
            _selectedRipeness,
            (v) => setState(() => _selectedRipeness = v),
          ),
        ],
      ),
    );
  }

  Widget _chipRow(
    List<String?> options,
    String? selected,
    ValueChanged<String?> onSelect, {
    bool showFruitImages = false,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: options.map((option) {
          final isSelected = selected == option;
          return Padding(
            padding: EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelect(option),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? _green : AppColors.chip,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? _green : AppColors.line,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showFruitImages && option != null) ...[
                      FruitInfo.fruitImage(option, 14),
                      SizedBox(width: 4),
                    ],
                    Text(
                      option ?? 'All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _emptyMessage() {
    final fruit = _selectedFruit;
    final ripe = _selectedRipeness;
    if (fruit != null && ripe != null) return 'No $ripe $fruit results.';
    if (fruit != null) return 'No $fruit results yet.';
    if (ripe != null) return 'No $ripe results yet.';
    return 'No results yet.';
  }

  Widget _buildContent(List<Map<String, dynamic>> items) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 48, color: Colors.grey.shade300),
            SizedBox(height: 12),
            Text(
              'No results yet.\nAnalyze a fruit to see it here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    if (items.isEmpty) {
      return Center(
        child: Text(
          _emptyMessage(),
          style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
        ),
      );
    }

    final stats = BatchStats.fromLevels(_fruitResults.map(_levelOf).toList());

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (context, index) => _buildCard(items[index], stats),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> r, BatchStats stats) {
    final id = r['id'] as int;
    final fruit = r['fruit'] as String? ?? '';
    final ripeness = r['ripeness'] as String? ?? '';
    final level = _levelOf(r);
    final ts = DateTime.parse(r['timestamp'] as String);
    final timeStr =
        '${ts.month}/${ts.day}/${ts.year}  ${ts.hour}:${ts.minute.toString().padLeft(2, '0')}';
    final color = FruitInfo.ripenessColor(ripeness);
    final outlier = stats.isOutlier(level);
    final selected = _selectedIds.contains(id);

    return Card(
      margin: EdgeInsets.only(bottom: 10),
      elevation: 2,
      shadowColor: Colors.black26,
      color: selected ? _green.withValues(alpha: 0.08) : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: selected
            ? BorderSide(color: _green, width: 1.5)
            : BorderSide.none,
      ),
      child: ListTile(
        onTap: () => _selectMode ? _toggleSelected(id) : _openDetail(r),
        onLongPress: () {
          if (!_selectMode) _enterSelectMode(id);
        },
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: _selectMode
            ? Checkbox(
                value: selected,
                activeColor: _green,
                onChanged: (_) => _toggleSelected(id),
              )
            : CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.15),
                child: FruitInfo.fruitImage(fruit, 24),
              ),
        title: Row(
          children: [
            Text(fruit, style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600)),
            SizedBox(width: 8),
            if (outlier)
              Container(
                margin: EdgeInsets.only(right: 8),
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Outlier',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange.shade800,
                  ),
                ),
              ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ripeness,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            '$timeStr\nLevel: ${level.toStringAsFixed(4)} g',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ),
        isThreeLine: true,
        trailing: _selectMode
            ? null
            : IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.grey.shade500),
                onPressed: () => _deleteOne(id),
              ),
      ),
    );
  }
}
