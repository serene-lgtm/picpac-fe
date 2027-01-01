import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/listing_card.dart';
import '../../../../shared/widgets/listing_style.dart';
import '../../../items/data/item.dart';
import '../../../items/data/item_repository.dart';
import '../../../items/presentation/widgets/item_detail_result.dart';
import '../../../items/presentation/widgets/item_detail_sheet.dart';
import '../../../items/presentation/widgets/item_removal_view.dart';
import '../../../packs/data/pack_repository.dart';
import '../../data/checklist.dart';
import '../../data/checklist_repository.dart';
import '../widgets/checklist_common_widgets.dart';
import '../widgets/checklist_detail_widgets.dart';
import '../widgets/checklist_list_widgets.dart';
import '../widgets/checklist_meta_sheet.dart';
import '../widgets/checklist_theme.dart';
import 'checklist_detail_search_page.dart';
import 'checklist_import_page.dart';

class ChecklistDetailPage extends StatefulWidget {
  const ChecklistDetailPage({
    super.key,
    required this.checklist,
    required this.checklistRepository,
    required this.itemRepository,
    required this.packRepository,
    this.showSuccessBanner = false,
  });

  final Checklist checklist;
  final ChecklistRepository checklistRepository;
  final ItemRepository itemRepository;
  final PackRepository packRepository;
  final bool showSuccessBanner;

  @override
  State<ChecklistDetailPage> createState() => _ChecklistDetailPageState();
}

