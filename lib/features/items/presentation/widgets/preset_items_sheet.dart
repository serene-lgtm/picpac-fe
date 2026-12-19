import 'package:flutter/material.dart';

import '../../data/item_repository.dart';
import '../../data/preset_item.dart';
import 'preset_item_grid.dart';

const _brand = Color(0xFF118781);
const _muted = Color(0xFF697777);
const _inset = 20.0;

class PresetItemsSheet extends StatefulWidget {
  const PresetItemsSheet({super.key, required this.repository});

  final ItemRepository repository;

  @override
  State<PresetItemsSheet> createState() => _PresetItemsSheetState();
}

class _PresetItemsSheetState extends State<PresetItemsSheet> {
  final _selected = <String>{};
  List<PresetGroup>? _groups;
  int _activeIndex = 0;
  bool _loadFailed = false;
  bool _saving = false;
  bool _saveFailed = false;

  Iterable<String> get _keys =>
      _groups!.expand((group) => group.items).map((item) => item.key);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final groups = await widget.repository.listPresetItems();
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _selected.addAll(_keys);
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _toggle(String key) {
    setState(() {
      if (!_selected.remove(key)) _selected.add(key);
      _saveFailed = false;
    });
  }

  void _selectGroup(bool select) {
    final keys = _groups![_activeIndex].items.map((item) => item.key);
    setState(() {
      if (select) {
        _selected.addAll(keys);
      } else {
        _selected.removeAll(keys);
      }
      _saveFailed = false;
    });
  }

  Future<void> _submit() async {
    if (_saving || _selected.isEmpty) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      final count = await widget.repository.importPresetItems(
        _keys.where(_selected.contains).toList(growable: false),
      );
      if (mounted) Navigator.of(context).pop(count);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;
    final hasItems = groups != null && groups.isNotEmpty;
    return PopScope(
      canPop: !_saving,
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: AbsorbPointer(
                  absorbing: _saving,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Header(),
                        if (hasItems)
                          _picker(groups)
                        else
                          SizedBox(
                            height: 400,
                            child: Center(child: _status()),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (hasItems) _footer(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _picker(List<PresetGroup> groups) {
    final items = groups[_activeIndex].items;
    final count = items.where((item) => _selected.contains(item.key)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CategoryTabs(
          groups: groups,
          onTap: (index) => setState(() => _activeIndex = index),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          child: _SelectionBar(
            total: items.length,
            selected: count,
            onSelect: _selectGroup,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          child: PresetItemGrid(
            items: items,
            selected: _selected,
            onToggle: _toggle,
          ),
        ),
      ],
    );
  }

  Widget _footer(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 600;
    return Padding(
      padding: EdgeInsets.fromLTRB(_inset, compact ? 14 : 28, _inset, 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_saveFailed)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                '添加失败，已保留选择，请重试',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFAE3F37)),
              ),
            ),
          FilledButton(
            onPressed: _saving || _selected.isEmpty ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              backgroundColor: const Color(0xFF27AAA4),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0x6B27AAA4),
              disabledForegroundColor: Colors.white,
              textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(_saving ? '添加中…' : '一键添加（${_selected.length} 件）'),
          ),
        ],
      ),
    );
  }

  Widget _status() {
    if (_loadFailed) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('暂时无法加载常用物品'),
          TextButton(
            onPressed: () {
              setState(() => _loadFailed = false);
              _load();
            },
            child: const Text('重新加载'),
          ),
        ],
      );
    }
    if (_groups == null) return const CircularProgressIndicator();
    return const Text('暂无常用物品');
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(_inset, 10, _inset, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD8DFDF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Expanded(
                child: Text(
                  '添加常用物品',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF152625),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: TextButton.styleFrom(
                  foregroundColor: _muted,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 48),
                  alignment: Alignment.centerRight,
                ),
                child: const Text('跳过'),
              ),
            ],
          ),
          const Text(
            '选好常带的物品，下次打包就能直接用。',
            style: TextStyle(fontSize: 14, height: 1.5, color: _muted),
          ),
        ],
      ),
    );
  }
}

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({required this.groups, required this.onTap});

  final List<PresetGroup> groups;
  final ValueChanged<int> onTap;

  static const _labels = {
    'electronics': '数码',
    'document': '证件',
    'daily_use': '日用',
    'medicine': '药品',
    'toiletries': '洗漱',
    'cosmetics': '护肤',
  };

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    final labels = [
      for (final group in groups)
        _labels[group.categoryKey] ?? group.categoryName,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fontSize = MediaQuery.textScalerOf(context).scale(16);
          final scroll = labels.any(
            (label) =>
                label.length * fontSize + 12 >
                constraints.maxWidth / groups.length,
          );
          return DefaultTabController(
            length: groups.length,
            child: TabBar(
              onTap: onTap,
              isScrollable: scroll,
              tabAlignment: scroll ? TabAlignment.start : TabAlignment.fill,
              labelPadding: EdgeInsets.symmetric(horizontal: scroll ? 12 : 0),
              labelStyle: style?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: style?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              labelColor: _brand,
              unselectedLabelColor: _muted,
              dividerColor: const Color(0xFFE8EEEC),
              indicatorColor: const Color(0xFF28ABA3),
              indicatorSize: TabBarIndicatorSize.label,
              indicatorWeight: 3,
              indicatorPadding: const EdgeInsets.symmetric(horizontal: 3),
              tabs: [for (final label in labels) Tab(text: label)],
            ),
          );
        },
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.total,
    required this.selected,
    required this.onSelect,
  });

  final int total;
  final int selected;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: EdgeInsets.zero,
      foregroundColor: _brand,
      disabledForegroundColor: const Color(0xFF9FAEAC),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 53),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '本类已选 ',
                children: [
                  TextSpan(
                    text: '$selected',
                    style: const TextStyle(
                      color: _brand,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  TextSpan(text: ' / $total'),
                ],
              ),
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
          ),
          TextButton(
            style: style,
            onPressed: selected == total ? null : () => onSelect(true),
            child: const Text('全选'),
          ),
          Container(height: 13, width: 1, color: const Color(0xFFE8EEEC)),
          TextButton(
            style: style,
            onPressed: selected == 0 ? null : () => onSelect(false),
            child: const Text('清空'),
          ),
        ],
      ),
    );
  }
}
