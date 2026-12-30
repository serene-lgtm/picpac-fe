import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/item.dart';
import '../../data/item_repository.dart';
import 'add_item_sheet.dart';
import 'item_detail_result.dart';
import 'item_detail_view.dart';

Future<ItemDetailResult?> showItemDetailSheet({
  required BuildContext context,
  required Item item,
  required ItemRepository itemRepository,
  List<ItemCategory> categories = const [],
  ValueChanged<Item>? onUpdated,
}) async {
  // A drag, barrier tap or system back dismisses the sheet without a result.
  ItemDetailResult? savedResult;
  final result = await showModalBottomSheet<ItemDetailResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.46),
    builder: (context) => _ItemDetailSheet(
      item: item,
      itemRepository: itemRepository,
      categories: categories,
      onUpdated: (updated) {
        savedResult = ItemDetailResult.updated;
        onUpdated?.call(updated);
      },
    ),
  );
  return result ?? savedResult;
}

class _ItemDetailSheet extends StatefulWidget {
  const _ItemDetailSheet({
    required this.item,
    required this.itemRepository,
    required this.categories,
    required this.onUpdated,
  });

  final Item item;
  final ItemRepository itemRepository;
  final List<ItemCategory> categories;
  final ValueChanged<Item> onUpdated;

  @override
  State<_ItemDetailSheet> createState() => _ItemDetailSheetState();
}

class _ItemDetailSheetState extends State<_ItemDetailSheet> {
  late Future<Item> _itemFuture;
  late Item _item;
  late List<ItemCategory> _categories;
  bool _deleting = false;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _categories = widget.categories;
    _itemFuture = _loadItem();
    if (_categories.isEmpty) {
      unawaited(_loadCategories());
    }
  }

  Future<Item> _loadItem() async {
    final item = await widget.itemRepository.getItem(widget.item.id);
    _item = item;
    return item;
  }

  Future<void> _loadCategories() async {
    final List<ItemCategory> categories;
    try {
      categories = await widget.itemRepository.listCategories();
    } catch (_) {
      return;
    }
    if (mounted) setState(() => _categories = categories);
  }

  void _openEdit() {
    setState(() => _editing = true);
  }

  void _cancelEdit() {
    if (!mounted) return;
    setState(() => _editing = false);
  }

  void _handleUpdated(Item updated) {
    if (!mounted) return;
    setState(() {
      _item = updated;
      _itemFuture = Future.value(updated);
      _editing = false;
    });
    widget.onUpdated(updated);
    AppToast.show(context, '修改成功', success: true);
  }

  Future<void> _confirmDelete(Item item) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 54),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 34, 28, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/common/trash.svg',
                  width: 126,
                  height: 126,
                  semanticsLabel: '删除物品',
                ),
                const SizedBox(height: 20),
                Text(
                  '确认删除该物品吗？',
                  textAlign: TextAlign.center,
                  style: PicpacTypography.contentTitle,
                ),
                const SizedBox(height: 10),
                Text(
                  '该物品也会从所有相关套组和清单中移除。',
                  textAlign: TextAlign.center,
                  style: PicpacTypography.body,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 158,
                  height: 50,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFF5757),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      elevation: 8,
                      shadowColor: const Color(0x33000000),
                    ),
                    child: Text('删除', style: PicpacTypography.action),
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    '取消',
                    style: PicpacTypography.action.copyWith(
                      color: PicpacTypography.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (shouldDelete != true || _deleting || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.itemRepository.deleteItem(item.id);
      if (!mounted) return;
      AppToast.show(context, '删除成功', success: true);
      Navigator.of(context).pop(ItemDetailResult.deleted);
    } catch (_) {
      if (mounted) AppToast.show(context, '删除失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      return AddItemSheet(
        initialItem: _item,
        categories: _categories,
        popOnSubmit: false,
        onSubmitted: _handleUpdated,
        onCancel: _cancelEdit,
        onSubmit: (name, categoryId, description, photos) {
          return widget.itemRepository.updateItem(
            itemId: _item.id,
            name: name,
            categoryId: categoryId,
            description: description,
            photos: photos,
          );
        },
      );
    }
    return FutureBuilder<Item>(
      future: _itemFuture,
      initialData: _item,
      builder: (context, snapshot) {
        final item = snapshot.data ?? _item;
        final ready =
            snapshot.connectionState == ConnectionState.done && !_deleting;
        final category = item.categoryName.isNotEmpty
            ? item.categoryName
            : _categories
                  .where((c) => c.id == item.categoryId)
                  .firstOrNull
                  ?.name;
        return ItemDetailView(
          item: item,
          category: category ?? '',
          loading: snapshot.connectionState == ConnectionState.waiting,
          onRetry: snapshot.hasError
              ? () => setState(() => _itemFuture = _loadItem())
              : null,
          onEdit: ready && !snapshot.hasError ? _openEdit : null,
          onDelete: ready ? () => _confirmDelete(item) : null,
        );
      },
    );
  }
}
