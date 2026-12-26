class ItemCategory {
  const ItemCategory({required this.id, required this.key, required this.name});

  final String id;
  final String key;
  final String name;

  factory ItemCategory.fromJson(Map<String, dynamic> json) {
    return ItemCategory(
      id: _stringFrom(json, const ['id', '_id']) ?? '',
      key: _stringFrom(json, const ['key']) ?? '',
      name: _stringFrom(json, const ['name']) ?? '',
    );
  }
}

class ItemDraft {
  const ItemDraft({
    required this.name,
    this.description = '',
    this.categoryId = '',
    this.categoryKey = '',
    this.categoryName = '',
  });

  final String name;
  final String description;
  final String categoryId;
  final String categoryKey;
  final String categoryName;

  ItemDraft copyWith({
    String? name,
    String? description,
    String? categoryId,
    String? categoryKey,
    String? categoryName,
  }) {
    return ItemDraft(
      name: name ?? this.name,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      categoryKey: categoryKey ?? this.categoryKey,
      categoryName: categoryName ?? this.categoryName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      if (description.trim().isNotEmpty) 'description': description.trim(),
      if (categoryId.trim().isNotEmpty) 'category_id': categoryId.trim(),
    };
  }

  factory ItemDraft.fromJson(Map<String, dynamic> json) {
    return ItemDraft(
      name: _stringFrom(json, const ['name']) ?? '',
      description: _stringFrom(json, const ['description']) ?? '',
      categoryId: _stringFrom(json, const ['category_id', 'categoryId']) ?? '',
      categoryKey:
          _stringFrom(json, const ['category_key', 'categoryKey']) ?? '',
      categoryName:
          _stringFrom(json, const ['category_name', 'categoryName']) ?? '',
    );
  }
}

class ItemPhoto {
  const ItemPhoto({
    required this.id,
    this.sourceImageUrl = '',
    this.displayImageUrl = '',
  });

  final String id;
  final String sourceImageUrl;
  final String displayImageUrl;

  String get bestDisplayUrl {
    if (displayImageUrl.isNotEmpty) return displayImageUrl;
    return sourceImageUrl;
  }

  String get bestSourceUrl {
    if (sourceImageUrl.isNotEmpty) return sourceImageUrl;
    return displayImageUrl;
  }

  ItemPhoto normalizeImageUrls(String Function(String url) normalize) {
    return ItemPhoto(
      id: id,
      sourceImageUrl: normalize(sourceImageUrl),
      displayImageUrl: normalize(displayImageUrl),
    );
  }

  factory ItemPhoto.fromJson(Map<String, dynamic> json) {
    return ItemPhoto(
      id: _stringFrom(json, const ['id', '_id']) ?? '',
      sourceImageUrl:
          _stringFrom(json, const [
            'source_image_url',
            'sourceImageUrl',
            'sourceImageURL',
            'SourceImageUrl',
            'SourceImageURL',
          ]) ??
          '',
      displayImageUrl:
          _stringFrom(json, const [
            'image_url',
            'imageUrl',
            'imageURL',
            'ImageUrl',
            'ImageURL',
            'display_image_url',
            'displayImageUrl',
            'displayImageURL',
          ]) ??
          '',
    );
  }
}

class Item {
  const Item({
    required this.id,
    required this.name,
    this.userId = '',
    this.categoryId = '',
    this.categoryKey = '',
    this.categoryName = '',
    this.description = '',
    this.coverImageUrl = '',
    this.iconUrl = '',
    this.photos = const [],
    this.sourceImageUrl = '',
    this.imageThumbnailUrl = '',
    this.aiRenderedImageUrl = '',
    this.status = '',
  });

  final String id;
  final String userId;
  final String categoryId;
  final String categoryKey;
  final String categoryName;
  final String name;
  final String description;
  final String coverImageUrl;
  final String iconUrl;
  final List<ItemPhoto> photos;
  final String sourceImageUrl;
  final String imageThumbnailUrl;
  final String aiRenderedImageUrl;
  final String status;

  String get bestImageUrl {
    final urls = imageUrls;
    return urls.isEmpty ? '' : urls.first;
  }

  List<String> get imageUrls {
    final urls = <String>[];
    for (final url in [
      if (coverImageUrl != iconUrl) coverImageUrl,
      for (final photo in photos) photo.bestDisplayUrl,
      iconUrl,
      if (photos.isEmpty && coverImageUrl.isEmpty) ...[
        imageThumbnailUrl,
        if (imageThumbnailUrl.isEmpty) ...[
          aiRenderedImageUrl,
          if (aiRenderedImageUrl.isEmpty) sourceImageUrl,
        ],
      ],
    ]) {
      if (url.isNotEmpty && !urls.contains(url)) {
        urls.add(url);
      }
    }
    return urls;
  }

