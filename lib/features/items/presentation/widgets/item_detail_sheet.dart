import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/fullscreen_image.dart';
import '../../data/item.dart';
import '../../data/item_repository.dart';
import 'add_item_sheet.dart';
import 'item_detail_result.dart';
import 'item_shared_widgets.dart';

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
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.black,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '该物品也会从所有相关套组和清单中移除。',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF465258),
                    height: 1.45,
                  ),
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
                    child: const Text(
                      '删除',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text(
                    '取消',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final imageSize = (screenWidth * 0.54).clamp(190.0, 224.0).toDouble();
    if (_editing) {
      return AddItemSheet(
        initialItem: _item,
        title: '编辑物品',
        submitLabel: '保存',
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
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: FutureBuilder<Item>(
            future: _itemFuture,
            initialData: _item,
            builder: (context, snapshot) {
              final item = snapshot.data ?? _item;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ItemSheetHeader(
                      title: '查看物品',
                      onClose: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(height: 20),
                    if (item.photos.isNotEmpty) ...[
                      Center(
                        child: _ItemPhotoCarousel(item: item, size: imageSize),
                      ),
                      const SizedBox(height: 24),
                    ],
                    Text(
                      item.name,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.black,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (item.categoryName.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ItemCategoryPill(label: item.categoryName),
                    ],
                    const SizedBox(height: 10),
                    Container(height: 1, color: const Color(0xFFE1E4E8)),
                    const SizedBox(height: 12),
                    Text(
                      item.description.isEmpty ? '暂无描述' : item.description,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFF465258),
                        fontSize: 16,
                        height: 1.45,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: ItemSheetActionButton(
                            label: '编辑',
                            color: const Color(0xFF4DBDBB),
                            onPressed: _openEdit,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: ItemSheetActionButton(
                            label: '删除',
                            color: const Color(0xFFFF5757),
                            onPressed: _deleting
                                ? null
                                : () => _confirmDelete(item),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ItemPhotoCarousel extends StatefulWidget {
  const _ItemPhotoCarousel({required this.item, required this.size});

  final Item item;
  final double size;

  @override
  State<_ItemPhotoCarousel> createState() => _ItemPhotoCarouselState();
}

class _ItemPhotoCarouselState extends State<_ItemPhotoCarousel> {
  late final PageController _controller;
  var _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void didUpdateWidget(covariant _ItemPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.displayImageUrls.join('\n') !=
        widget.item.displayImageUrls.join('\n')) {
      _index = 0;
      if (_controller.hasClients) _controller.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageUrls = widget.item.photos
        .map((photo) => photo.bestDisplayUrl)
        .toList(growable: false);
    if (imageUrls.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: PageView.builder(
              controller: _controller,
              itemCount: imageUrls.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) {
                return ImagePreview(
                  sourceUrl: widget.item.photos[index].bestSourceUrl,
                  sourceUrls: widget.item.photos
                      .map((photo) => photo.bestSourceUrl)
                      .toList(),
                  initialIndex: index,
                  child: Image.network(
                    imageUrls[index],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(child: Text('照片加载失败，点击查看原图'));
                    },
                  ),
                );
              },
            ),
          ),
        ),
        if (imageUrls.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < imageUrls.length; index += 1)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: index == _index ? 14 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: index == _index
                        ? const Color(0xFF4DBDBB)
                        : const Color(0xFFD8DDE2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
