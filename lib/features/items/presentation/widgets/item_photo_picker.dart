part of 'add_item_sheet.dart';

const _photoTileSize = 60.0;

class _PhotoPickerGrid extends StatelessWidget {
  const _PhotoPickerGrid({
    required this.existingPhotos,
    required this.newPhotos,
    required this.enabled,
    required this.maxPhotos,
    required this.onAdd,
    required this.onRemoveExisting,
    required this.onRemoveNew,
  });

  final List<ItemPhoto> existingPhotos;
  final List<_PendingItemPhoto> newPhotos;
  final bool enabled;
  final int maxPhotos;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemoveExisting;
  final ValueChanged<int> onRemoveNew;

  @override
  Widget build(BuildContext context) {
    final total = existingPhotos.length + newPhotos.length;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var index = 0; index < existingPhotos.length; index += 1)
          _PhotoTile(
            enabled: enabled,
            onRemove: () => onRemoveExisting(index),
            child: _RemotePhotoImage(photo: existingPhotos[index]),
          ),
        for (var index = 0; index < newPhotos.length; index += 1)
          _PhotoTile(
            enabled: enabled,
            onRemove: () => onRemoveNew(index),
            child: Image.memory(
              newPhotos[index].bytes,
              fit: BoxFit.cover,
              cacheWidth: _AddItemSheetState._previewCacheSize,
              gaplessPlayback: true,
            ),
          ),
        if (total < maxPhotos)
          IconButton(
            tooltip: '添加照片',
            onPressed: enabled ? onAdd : null,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFE4F6EE),
              foregroundColor: Theme.of(context).colorScheme.primary,
              fixedSize: const Size.square(_photoTileSize),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 30),
          ),
        Text('照片 $total/$maxPhotos', style: PicpacTypography.caption),
      ],
    );
  }
}

class _PendingItemPhoto {
  const _PendingItemPhoto({
    required this.fileName,
    required this.contentType,
    required this.bytes,
  });

  final String fileName;
  final String contentType;
  final Uint8List bytes;
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.child,
    required this.enabled,
    required this.onRemove,
  });

  final Widget child;
  final bool enabled;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _photoTileSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
          ),
          Positioned(
            right: -7,
            top: -7,
            child: GestureDetector(
              onTap: enabled ? onRemove : null,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF5757),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemotePhotoImage extends StatelessWidget {
  const _RemotePhotoImage({required this.photo});

  final ItemPhoto photo;

  @override
  Widget build(BuildContext context) {
    final imageUrl = photo.bestDisplayUrl;
    if (imageUrl.isEmpty) {
      return const Icon(
        Icons.photo_camera_outlined,
        color: Color(0xFF4DBDBB),
        size: 30,
      );
    }
    return ImagePreview(
      sourceUrl: photo.bestSourceUrl,
      child: Image.network(
        imageUrl,
        fit: BoxFit.cover,
        cacheWidth: _AddItemSheetState._previewCacheSize,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.photo_camera_outlined,
            color: Color(0xFF4DBDBB),
            size: 30,
          );
        },
      ),
    );
  }
}
