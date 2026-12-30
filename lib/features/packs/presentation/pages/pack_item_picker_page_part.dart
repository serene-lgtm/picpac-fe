part of 'create_pack_page.dart';

// Scoped to one creation flow. Map insertion order determines the pack cover.
class _PackDraft {
  _PackDraft(this.name);

  String name;
  final selected = <String, Item>{};
  String query = '';
  String? categoryId;
}

class PackItemPickerPage extends StatefulWidget {
  const PackItemPickerPage({
    super.key,
    required this.packName,
    required this.itemRepository,
    required this.packRepository,
    this.existingPack,
    this.existingItems = const [],
  }) : _draft = null;

  PackItemPickerPage._create({
    required _PackDraft draft,
    required this.itemRepository,
    required this.packRepository,
  }) : _draft = draft,
       packName = draft.name,
       existingPack = null,
       existingItems = const [];

  final _PackDraft? _draft;
  final String packName;
  final ItemRepository itemRepository;
  final PackRepository packRepository;
  final Pack? existingPack;
  final List<Item> existingItems;

  @override
  State<PackItemPickerPage> createState() => _PackItemPickerPageState();
}

class _PackItemPickerPageState extends State<PackItemPickerPage> {
  late final _draft = widget._draft ?? _PackDraft(widget.packName);
  late final _searchController = DebouncedSearchController(_searchItems);
  late Future<List<Item>> _itemsFuture;
  List<ItemCategory> _categories = const [];
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final item in widget.existingItems) {
      _draft.selected[item.id] = item;
    }
    if (_draft.query.trim().isEmpty) {
      _itemsFuture = widget.itemRepository.listItems();
    } else {
      _searchController.text = _draft.query;
      _searchController.submit(_draft.query);
    }
    unawaited(_loadCategories());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _rename() async {
    FocusScope.of(context).unfocus();
    final name = await _showPackNameSheet(context, _draft, renaming: true);
    if (mounted && name != null) setState(() => _draft.name = name);
  }

  void _searchItems(String query) {
    setState(() {
      _itemsFuture = widget.itemRepository.listItems(
        q: query.isEmpty ? null : query,
      );
    });
  }

  Future<void> _loadCategories() async {
    final List<ItemCategory> categories;
    try {
      categories = await widget.itemRepository.listCategories();
    } catch (_) {
      return;
    }
    if (mounted) setState(() => _categories = categories);
  }

  void _handleCategorySelected(String? categoryId) {
    if (categoryId == _draft.categoryId) return;
    setState(() => _draft.categoryId = categoryId);
  }

  List<Item> _filterItemsByCategory(List<Item> items) {
    final categoryId = _draft.categoryId;
    if (categoryId == null || categoryId.isEmpty) return items;
    final category = _categories.where((category) => category.id == categoryId);
    if (category.isEmpty) return items;
    final selectedCategory = category.first;
    return items
        .where((item) => _itemMatchesCategory(item, selectedCategory))
        .toList(growable: false);
  }

  bool _itemMatchesCategory(Item item, ItemCategory category) {
    if (item.categoryId.isNotEmpty && item.categoryId == category.id) {
      return true;
    }
    if (item.categoryKey.isNotEmpty && category.key.isNotEmpty) {
      if (item.categoryKey == category.key) return true;
    }
    if (item.categoryName.isNotEmpty && category.name.isNotEmpty) {
      return item.categoryName == category.name;
    }
    return false;
  }

  Future<void> _submitItems() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final existingPack = widget.existingPack;
      final selectedItems = _draft.selected.values.toList(growable: false);
      final itemIds = _draft.selected.keys.toList(growable: false);
      Pack pack;
      if (existingPack == null) {
        pack = await widget.packRepository.createPack(
          name: _draft.name,
          itemIds: itemIds,
        );
      } else {
        final newItemIds = itemIds
            .where((id) => !existingPack.items.contains(id))
            .toList(growable: false);
        if (newItemIds.isEmpty) {
          if (!mounted) return;
          Navigator.of(context).pop();
          return;
        }
        pack = await widget.packRepository.addPackItems(
          packId: existingPack.id,
          itemIds: newItemIds,
        );
      }
      if (!mounted) return;
      Navigator.of(
        context,
      ).pop(_PackItemsEditResult(pack: pack, items: selectedItems));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<_PackItemsEditResult>(
      canPop: !_submitting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _draft.query = _searchController.text;
      },
      child: AbsorbPointer(absorbing: _submitting, child: _buildPicker()),
    );
  }

  Widget _buildPicker() {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFA7E399),
        body: _PackGradientBackground(
          child: FutureBuilder<List<Item>>(
            future: _itemsFuture,
            builder: (context, snapshot) {
              final allItems = snapshot.data ?? const <Item>[];
              final visibleItems = _filterItemsByCategory(allItems);
              return Column(
                children: [
                  _PickerTopBar(
                    title: widget.existingPack == null ? _draft.name : '选择物品',
                    onRename: widget.existingPack == null ? _rename : null,
                    submitting: _submitting,
                    onBack: () => Navigator.of(context).pop(),
                    onDone: snapshot.hasData ? _submitItems : null,
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                      children: [
                        _PackSearchField(controller: _searchController),
                        const SizedBox(height: 8),
                        ItemCategoryTabs(
                          categories: _categories,
                          selectedCategoryId: _draft.categoryId,
                          onSelected: _handleCategorySelected,
                        ),
                        const SizedBox(height: 10),
                        if (snapshot.connectionState == ConnectionState.waiting)
                          const Padding(
                            padding: EdgeInsets.only(top: 80),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (snapshot.hasError)
                          _PickerError(
                            message: snapshot.error.toString(),
                            onRetry: _searchController.refresh,
                          )
                        else
                          ...visibleItems.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _SelectableItemRow(
                                item: item,
                                selected: _draft.selected.containsKey(item.id),
                                disabled: widget.existingItems.any(
                                  (existing) => existing.id == item.id,
                                ),
                                onTap: () {
                                  if (widget.existingItems.any(
                                    (existing) => existing.id == item.id,
                                  )) {
                                    return;
                                  }
                                  setState(() {
                                    if (_draft.selected.remove(item.id) ==
                                        null) {
                                      _draft.selected[item.id] = item;
                                    }
                                  });
                                },
                              ),
                            ),
                          ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: PicpacTypography.caption.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _PickerSelectionBar(count: _draft.selected.length),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PickerSelectionBar extends StatelessWidget {
  const _PickerSelectionBar({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFF7FFF8),
        border: Border(top: BorderSide(color: Color(0xFFE7E7EC))),
      ),
      child: Text(
        '已选中$count项',
        style: PicpacTypography.label.copyWith(color: PicpacTypography.ink),
      ),
    );
  }
}

class _PackItemsEditResult {
  const _PackItemsEditResult({required this.pack, required this.items});

  final Pack pack;
  final List<Item> items;
}