  // Ignore signed placeholders in older responses, including legacy JPGs.
  static bool _isDefaultCover(String url) {
    final path = Uri.tryParse(url)?.path ?? '';
    return '/$path'.contains('/items/default/');
  }

  List<String> get avatarUrls =>
      imageUrls.where((url) => !_isDefaultCover(url)).toList(growable: false);

  List<String> get displayImageUrls {
    if (photos.isNotEmpty) {
      return photos
          .map((photo) => photo.bestDisplayUrl)
          .toList(growable: false);
    }
    final url = bestImageUrl;
    return url.isEmpty ? const [] : [url];
  }

  List<String> get sourceImageUrls {
    // The cover and legacy image fields are alternate representations, not
    // additional photos. Signed URLs can differ even for the same image.
    final photoUrls = photos
        .map((photo) => photo.bestSourceUrl)
        .where((url) => url.isNotEmpty)
        .toList(growable: false);
    if (photoUrls.isNotEmpty) return photoUrls;

    final urls = <String>[];
    for (final url in [
      sourceImageUrl,
      coverImageUrl,
      imageThumbnailUrl,
      aiRenderedImageUrl,
    ]) {
      if (url.isNotEmpty && !urls.contains(url)) {
        urls.add(url);
      }
    }
    return urls;
  }

  Item normalizeImageUrls(String Function(String url) normalize) {
    return Item(
      id: id,
      userId: userId,
      categoryId: categoryId,
      categoryKey: categoryKey,
      categoryName: categoryName,
      name: name,
      description: description,
      coverImageUrl: normalize(coverImageUrl),
      iconUrl: normalize(iconUrl),
      photos: photos
          .map((photo) => photo.normalizeImageUrls(normalize))
          .toList(growable: false),
      sourceImageUrl: normalize(sourceImageUrl),
      imageThumbnailUrl: normalize(imageThumbnailUrl),
      aiRenderedImageUrl: normalize(aiRenderedImageUrl),
      status: status,
    );
  }