class _ChecklistDetailPageState extends State<ChecklistDetailPage> {
  late Checklist _checklist;
  late Future<Checklist> _checklistFuture;
  Map<String, Item> _itemsById = const {};
  final Set<String> _updatingIds = {};
  bool _removeMode = false;
  bool _savingMetadata = false;
  @override
  void initState() {
    super.initState();
    _checklist = widget.checklist;
    _checklistFuture = _load();
    if (widget.showSuccessBanner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showSuccess();
      });
    }
  }

  void _showSuccess([String message = '添加成功']) {
    AppToast.show(context, message, success: true);
  }

  Future<Checklist> _load() async {
    final previous = _checklist;
    final checklist = await widget.checklistRepository.getChecklist(
      widget.checklist.id,
    );
    final itemsById = await _loadItemsById(checklist);
    if (mounted && identical(_checklist, previous)) {
      setState(() {
        _checklist = checklist;
        _itemsById = itemsById;
      });
    }
    return checklist;
  }

  Future<Map<String, Item>> _loadItemsById([Checklist? checklist]) async {
    final items = await widget.itemRepository.listItems();
    final itemsById = {for (final item in items) item.id: item};
    final source = checklist ?? _checklist;
    final missingIds = source.items
        .where((line) => line.referenceType == 'item')
        .map((line) => line.referenceId)
        .where((id) => id.isNotEmpty && !itemsById.containsKey(id))
        .toSet();
    if (missingIds.isEmpty) return itemsById;

    final fetchedItems = await Future.wait(
      missingIds.map((id) async {
        try {
          return await widget.itemRepository.getItem(id);
        } catch (_) {
          return null;
        }
      }),
    );
    for (final item in fetchedItems.whereType<Item>()) {
      itemsById[item.id] = item;
    }
    return itemsById;
  }

  Future<void> _toggleLine(ChecklistLineItem line) async {
    if (_removeMode || _updatingIds.contains(line.id)) return;
    setState(() => _updatingIds.add(line.id));
    try {
      final updated = await widget.checklistRepository.updateLineItemStatus(
        checklistId: _checklist.id,
        lineItemId: line.id,
        status: line.checked ? 'unchecked' : 'checked',
      );
      if (!mounted) return;
      setState(() {
        _checklist = updated;
        _checklistFuture = Future.value(updated);
      });
    } catch (_) {
      if (mounted) AppToast.show(context, '更新勾选状态失败，请重试');
    } finally {
      if (mounted) setState(() => _updatingIds.remove(line.id));
    }
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChecklistDetailSearchPage(
          checklist: _checklist,
          itemsById: _itemsById,
          onChanged: _applySearchChanges,
          checklistRepository: widget.checklistRepository,
          itemRepository: widget.itemRepository,
        ),
      ),
    );
  }

  void _applySearchChanges(Checklist updated, Map<String, Item> itemsById) {
    if (!mounted) return;
    setState(() {
      _checklist = updated;
      _checklistFuture = Future.value(updated);
      _itemsById = itemsById;
    });
  }

  Future<void> _openItem(ChecklistLineItem line) async {
    if (line.referenceType != 'item') return;
    final item = _itemsById[line.referenceId];
    if (item == null) return;
    final result = await showItemDetailSheet(
      context: context,
      item: item,
      itemRepository: widget.itemRepository,
    );
    if (!mounted) return;
    if (result == ItemDetailResult.deleted) {
      _removeDeletedItem(item.id);
    } else if (result == ItemDetailResult.updated) {
      setState(() {
        _checklistFuture = _load();
      });
    }
  }

  void _removeDeletedItem(String itemId) {
    if (!mounted) return;
    setState(() {
      _checklist = _checklist.withoutItem(itemId);
      _checklistFuture = Future.value(_checklist);
    });
  }

  Future<void> _addItems() async {
    final currentIds = _checklist.items
        .where((line) => line.referenceType == 'item')
        .map((line) => line.referenceId)
        .where((id) => id.isNotEmpty)
        .toSet();
    final result = await Navigator.of(context).push<Checklist>(
      MaterialPageRoute<Checklist>(
        builder: (context) => ChecklistImportPage.add(
          checklistId: _checklist.id,
          checklistRepository: widget.checklistRepository,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
          initialSelectedIds: currentIds,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _checklist = result;
      _checklistFuture = Future.value(result);
    });
    try {
      final itemsById = await _loadItemsById(result);
      if (mounted && identical(_checklist, result)) {
        setState(() => _itemsById = itemsById);
      }
    } catch (_) {
      // The saved rows can display their names from the checklist snapshots.
    }
  }

  Future<void> _removeSelected(List<String> lineIds) async {
    final updated = await widget.checklistRepository.removeLineItems(
      checklistId: _checklist.id,
      lineItemIds: lineIds,
    );
    if (!mounted) return;
    setState(() {
      _checklist = updated;
      _checklistFuture = Future.value(updated);
      _removeMode = false;
    });
  }

  void _openMoreActions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (_) => ChecklistMoreActionsSheet(
        onEdit: () {
          Navigator.of(context).pop();
          _openEditSheet();
        },
        onDelete: () {
          Navigator.of(context).pop();
          _confirmDelete();
        },
      ),
    );
  }

  void _openEditSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (_) => ChecklistMetaSheet(
        title: '编辑清单',
        submitLabel: '保存',
        saving: _savingMetadata,
        initialDraft: ChecklistDraft(
          name: _checklist.name,
          targetDate: _checklist.targetDate,
          description: _checklist.description,
        ),
        onSubmit: _updateMetadata,
      ),
    );
  }

  Future<void> _updateMetadata(ChecklistDraft draft) async {
    if (_savingMetadata) return;
    setState(() => _savingMetadata = true);
    try {
      final updated = await widget.checklistRepository.updateChecklist(
        checklistId: _checklist.id,
        name: draft.name,
        targetDate: draft.targetDate,
        description: draft.description,
      );
      if (!mounted) return;
      setState(() {
        _checklist = updated;
        _checklistFuture = Future.value(updated);
        _savingMetadata = false;
      });
      Navigator.of(context).pop();
      _showSuccess('修改成功');
    } catch (_) {
      if (mounted) AppToast.show(context, '保存失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _savingMetadata = false);
    }
  }

  Future<void> _confirmDelete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (_) => const DeleteChecklistDialog(),
    );
    if (shouldDelete != true || !mounted) return;
    try {
      await widget.checklistRepository.deleteChecklist(_checklist.id);
      if (!mounted) return;
      AppToast.show(context, '删除成功', success: true);
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) AppToast.show(context, '删除失败，请稍后重试');
    }
  }

  @override
  Widget build(BuildContext context) {
    final unchecked = _checklist.items.where((line) => !line.checked);
    final checkedLines = _checklist.items.where((line) => line.checked);
    final lines = [...unchecked, ...checkedLines];
    if (_removeMode) {
      return ItemRemovalView(
        contextLabel: checklistDisplayDate(_checklist.targetDate),
        contextIcon: Icons.access_time_rounded,
        sectionTitle: '装备清单',
        gradientColors: checklistGradientColors,
        entries: [
          for (final line in lines)
            RemovalEntry(
              id: line.id,
              name: checklistLineName(line, _itemsById[line.referenceId]),
              item: _itemsById[line.referenceId],
              checked: line.checked,
            ),
        ],
        onCancel: () => setState(() => _removeMode = false),
        onRemove: _removeSelected,
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: ChecklistScaffold(
        bottomBar: ChecklistBottomActionBar(
          onLeft: _addItems,
          onRight: lines.isEmpty || _updatingIds.isNotEmpty
              ? null
              : () => setState(() => _removeMode = true),
        ),
        children: [
          ChecklistTopBar(
            title: _checklist.name,
            leading: Icons.chevron_left_rounded,
            trailing: Icons.more_horiz_rounded,
            onLeadingTap: () => Navigator.of(context).pop(),
            onTrailingTap: _openMoreActions,
          ),
          Expanded(
            child: FutureBuilder<Checklist>(
              future: _checklistFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError && _checklist.items.isEmpty) {
                  return ChecklistErrorView(
                    message: snapshot.error.toString(),
                    onRetry: () => setState(() {
                      _checklistFuture = _load();
                    }),
                  );
                }
                return ListView(
                  padding: ListingStyle.listPadding(top: 16, bottom: 108),
                  children: [
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30 - ListingStyle.inset,
                      ),
                      child: ChecklistDetailMeta(
                        checklist: _checklist,
                        checked: checkedLines.length,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30 - ListingStyle.inset,
                      ),
                      child: ChecklistDetailSectionTitle(onSearch: _openSearch),
                    ),
                    for (final line in lines) ...[
                      ChecklistLineCard(
                        line: line,
                        item: _itemsById[line.referenceId],
                        updating: _updatingIds.contains(line.id),
                        onTap: () => _openItem(line),
                        onToggle: () => _toggleLine(line),
                      ),
                      const SizedBox(height: ListingCard.spacing),
                    ],
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Center(child: CircularProgressIndicator()),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
