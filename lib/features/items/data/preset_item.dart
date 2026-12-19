class PresetGroup {
  const PresetGroup({
    required this.categoryKey,
    required this.categoryName,
    required this.items,
  });

  final String categoryKey;
  final String categoryName;
  final List<PresetItem> items;

  factory PresetGroup.fromJson(
    Map<String, dynamic> json,
    String Function(String) resolveUrl,
  ) {
    return PresetGroup(
      categoryKey: json['category_key'] as String,
      categoryName: json['category_name'] as String,
      items: (json['items'] as List)
          .map(
            (entry) => PresetItem(
              key: entry['key'] as String,
              name: entry['name'] as String,
              iconUrl: resolveUrl(entry['icon_url'] as String),
            ),
          )
          .toList(growable: false),
    );
  }
}

class PresetItem {
  const PresetItem({
    required this.key,
    required this.name,
    required this.iconUrl,
  });
  final String key;
  final String name;
  final String iconUrl;
}
