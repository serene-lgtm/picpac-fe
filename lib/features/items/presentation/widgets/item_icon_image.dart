import 'package:flutter/material.dart';

const itemIconBackground = Color(0xFFD4E2DD);

class ItemIconImage extends StatelessWidget {
  const ItemIconImage({
    super.key,
    required this.url,
    required this.size,
    this.presetKey,
    this.tiled = false,
  });

  final String url;
  final double size;
  final String? presetKey;
  final bool tiled;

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
              'assets/preset_item_tiles/$key.webp',
              fit: BoxFit.contain,
              cacheWidth: (size * 3).ceil(),
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => _remoteIcon(),
            )
          : _remoteIcon(),
    );
  }

  Widget _remoteIcon() {
    // Embedded icons share the surrounding tile or pack background.
    final fallback = DefaultItemCover(
      iconSize: size,
      backgroundColor: Colors.transparent,
      tiled: tiled,
    );
    if (url.isEmpty) return fallback;
    return Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class DefaultItemCover extends StatelessWidget {
  const DefaultItemCover({
    super.key,
    required this.iconSize,
    this.backgroundColor = itemIconBackground,
    this.tiled = false,
  });

  static const asset = 'assets/common/cover.webp';
  static const tileAsset = 'assets/common/cover_tile.webp';
  final double iconSize;
  final Color backgroundColor;
  final bool tiled;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      tiled ? tileAsset : asset,
      width: iconSize,
      height: iconSize,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    if (tiled) return image;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(child: image),
    );
  }
}
