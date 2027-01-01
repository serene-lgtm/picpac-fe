import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/listing_card.dart';
import '../../data/item.dart';
import 'item_icon_image.dart';
import 'item_shared_widgets.dart';

/// Snapshots and unresolved items use the same tiled cover as the library.
class ItemListingAvatar extends StatelessWidget {
  const ItemListingAvatar({super.key, required this.item});

  final Item? item;

  @override
  Widget build(BuildContext context) {
    const size = ListingCard.leadingSize;
    const radius = 12.0;
    final source = item;
    if (source == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: const SizedBox.square(
          dimension: size,
          child: DefaultItemCover(iconSize: size, tiled: true),
        ),
      );
    }
    return ItemImageFrame(
      item: source,
      size: size,
      iconSize: size,
      borderRadius: radius,
      tiled: true,
    );
  }
}

class ItemListingTile extends StatelessWidget {
  const ItemListingTile({
    super.key,
    required this.item,
    required this.title,
    required this.onTap,
    this.description = '',
    this.trailing,
    this.checked = false,
  });

  final Item? item;
  final String title;
  final VoidCallback? onTap;
  final String description;
  final Widget? trailing;
  final bool checked;

  @override
  Widget build(BuildContext context) {
    final category = item?.categoryName ?? '';
    return ListingCard(
      leading: ItemListingAvatar(item: item),
      title: title,
      titleStyle: checked
          ? PicpacTypography.listTitle.copyWith(
              color: const Color(0xFF65716F),
              decoration: TextDecoration.lineThrough,
            )
          : onTap == null
          ? PicpacTypography.listTitle.copyWith(color: PicpacTypography.muted)
          : null,
      caption: category.isEmpty ? description.trim() : category,
      captionMaxLines: 1,
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class SelectableItemTile extends StatelessWidget {
  const SelectableItemTile({
    super.key,
    required this.item,
    required this.title,
    required this.selected,
    required this.locked,
    required this.onTap,
    this.description = '',
  });

  final Item? item;
  final String title;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;
  final String description;

  @override
  Widget build(BuildContext context) {
    return ItemListingTile(
      item: item,
      title: title,
      description: description,
      onTap: locked ? null : onTap,
      trailing: SizedBox.square(
        dimension: kMinInteractiveDimension,
        child: Center(
          child: ItemSelectionCircle(selected: selected, locked: locked),
        ),
      ),
    );
  }
}
