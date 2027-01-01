part of 'create_pack_page.dart';

class PackDetailPage extends StatefulWidget {
  const PackDetailPage({
    super.key,
    required this.pack,
    required this.items,
    required this.packRepository,
    required this.itemRepository,
    this.showSuccessBanner = false,
  });

  final Pack pack;
  final List<Item> items;
  final PackRepository packRepository;
  final ItemRepository itemRepository;
  final bool showSuccessBanner;

  @override
  State<PackDetailPage> createState() => _PackDetailPageState();
}

class _PackDetailPageState extends State<PackDetailPage> {
  late Pack _pack;
  late Future<Pack> _packFuture;
  late List<Item> _packItems;
  bool _removeMode = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _pack = widget.pack;
    _packItems = widget.items;
    _packFuture = _loadPack(knownItems: widget.items);
    if (widget.showSuccessBanner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) AppToast.show(context, '添加成功', success: true);
      });
    }
  }

  Future<Pack> _loadPack({List<Item> knownItems = const []}) async {
    final previous = _pack;
    final pack = await widget.packRepository.getPack(widget.pack.id);
    final items = await _loadPackItems(pack, knownItems);
    if (mounted && identical(_pack, previous)) {
      setState(() {
        _pack = pack;
        _packItems = items;
      });
    }
    return pack;
  }

  Future<List<Item>> _loadPackItems(Pack pack, List<Item> knownItems) async {
    final itemById = {for (final item in knownItems) item.id: item};
    if (!pack.items.every(itemById.containsKey)) {
      final allItems = await widget.itemRepository.listItems();
      itemById.addEntries(allItems.map((item) => MapEntry(item.id, item)));
    }
    return pack.items
        .map((id) => itemById[id])
        .whereType<Item>()
        .toList(growable: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchChanged(String value) {
    setState(() => _searchQuery = value.trim().toLowerCase());
  }

  void _clearSearch() {
    if (_searchController.text.isEmpty) return;
    _searchController.clear();
    _handleSearchChanged('');
  }

  void _onRenamed(Pack pack) {
    setState(() {
      _pack = pack;
      _packFuture = Future.value(pack);
    });
  }

  Future<void> _openMoreActions() async {
    final action = await _showSavedPackActions(
      context,
      pack: _pack,
      repository: widget.packRepository,
      onRenamed: _onRenamed,
    );
    if (mounted && action == _PackAction.deleted) Navigator.of(context).pop();
  }

  Future<void> _openItemDetail(Item item) async {
    final result = await showItemDetailSheet(
      context: context,
      item: item,
      itemRepository: widget.itemRepository,
    );
    if (!mounted) return;
    if (result == ItemDetailResult.deleted) {
      setState(() {
        _pack = _pack.withoutItem(item.id);
        _packItems = _packItems.where((other) => other.id != item.id).toList();
        _packFuture = Future.value(_pack);
      });
    } else if (result == ItemDetailResult.updated) {
      setState(() {
        _packFuture = _loadPack();
      });
    }
  }

  Future<void> _openAddItems() async {
    FocusScope.of(context).unfocus();
    final result = await Navigator.of(context).push<_PackPickerResult>(
      CupertinoPageRoute<_PackPickerResult>(
        fullscreenDialog: true,
        builder: (context) => PackItemPickerPage(
          packName: _pack.name,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
          existingPack: _pack,
          existingItems: _packItems,
          onRenamed: _onRenamed,
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (result is _PackDeleted) {
      Navigator.of(context).pop();
      return;
    }
    if (result is! _PackItemsEditResult) return;
    setState(() {
      _pack = result.pack;
      _packItems = result.items;
      _packFuture = Future.value(result.pack);
    });
    AppToast.show(context, '添加成功', success: true);
  }

  void _enterRemoveMode() {
    if (_packItems.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _removeMode = true);
  }

  Future<void> _removeSelectedItems(List<String> selectedIds) async {
    final updated = await widget.packRepository.removePackItems(
      packId: _pack.id,
      itemIds: selectedIds,
    );
    if (!mounted) return;
    final remainingIds = updated.items.toSet();
    setState(() {
      _pack = updated;
      _packFuture = Future.value(updated);
      _packItems = _packItems
          .where((item) => remainingIds.contains(item.id))
          .toList();
      _removeMode = false;
    });
  }

  List<Item> get _visiblePackItems {
    if (_searchQuery.isEmpty) return _packItems;
    return _packItems
        .where((item) {
          return item.name.toLowerCase().contains(_searchQuery) ||
              item.description.toLowerCase().contains(_searchQuery);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    if (_removeMode) {
      return ItemRemovalView(
        contextLabel: _pack.name,
        contextIcon: Icons.inventory_2_outlined,
        sectionTitle: '套组物品',
        gradientColors: _packGradientColors,
        initialQuery: _searchController.text,
        entries: [
          for (final item in _packItems)
            RemovalEntry(id: item.id, name: item.name, item: item),
        ],
        onCancel: () => setState(() => _removeMode = false),
        onRemove: _removeSelectedItems,
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFA7E399),
        body: _PackGradientBackground(
          child: Stack(
            children: [
              Column(
                children: [
                  _PackTopBar(
                    title: _pack.name,
                    leading: Icons.chevron_left_rounded,
                    onLeadingTap: () => Navigator.of(context).pop(),
                    trailing: Icons.more_horiz,
                    onTrailingTap: _openMoreActions,
                  ),
                  Expanded(
                    child: FutureBuilder<Pack>(
                      future: _packFuture,
                      builder: (context, snapshot) {
                        final visibleItems = _visiblePackItems;
                        return ListView(
                          padding: ListingStyle.listPadding(
                            top: 24,
                            bottom: 92,
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24 - ListingStyle.inset,
                              ),
                              child: SearchPillField(
                                controller: _searchController,
                                hintText: '',
                                onChanged: _handleSearchChanged,
                                onClear: _clearSearch,
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (_packItems.isNotEmpty && visibleItems.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 72),
                                child: SearchEmptyIllustration(),
                              )
                            else
                              ...visibleItems.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: ListingCard.spacing,
                                  ),
                                  child: ItemListingTile(
                                    item: item,
                                    title: item.name,
                                    description: item.description,
                                    onTap: () => _openItemDetail(item),
                                  ),
                                ),
                              ),
                            if (snapshot.connectionState ==
                                ConnectionState.waiting)
                              const Padding(
                                padding: EdgeInsets.only(top: 20),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _PackDetailBottomActions(
                  leftLabel: '添加',
                  rightLabel: '移除',
                  onLeft: _openAddItems,
                  onRight: _packItems.isEmpty ? null : _enterRemoveMode,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
