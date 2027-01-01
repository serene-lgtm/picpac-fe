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
    this.onRenamed,
    this.existingItems = const [],
  }) : _draft = null;

  PackItemPickerPage._create({
    required _PackDraft draft,
    required this.itemRepository,
    required this.packRepository,
  }) : _draft = draft,
       packName = draft.name,
       existingPack = null,
       onRenamed = null,
       existingItems = const [];

  final _PackDraft? _draft;
  final String packName;
  final ItemRepository itemRepository;
  final PackRepository packRepository;
  final Pack? existingPack;
  final ValueChanged<Pack>? onRenamed;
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
  late Pack? _pack = widget.existingPack;

  bool get _canAdd {
    final pack = _pack;
    return pack == null ||
        _draft.selected.keys.any((id) => !pack.items.contains(id));
  }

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

  Future<void> _openMoreActions() async {
    final pack = _pack;
    final menu = pack == null
        ? _showPackMoreActions(context, name: _draft.name)
        : _showSavedPackActions(
            context,
            pack: pack,
            repository: widget.packRepository,
            onRenamed: (updated) {
              setState(() => _pack = updated);
              widget.onRenamed?.call(updated);
            },
          );
    final action = await menu;
    if (!mounted) return;
    if (action == _PackAction.deleted) {
      Navigator.of(context).pop(const _PackDeleted());
    } else if (pack == null && action == _PackAction.editName) {
      await _rename();
    }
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
    if (_submitting || !_canAdd) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final existingPack = _pack;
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
        pack = await widget.packRepository.addPackItems(
          packId: existingPack.id,
          itemIds: newItemIds,
        );
      }
      if (!mounted) return;
      Navigator.of(
        context,
      ).pop(_PackItemsEditResult(pack: pack, items: selectedItems));
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppToast.show(context, '添加失败，请稍后重试');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<_PackPickerResult>(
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
                  _PackTopBar(
                    title: _pack == null ? _draft.name : '选择物品',
                    leading: Icons.chevron_left_rounded,
                    onLeadingTap: () => Navigator.of(context).pop(),
                    trailing: Icons.more_horiz,
                    onTrailingTap: _openMoreActions,
                  ),
                  Expanded(
                    child: ListView(
                      padding: ListingStyle.listPadding(top: 18, bottom: 24),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24 - ListingStyle.inset,
                          ),
                          child: _PackSearchField(
                            controller: _searchController,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24 - ListingStyle.inset,
                          ),
                          child: ItemCategoryTabs(
                            categories: _categories,
                            selectedCategoryId: _draft.categoryId,
                            onSelected: _handleCategorySelected,
                          ),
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
                        else if (visibleItems.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 32),
                            child: SearchEmptyIllustration(),
                          )
                        else
                          ...visibleItems.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: ListingCard.spacing,
                              ),
                              child: SelectableItemTile(
                                item: item,
                                title: item.name,
                                description: item.description,
                                selected: _draft.selected.containsKey(item.id),
                                locked: widget.existingItems.any(
                                  (existing) => existing.id == item.id,
                                ),
                                onTap: () {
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
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: ActionFooter(
                      minimumPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: _PackSelectionSummary(
                        items: _draft.selected.values,
                      ),
                      label: '添加',
                      saving: _submitting,
                      onPressed: snapshot.hasData && _canAdd
                          ? _submitItems
                          : null,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

sealed class _PackPickerResult {
  const _PackPickerResult();
}

class _PackDeleted extends _PackPickerResult {
  const _PackDeleted();
}

class _PackItemsEditResult extends _PackPickerResult {
  const _PackItemsEditResult({required this.pack, required this.items});

  final Pack pack;
  final List<Item> items;
}
