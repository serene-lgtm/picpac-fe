import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/delete_confirmation.dart';
import '../../../../shared/widgets/module_top_bar.dart';
import '../../../../shared/widgets/search_empty_state.dart';
import '../../../../shared/widgets/search_pill_field.dart';
import '../../data/item.dart';
import 'item_removal_tile.dart';

/// Selection uses a checklist line ID or a pack item ID, never a display name.
class RemovalEntry {
  const RemovalEntry({
    required this.id,
    required this.name,
    this.item,
    this.checked = false,
  });

  final String id;
  final String name;
  final Item? item;
  final bool checked;
}

class ItemRemovalView extends StatefulWidget {
  const ItemRemovalView({
    super.key,
    required this.entries,
    required this.contextLabel,
    required this.contextIcon,
    required this.sectionTitle,
    required this.gradientColors,
    required this.onCancel,
    required this.onRemove,
    this.initialQuery = '',
  });

  final List<RemovalEntry> entries;
  final String contextLabel;
  final IconData contextIcon;
  final String sectionTitle;
  final List<Color> gradientColors;
  final VoidCallback onCancel;
  final Future<void> Function(List<String> ids) onRemove;
  final String initialQuery;

  @override
  State<ItemRemovalView> createState() => _ItemRemovalViewState();
}

class _ItemRemovalViewState extends State<ItemRemovalView> {
  final _selected = <String>{};
  late final _search = TextEditingController(text: widget.initialQuery);
  late bool _searching = widget.initialQuery.isNotEmpty;
  bool _saving = false;

  @override
  void didUpdateWidget(ItemRemovalView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selected.retainAll(widget.entries.map((entry) => entry.id));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.add(id)) _selected.remove(id);
    });
  }

  Future<void> _confirm() async {
    FocusScope.of(context).unfocus();
    final confirmed = await showDeleteConfirmation(
      context: context,
      title: '确认移除所选物品吗？',
      confirmLabel: '移除',
    );
    if (!mounted || confirmed != true || _selected.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.onRemove(_selected.toList(growable: false));
      if (mounted) AppToast.show(context, '移除成功', success: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppToast.show(context, '移除失败，请稍后重试');
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final entries = query.isEmpty
        ? widget.entries
        : widget.entries
              .where(
                (entry) =>
                    entry.name.toLowerCase().contains(query) ||
                    (entry.item?.description.toLowerCase().contains(query) ??
                        false),
              )
              .toList(growable: false);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) widget.onCancel();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          bottomNavigationBar: _RemovalActions(
            count: _selected.length,
            saving: _saving,
            onCancel: widget.onCancel,
            onConfirm: _confirm,
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: widget.gradientColors,
              ),
            ),
            child: Column(
              children: [
                ModuleTopBar(
                  title: '选择要移除的物品',
                  leading: Icons.chevron_left_rounded,
                  onLeadingTap: _saving ? null : widget.onCancel,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: [
                      _buildHeader(),
                      if (entries.isEmpty && query.isNotEmpty)
                        const SearchEmptyIllustration(),
                      for (final entry in entries)
                        Padding(
                          key: ValueKey(entry.id),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ItemRemovalTile(
                            name: entry.name,
                            item: entry.item,
                            checked: entry.checked,
                            selected: _selected.contains(entry.id),
                            onTap: _saving ? null : () => _toggle(entry.id),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final count = _selected.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: DefaultTextStyle.merge(
        style: PicpacTypography.label.copyWith(color: Colors.white),
        child: Column(
          children: [
            Row(
              children: [
                Icon(widget.contextIcon, size: 17, color: Colors.white),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.contextLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.checklist_rounded,
                  size: 18,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text('已选 $count 项'),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 0.8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: LinearProgressIndicator(
                value: widget.entries.isEmpty
                    ? 0
                    : count / widget.entries.length,
                semanticsLabel: '已选移除物品',
                minHeight: 13,
                borderRadius: BorderRadius.circular(12),
                backgroundColor: const Color(0x73FFFFFF),
                color: const Color(0xFF008F80),
              ),
            ),
            const SizedBox(height: 12),
            if (_searching)
              Row(
                children: [
                  Expanded(
                    child: SearchPillField(
                      controller: _search,
                      autofocus: widget.initialQuery.isEmpty,
                      hintText: '搜索物品',
                      onChanged: (_) => setState(() {}),
                      onClear: () => setState(_search.clear),
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭搜索',
                    onPressed: () => setState(() {
                      _search.clear();
                      _searching = false;
                    }),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Text(
                    widget.sectionTitle,
                    style: PicpacTypography.contentTitle.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: '搜索物品',
                    onPressed: () => setState(() => _searching = true),
                    icon: const Icon(Icons.search_rounded, color: Colors.white),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RemovalActions extends StatelessWidget {
  const _RemovalActions({
    required this.count,
    required this.saving,
    required this.onCancel,
    required this.onConfirm,
  });

  final int count;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final style = PicpacTypography.action;
    const minimumSize = Size(0, 48);
    return ColoredBox(
      color: const Color(0xFFFAFCFC),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: saving ? null : onCancel,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF64717D),
                    minimumSize: minimumSize,
                    textStyle: style,
                  ),
                  child: const Text('取消'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: saving || count == 0 ? null : onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF4D49),
                    minimumSize: minimumSize,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: style,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(saving ? '移除中…' : '确认移除($count)'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