  factory Item.fromJson(Map<String, dynamic> json) {
    final imageJson = json['image'];
    final nestedImage = imageJson is Map<String, dynamic>
        ? imageJson
        : const <String, dynamic>{};
    // The legacy image search also sees cover_image_url. Exclude placeholders
    // before they can become a source, thumbnail, or rendered image.
    final deepUrls = _deepImageStrings(
      json,
    ).where((url) => !_isDefaultCover(url)).toList(growable: false);
    final cover =
        _stringFrom(json, const [
          'cover_image_url',
          'coverImageUrl',
          'coverImageURL',
          'CoverImageUrl',
          'CoverImageURL',
        ]) ??
        '';
    final photosJson = json['photos'];
    final photos = photosJson is List
        ? photosJson
              .whereType<Map<String, dynamic>>()
              .map(ItemPhoto.fromJson)
              .where((photo) => photo.bestDisplayUrl.isNotEmpty)
              .toList(growable: false)
        : const <ItemPhoto>[];
    return Item(
      id: _stringFrom(json, const ['id', '_id']) ?? '',
      userId: _stringFrom(json, const ['user_id', 'userId']) ?? '',
      categoryId: _stringFrom(json, const ['category_id', 'categoryId']) ?? '',
      categoryKey:
          _stringFrom(json, const ['category_key', 'categoryKey']) ?? '',
      categoryName:
          _stringFrom(json, const ['category_name', 'categoryName']) ?? '',
      name: _stringFrom(json, const ['name']) ?? '',
      description: _stringFrom(json, const ['description']) ?? '',
      iconUrl: _stringFrom(json, const ['icon_url']) ?? '',
      coverImageUrl: _isDefaultCover(cover) ? '' : cover,
      photos: photos,
      sourceImageUrl:
          _stringFrom(json, const [
            'source_image_url',
            'sourceImageUrl',
            'sourceImageURL',
            'SourceImageUrl',
            'SourceImageURL',
            'source_url',
            'sourceUrl',
            'sourceURL',
            'SourceUrl',
            'SourceURL',
            'image_url',
            'imageUrl',
            'imageURL',
            'ImageUrl',
            'ImageURL',
            'url',
            'Url',
            'URL',
            'image',
            'Image',
          ]) ??
          _stringFrom(nestedImage, const [
            'source_image_url',
            'sourceImageUrl',
            'sourceImageURL',
            'SourceImageUrl',
            'SourceImageURL',
            'source_url',
            'sourceUrl',
            'sourceURL',
            'SourceUrl',
            'SourceURL',
            'image_url',
            'imageUrl',
            'imageURL',
            'ImageUrl',
            'ImageURL',
            'url',
            'Url',
            'URL',
          ]) ??
          _firstImageString(deepUrls) ??
          '',
      imageThumbnailUrl:
          _stringFrom(json, const [
            'image_thumbnail_url',
            'imageThumbnailUrl',
            'imageThumbnailURL',
            'ImageThumbnailUrl',
            'ImageThumbnailURL',
            'thumbnail_url',
            'thumbnailUrl',
            'thumbnailURL',
            'ThumbnailUrl',
            'ThumbnailURL',
          ]) ??
          _stringFrom(nestedImage, const [
            'image_thumbnail_url',
            'imageThumbnailUrl',
            'imageThumbnailURL',
            'ImageThumbnailUrl',
            'ImageThumbnailURL',
            'thumbnail_url',
            'thumbnailUrl',
            'thumbnailURL',
            'ThumbnailUrl',
            'ThumbnailURL',
          ]) ??
          _firstImageString(deepUrls, preferredTerms: const ['thumb']) ??
          '',
      aiRenderedImageUrl:
          _stringFrom(json, const [
            'ai_rendered_image_url',
            'aiRenderedImageUrl',
            'aiRenderedImageURL',
            'AIRenderedImageUrl',
            'AIRenderedImageURL',
            'rendered_image_url',
            'renderedImageUrl',
            'renderedImageURL',
            'RenderedImageUrl',
            'RenderedImageURL',
          ]) ??
          _stringFrom(nestedImage, const [
            'ai_rendered_image_url',
            'aiRenderedImageUrl',
            'aiRenderedImageURL',
            'AIRenderedImageUrl',
            'AIRenderedImageURL',
            'rendered_image_url',
            'renderedImageUrl',
            'renderedImageURL',
            'RenderedImageUrl',
            'RenderedImageURL',
          ]) ??
          _firstImageString(deepUrls, preferredTerms: const ['render', 'ai']) ??
          '',
      status: _stringFrom(json, const ['status']) ?? '',
    );
  }
}

String? _stringFrom(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
  }
  return null;
}

List<String> _deepImageStrings(Object? value, [String keyPath = '']) {
  final results = <String>[];
  if (value is Map) {
    for (final entry in value.entries) {
      final key = entry.key.toString();
      final nextPath = keyPath.isEmpty ? key : '$keyPath.$key';
      results.addAll(_deepImageStrings(entry.value, nextPath));
    }
    return results;
  }
  if (value is Iterable) {
    var index = 0;
    for (final item in value) {
      results.addAll(_deepImageStrings(item, '$keyPath.$index'));
      index += 1;
    }
    return results;
  }
  if (value is String && _isImageCandidate(keyPath, value)) {
    results.add(value.trim());
  }
  return results;
}

String? _firstImageString(
  List<String> values, {
  List<String> preferredTerms = const [],
}) {
  for (final term in preferredTerms) {
    for (final value in values) {
      if (value.toLowerCase().contains(term)) return value;
    }
  }
  return values.isEmpty ? null : values.first;
}

bool _isImageCandidate(String keyPath, String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return false;
  final lowerKey = keyPath.toLowerCase();
  final keyLooksRelevant =
      lowerKey.contains('image') ||
      lowerKey.contains('photo') ||
      lowerKey.contains('picture') ||
      lowerKey.contains('thumb') ||
      lowerKey.contains('avatar') ||
      lowerKey.endsWith('url') ||
      lowerKey.endsWith('uri') ||
      lowerKey.endsWith('path');
  if (!keyLooksRelevant) return false;

  final lowerValue = trimmed.toLowerCase();
  return lowerValue.startsWith('http://') ||
      lowerValue.startsWith('https://') ||
      lowerValue.startsWith('//') ||
      lowerValue.startsWith('/') ||
      lowerValue.endsWith('.png') ||
      lowerValue.endsWith('.jpg') ||
      lowerValue.endsWith('.jpeg') ||
      lowerValue.endsWith('.webp') ||
      lowerValue.endsWith('.gif');
}
