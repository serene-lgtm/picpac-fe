import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/action_sheet_layout.dart';
import '../../../../shared/widgets/creation_sheet_selector.dart';
import '../../data/item.dart';
import 'item_photo_carousel.dart';
import 'item_shared_widgets.dart';

class ItemDetailView extends StatelessWidget {
  const ItemDetailView({
    super.key,
    required this.item,
    required this.category,
    required this.onEdit,
    required this.onDelete,
    required this.onRetry,
    required this.loading,
  });

  final Item item;
  final String category;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onRetry;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final info = _ItemInfo(item: item, onDelete: onDelete, onRetry: onRetry);
    return ActionSheetLayout(
      leading: category.isEmpty
          ? const SizedBox.shrink()
          : CreationSheetSelector(
              iconAsset: 'assets/common/create_category.svg',
              label: category,
              onTap: null,
            ),
      label: '编辑',
      busy: loading,
      onPressed: onEdit,
      content: item.photos.isEmpty
          ? info
          : LayoutBuilder(
              builder: (context, constraints) {
                final height = (constraints.maxWidth + 16)
                    .clamp(0.0, MediaQuery.sizeOf(context).height * .54)
                    .toDouble();
                return Stack(
                  children: [
                    SizedBox(
                      height: height,
                      child: ItemPhotoCarousel(
                        key: ValueKey(item.photos.map((p) => p.id).join('/')),
                        photos: item.photos,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        top: height - ItemPhotoCarousel.overlap,
                      ),
                      child: info,
                    ),
                    const Positioned(
                      right: 16,
                      top: 12,
                      child: SheetCloseButton(overPhoto: true),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _ItemInfo extends StatelessWidget {
  const _ItemInfo({
    required this.item,
    required this.onDelete,
    required this.onRetry,
  });

  final Item item;
  final VoidCallback? onDelete;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final compact = item.photos.isEmpty;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ItemPhotoCarousel.overlap),
        ),
      ),
      padding: EdgeInsets.fromLTRB(24, compact ? 24 : 10, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (compact) ...[
                ItemImageFrame(
                  item: item,
                  size: 60,
                  iconSize: 60,
                  borderRadius: 12,
                  tiled: true,
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Text(item.name, style: PicpacTypography.listTitle),
              ),
              IconButton(
                tooltip: '删除物品',
                onPressed: onDelete,
                icon: const Icon(
                  CupertinoIcons.trash,
                  size: 21,
                  color: Color(0xFFF7418F),
                ),
              ),
              if (compact) const SheetCloseButton(),
            ],
          ),
          if (item.description.trim().isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: compact ? 16 : 6, right: 8),
              child: Text(item.description, style: PicpacTypography.body),
            ),
          if (onRetry != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('详情加载失败，点击重试'),
            ),
        ],
      ),
    );
  }
}
