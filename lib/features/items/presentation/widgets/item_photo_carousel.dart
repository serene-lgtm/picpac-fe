import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/fullscreen_image.dart';
import '../../data/item.dart';

class ItemPhotoCarousel extends StatefulWidget {
  const ItemPhotoCarousel({super.key, required this.photos});

  // The rounded information panel covers the lower edge of the photo.
  static const overlap = 24.0;
  final List<ItemPhoto> photos;

  @override
  State<ItemPhotoCarousel> createState() => _ItemPhotoCarouselState();
}

class _ItemPhotoCarouselState extends State<ItemPhotoCarousel> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final originals = photos.map((photo) => photo.bestSourceUrl).toList();
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: PageView.builder(
            itemCount: photos.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) => ImagePreview(
              sourceUrl: originals[index],
              sourceUrls: originals,
              initialIndex: index,
              child: Image.network(
                photos[index].bestDisplayUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : const Center(child: CircularProgressIndicator()),
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text('照片加载失败，点击查看原图', style: PicpacTypography.body),
                ),
              ),
            ),
          ),
        ),
        if (photos.length > 1)
          Positioned(
            right: 20,
            bottom: ItemPhotoCarousel.overlap + 20,
            child: IgnorePointer(
              child: Container(
                alignment: Alignment.center,
                constraints: const BoxConstraints(minWidth: 52, minHeight: 26),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: const ShapeDecoration(
                  color: Color(0x99132B29),
                  shape: StadiumBorder(),
                ),
                child: Text(
                  '${_index + 1} / ${photos.length}',
                  style: PicpacTypography.caption.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
