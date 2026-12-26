import 'package:flutter/material.dart';

import '../../../../shared/widgets/listing_style.dart';
import '../../../items/data/item.dart';
import '../../../items/presentation/widgets/item_icon_image.dart';

class PackAvatar extends StatelessWidget {
  const PackAvatar({super.key, required this.items, this.coverSize});

  final Iterable<Item?> items;
  final double? coverSize;

  List<Item> _members() {
    final members = <Item>[];
    var hasDefault = false;
    // Limit before filtering: a missing item or duplicate default never
    // promotes the fifth item. Network errors cannot change the layout.
    for (final item in items.take(4).whereType<Item>()) {
      if (item.avatarUrls.isEmpty) {
        if (hasDefault) continue;
        hasDefault = true;
      }
      members.add(item);
    }
    return members;
  }

  @override
  Widget build(BuildContext context) {
    final members = _members();
    final size = coverSize ?? 72;
    final expanded = coverSize != null;
    final emptySize = expanded ? size * .70 : 56.0;
    final names = members.map((item) => item.name).join('，');
    return Semantics(
      label: expanded && names.isNotEmpty ? '套组封面，$names' : '套组封面',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: expanded
                ? ListingStyle.surface.withValues(alpha: 0.8)
                : Colors.white,
            borderRadius: BorderRadius.circular(expanded ? 20 : 14),
          ),
          child: Center(
            child: members.isEmpty
                ? Image.asset(
                    'assets/preset_avatars/pack/open_box.webp',
                    width: emptySize,
                    height: emptySize,
                  )
                : _grid(members),
          ),
        ),
      ),
    );
  }

  Widget _grid(List<Item> members) {
    final cover = coverSize;
    // The 168-wide cover fits two 70-wide icons with a 6-wide gutter.
    final gap = cover == null ? 0.0 : cover * 6 / 168;
    final cell = cover == null ? 32.0 : cover * 70 / 168;
    final size = members.length == 1
        ? (cover == null ? 40.0 : cover * .61)
        : cell;
    Widget row(Iterable<Item> items) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: [
        for (final item in items)
          _Thumbnail(item: item, size: size, tiled: cover != null),
      ],
    );

    if (members.length <= 2) return row(members);
    final split = members.length - 2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: [row(members.take(split)), row(members.skip(split))],
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.item,
    required this.size,
    required this.tiled,
  });

  final Item item;
  final double size;
  final bool tiled;

  @override
  Widget build(BuildContext context) {
    final url = item.avatarUrls.firstOrNull;
    final fallback = ItemIconImage(url: item.iconUrl, size: size, tiled: tiled);
    if (url == null || url == item.iconUrl) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(tiled ? size * .24 : 5),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
