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
  bool _updatingName = false;
  bool _deleting = false;
  bool _removeMode = false;
  bool _removingItems = false;
  final _selectedForRemoval = <String>{};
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
        _selectedForRemoval.retainAll(pack.items);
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

  void _openMoreActions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return _PackMoreActionsSheet(
          deleting: _deleting,
          onEditName: () {
            Navigator.of(context).pop();
            _openEditNameSheet();
          },
          onDelete: _deletePack,
        );
      },
    );
  }

  void _openEditNameSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return _EditPackNameSheet(
          initialName: _pack.name,
          onSave: _updatePackName,
        );
      },
    );
  }

  Future<bool> _updatePackName(String name) async {
    final trimmed = name.trim();
    if (!_isValidPackName(trimmed) || _updatingName) return false;
    _updatingName = true;
    try {
      final updated = await widget.packRepository.updatePackProfile(
        packId: _pack.id,
        name: trimmed,
        description: _pack.description,
      );
      if (!mounted) return false;
      setState(() {
        _pack = updated;
        _packFuture = Future.value(updated);
      });
      AppToast.show(context, '修改成功', success: true);
      return true;
    } catch (_) {
      if (mounted) AppToast.show(context, '保存失败，请稍后重试');
      return false;
    } finally {
      _updatingName = false;
    }
  }

  Future<void> _deletePack() async {
    if (_deleting) return;
    final shouldDelete = await _showPackDeleteDialog(
      context: context,
      title: '确认删除该套组吗？',
      confirmLabel: '删除',
    );
    if (shouldDelete != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.packRepository.deletePack(_pack.id);
      if (!mounted) return;
      AppToast.show(context, '删除成功', success: true);
      Navigator.of(context)
        ..pop()
        ..pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      AppToast.show(context, '删除失败，请稍后重试');
    }
  }

  Future<void> _openItemDetail(Item item) async {
    final result = await showItemDetailSheet(
      context: context,
      item: item,
      itemRepository: widget.itemRepository,
    );
    if (!mounted) return;
    if (result == ItemDetailResult.updated ||
        result == ItemDetailResult.deleted) {
      setState(() => _packFuture = _loadPack());
    }
  }

  Future<void> _openAddItems() async {
    FocusScope.of(context).unfocus();
    final result = await Navigator.of(context).push<_PackItemsEditResult>(
      CupertinoPageRoute<_PackItemsEditResult>(
        fullscreenDialog: true,
        builder: (context) => PackItemPickerPage(
          packName: _pack.name,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
          existingPack: _pack,
          existingItems: _packItems,
        ),
      ),
    );
    if (result == null || !mounted) return;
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

  void _cancelRemoveMode() {
    if (_removingItems) return;
    setState(() {
      _removeMode = false;
      _selectedForRemoval.clear();
    });
  }

  void _toggleRemoveSelection(String id) {
    if (_removingItems) return;
    setState(() {
      if (!_selectedForRemoval.add(id)) _selectedForRemoval.remove(id);
    });
  }

  Future<void> _removeSelectedItems() async {
    if (_selectedForRemoval.isEmpty || _removingItems) return;
    final shouldRemove = await _showPackDeleteDialog(
      context: context,
      title: '确认移除所选物品吗？',
      confirmLabel: '移除',
    );
    if (!mounted || shouldRemove != true || _selectedForRemoval.isEmpty) return;
    final selectedIds = _selectedForRemoval.toList(growable: false);
    setState(() => _removingItems = true);
    try {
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
        _selectedForRemoval.clear();
      });
      AppToast.show(context, '移除成功', success: true);
    } catch (_) {
      if (mounted) AppToast.show(context, '移除失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _removingItems = false);
    }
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
    final page = AnnotatedRegion<SystemUiOverlayStyle>(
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
                    onLeadingTap: _removeMode
                        ? _cancelRemoveMode
                        : () => Navigator.of(context).pop(),
                    trailing: Icons.more_horiz,
                    onTrailingTap: _removeMode ? null : _openMoreActions,
                  ),
                  Expanded(
                    child: FutureBuilder<Pack>(
                      future: _packFuture,
                      builder: (context, snapshot) {
                        final visibleItems = _visiblePackItems;
                        return ListView(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 92),
                          children: [
                            SearchPillField(
                              controller: _searchController,
                              hintText: '',
                              onChanged: _handleSearchChanged,
                              onClear: _clearSearch,
                            ),
                            const SizedBox(height: 16),
                            if (_packItems.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 14),
                                child: _PackDetailItemCard(
                                  name: '暂无物品',
                                  description: '添加物品后会显示在这里',
                                ),
                              )
                            else if (visibleItems.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 72),
                                child: SearchEmptyIllustration(),
                              )
                            else
                              ...visibleItems.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _PackDetailItemCard(
                                    item: item,
                                    name: item.name,
                                    description: item.description,
                                    selectedForRemoval: _removeMode
                                        ? _selectedForRemoval.contains(item.id)
                                        : null,
                                    onTap: _removingItems
                                        ? null
                                        : _removeMode
                                        ? () => _toggleRemoveSelection(item.id)
                                        : () => _openItemDetail(item),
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
                  leftLabel: _removeMode ? '取消' : '添加',
                  rightLabel: _removeMode
                      ? (_removingItems ? '移除中…' : '确认移除')
                      : '移除',
                  onLeft: _removingItems
                      ? null
                      : _removeMode
                      ? _cancelRemoveMode
                      : _openAddItems,
                  onRight: _removeMode
                      ? (_selectedForRemoval.isEmpty || _removingItems
                            ? null
                            : _removeSelectedItems)
                      : (_packItems.isEmpty ? null : _enterRemoveMode),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return PopScope(
      canPop: !_removeMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _removeMode) _cancelRemoveMode();
      },
      child: page,
    );
  }
}
