import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../data/item.dart';
import 'item_icon_image.dart';
import 'item_shared_widgets.dart';

const removalColor = Color(0xFFFF4D49);

class ItemRemovalTile extends StatelessWidget {
  static const _imageSize = 76.0;
  static const _photoSize = 64.0;

  const ItemRemovalTile({
    super.key,
    required this.name,
    required this.item,
    required this.checked,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Item? item;
  final bool checked;
  final bool selected;
  final VoidCallback? onTap;

  Widget _image() {
    final source = item;
    if (source == null) {
      return const SizedBox.square(
        dimension: _photoSize,
        child: DefaultItemCover(iconSize: 56),
      );
    }
    if (source.iconUrl.isNotEmpty && source.bestImageUrl == source.iconUrl) {
      return ItemIconImage(url: source.iconUrl, size: _imageSize);
    }
    return ItemImageFrame(
      item: source,
      size: _photoSize,
      iconSize: 56,
      borderRadius: 8,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: selected,
      enabled: onTap != null,
      label: '移除$name',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: selected ? const Color(0xFFFFEBEB) : const Color(0xE0EAFFFB),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? removalColor : Colors.white),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.remove_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 32,
                  color: selected ? removalColor : const Color(0xFF637681),
                ),
                const SizedBox(width: 6),
                SizedBox.square(
                  dimension: _imageSize,
                  child: Center(child: _image()),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PicpacTypography.listTitle.copyWith(
                      color: checked
                          ? const Color(0xFF65716F)
                          : PicpacTypography.ink,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
