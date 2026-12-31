part of 'create_pack_page.dart';

class PacksPage extends StatefulWidget {
  const PacksPage({
    super.key,
    required this.itemRepository,
    required this.packRepository,
    required this.checklistRepository,
    required this.meRepository,
  });

  final ItemRepository itemRepository;
  final PackRepository packRepository;
  final ChecklistRepository checklistRepository;
  final MeRepository meRepository;

  @override
  State<PacksPage> createState() => _PacksPageState();
}

class _PacksPageState extends State<PacksPage> {
  late Future<Object> _packsFuture;

  @override
  void initState() {
    super.initState();
    _packsFuture = _loadPacks();
  }

  Future<_PackListData> _loadPacks() async {
    final results = await Future.wait<Object>([
      widget.packRepository.listPacks(),
      widget.itemRepository.listItems(),
    ]);
    return _PackListData(
      packs: results[0] as List<Pack>,
      itemsById: {for (final item in results[1] as List<Item>) item.id: item},
    );
  }

  Future<void> _refresh() async {
    final future = _loadPacks();
    setState(() {
      _packsFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // FutureBuilder renders the error and retry action.
    }
  }

  Future<void> _openCreatePack() async {
    final draft = _PackDraft('');
    final navigator = Navigator.of(context);
    final owner = ModalRoute.of(context);
    while (true) {
      if (!mounted || owner == null || !owner.isCurrent) return;
      final name = await _showPackNameSheet(context, draft);
      if (name == null || !mounted || !owner.isCurrent) return;
      draft.name = name;
      final picker = MaterialPageRoute<_PackPickerResult>(
        builder: (_) => PackItemPickerPage._create(
          draft: draft,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
        ),
      );
      navigator.push(picker);
      final created = await picker.completed;
      // Toolbar back, system back and iOS swipe all return to step one.
      if (created == null) continue;
      if (created is! _PackItemsEditResult) return;
      if (!mounted || !owner.isCurrent) return;
      await _openPack(
        created.pack,
        items: created.items,
        showSuccessBanner: true,
      );
      return;
    }
  }

  Future<void> _openPack(
    Pack pack, {
    List<Item> items = const [],
    bool showSuccessBanner = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PackDetailPage(
          pack: pack,
          items: items,
          packRepository: widget.packRepository,
          itemRepository: widget.itemRepository,
          showSuccessBanner: showSuccessBanner,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _openSearch(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PackSearchPage(
          packRepository: widget.packRepository,
          itemRepository: widget.itemRepository,
          meRepository: widget.meRepository,
          checklistRepository: widget.checklistRepository,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  void _handleTabSelected(BuildContext context, BottomTab tab) {
    if (tab == BottomTab.pack) return;
    if (tab == BottomTab.item) {
      showItemsTab(
        context,
        itemRepository: widget.itemRepository,
        packRepository: widget.packRepository,
        checklistRepository: widget.checklistRepository,
        meRepository: widget.meRepository,
      );
      return;
    }
    if (tab == BottomTab.checklist) {
      Navigator.of(context).pushReplacement(
        noAnimationRoute<void>(
          (context) => ChecklistsPage(
            checklistRepository: widget.checklistRepository,
            itemRepository: widget.itemRepository,
            packRepository: widget.packRepository,
            meRepository: widget.meRepository,
          ),
        ),
      );
    }
    if (tab == BottomTab.me) {
      Navigator.of(context).pushReplacement(
        noAnimationRoute<void>(
          (context) => MePage(
            meRepository: widget.meRepository,
            itemRepository: widget.itemRepository,
            packRepository: widget.packRepository,
            checklistRepository: widget.checklistRepository,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFA7E399),
        body: _PackGradientBackground(
          child: Stack(
            children: [
              FutureBuilder<Object>(
                future: _packsFuture,
                builder: (context, snapshot) {
                  final data = _PackListData.fromSnapshot(snapshot.data);
                  final packs = data.packs;
                  return Column(
                    children: [
                      ModuleTopBar(
                        title: '我的套组',
                        foregroundColor: ListingStyle.header,
                        trailing: Icons.search_rounded,
                        onTrailingTap: () => _openSearch(context),
                      ),
                      Expanded(
                        child:
                            snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                packs.isEmpty
                            ? const Center(child: CircularProgressIndicator())
                            : snapshot.hasError && packs.isEmpty
                            ? _PackLoadError(
                                message: snapshot.error.toString(),
                                onRetry: _refresh,
                              )
                            : packs.isEmpty
                            ? const _PackEmptyState(message: '是时候打包一些套组咯！')
                            : _PackList(
                                packs: packs,
                                itemsById: data.itemsById,
                                onRefresh: _refresh,
                                onPackTap: _openPack,
                              ),
                      ),
                    ],
                  );
                },
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: BottomNav(
                    currentTab: BottomTab.pack,
                    onTabSelected: (tab) => _handleTabSelected(context, tab),
                  ),
                ),
              ),
              ModuleFloatingAddButton(onPressed: _openCreatePack),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackListData {
  const _PackListData({required this.packs, required this.itemsById});

  static const empty = _PackListData(packs: [], itemsById: {});

  final List<Pack> packs;
  final Map<String, Item> itemsById;

  static _PackListData fromSnapshot(Object? data) {
    if (data is _PackListData) return data;
    if (data is List<Pack>) {
      return _PackListData(packs: data, itemsById: const {});
    }
    return empty;
  }
}
