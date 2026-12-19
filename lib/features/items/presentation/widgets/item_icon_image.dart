import 'package:flutter/material.dart';

class ItemIconImage extends StatelessWidget {
  const ItemIconImage({
    super.key,
    required this.url,
    required this.size,
    this.presetKey,
  });

  final String url;
  final double size;
  final String? presetKey;

  static const _bundledKeys = {
    'phone',
    'power_bank',
    'charging_cable',
    'headphones',
    'camera',
    'charger',
    'ipad',
    'laptop',
    'id_card',
    'thermos',
    'tissues',
    'sanitary_pads',
    'cold_medicine',
    'painkillers',
    'anti_inflammatory',
    'toothbrush',
    'toothpaste',
    'toner',
    'face_cream',
    'lip_balm',
  };

  // Personal items expose the preset key only in the signed icon's object path.
  static final _iconPath = RegExp(
    r'(?:^|/)item_icons/[a-z0-9_]+/([a-z0-9_]+)\.webp$',
  );

  @override
  Widget build(BuildContext context) {
    final key =
        presetKey ??
        _iconPath.firstMatch(Uri.tryParse(url)?.path ?? '')?.group(1);
    return SizedBox.square(
      dimension: size,
      child: _bundledKeys.contains(key)
          ? Image.asset(
              'assets/preset_items/$key.webp',
              fit: BoxFit.contain,
              cacheWidth: (size * 3).ceil(),
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => _remoteIcon(),
            )
          : _remoteIcon(),
    );
  }

  Widget _remoteIcon() {
    if (url.isEmpty) return DefaultItemCover(iconSize: size);
    return Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => DefaultItemCover(iconSize: size),
    );
  }
}

class DefaultItemCover extends StatelessWidget {
  const DefaultItemCover({super.key, required this.iconSize});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final giftSize = (constraints.biggest.shortestSide * 0.5).clamp(
          0.0,
          iconSize,
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFD4E2DD),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: SizedBox(
              width: giftSize,
              height: giftSize,
              child: FittedBox(
                fit: BoxFit.contain,
                clipBehavior: Clip.hardEdge,
                // Remove the asset's transparent margins, then size the visible
                // gift to half the cover, matching the server default cover.
                child: SizedBox(
                  width: 961,
                  height: 1112,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        left: -304,
                        top: -553,
                        width: 2000,
                        height: 2000,
                        child: Image.asset('assets/common/gift_box.png'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
