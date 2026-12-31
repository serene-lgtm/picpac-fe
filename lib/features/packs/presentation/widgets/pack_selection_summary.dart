part of '../pages/create_pack_page.dart';

class _PackSelectionSummary extends StatelessWidget {
  const _PackSelectionSummary({required this.items});

  final Iterable<Item> items;

  static const _limit = 3;
  static const _size = 32.0;
  static const _step = 22.0;
  static const _border = 1.5;
  static const _imageSize = _size - 2 * _border;

  @override
  Widget build(BuildContext context) {
    final count = items.length;
    // Show recent picks without changing the insertion order used by the cover.
    final preview = items.skip(count > _limit ? count - _limit : 0).toList();
    return Row(
      children: [
        if (preview.isNotEmpty) ...[
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ExcludeSemantics(
                child: SizedBox(
                  width: _size + (preview.length - 1) * _step,
                  height: _size,
                  child: Stack(
                    children: [
                      for (var i = 0; i < preview.length; i++)
                        Positioned(
                          key: ValueKey(preview[i].id),
                          left: i * _step,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(_border),
                              child: ItemImageFrame(
                                item: preview[i],
                                size: _imageSize,
                                iconSize: _imageSize,
                                borderRadius: 7,
                                tiled: true,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Text(
          '已选 $count 项',
          style: PicpacTypography.label.copyWith(color: PicpacTypography.ink),
        ),
      ],
    );
  }
}
