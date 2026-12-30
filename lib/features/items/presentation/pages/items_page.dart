import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/navigation/no_animation_route.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../../../../shared/widgets/listing_style.dart';
import '../../../../shared/widgets/module_floating_add_button.dart';
import '../../../checklists/data/checklist_repository.dart';
import '../../../checklists/presentation/pages/checklists_page.dart';
import '../../../me/data/me_repository.dart';
import '../../../me/presentation/pages/me_page.dart';
import '../../../packs/data/pack_repository.dart';
import '../../../packs/presentation/pages/create_pack_page.dart';
import '../../data/item.dart';
import '../../data/item_repository.dart';
import '../widgets/add_item_sheet.dart';
import '../widgets/ai_bulk_add_item_sheet.dart';
import '../widgets/item_detail_result.dart';
import '../widgets/item_detail_sheet.dart';
import '../widgets/item_list_widgets.dart';
import '../widgets/item_shared_widgets.dart';
import '../widgets/preset_items_sheet.dart';
import 'item_search_page.dart';

/// Keep the existing item library (including filters and scroll position).
/// A standalone tab can also be the first route, with no library below it.
void showItemsTab(
  BuildContext context, {
  required ItemRepository itemRepository,
  required PackRepository packRepository,
  required ChecklistRepository checklistRepository,
  required MeRepository meRepository,
}) {
  final route = ModalRoute.of(context);
  if (route == null || !route.isCurrent) return;
  final navigator = Navigator.of(context);
  if (!route.isFirst) {
    navigator.popUntil((route) => route.isFirst);
    return;
  }
  navigator.pushReplacement(
    noAnimationRoute<void>(
      (_) => ItemsPage(
        repository: itemRepository,
        packRepository: packRepository,
        checklistRepository: checklistRepository,
        meRepository: meRepository,
      ),
    ),
  );
}

class ItemsPage extends StatefulWidget {
  const ItemsPage({
    super.key,
    required this.repository,
    required this.packRepository,
    required this.checklistRepository,
    required this.meRepository,
  });

  final ItemRepository repository;
  final PackRepository packRepository;
  final ChecklistRepository checklistRepository;
  final MeRepository meRepository;

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  late Future<List<Item>> _itemsFuture;
  List<ItemCategory> _categories = const [];
  String? _selectedCategoryId;
  bool _refreshOnTabReturn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Other tabs can replace one another above the retained item list.
    if (ModalRoute.isCurrentOf(context) == true && _refreshOnTabReturn) {
      _refreshOnTabReturn = false;
      _itemsFuture = widget.repository.listItems();
    }
  }

  @override
  void initState() {
    super.initState();
    _itemsFuture = widget.repository.listItems();
    unawaited(_loadCategories());
  }

  Future<void> _openPresets() async {
    final count = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xA1091E20),
      enableDrag: false,
      builder: (_) => PresetItemsSheet(repository: widget.repository),
    );
    if (!mounted || count == null) return;
    _selectedCategoryId = null;
    AppToast.show(
      context,
      count == 0 ? '所选物品已在物品栏中' : '已添加 $count 件物品',
      success: true,
    );
    await _refresh();
  }

  Future<void> _loadCategories() async {
    final List<ItemCategory> categories;
    try {
      categories = await widget.repository.listCategories();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _categories = categories;
    });
  }

  Future<void> _refresh() async {
    final future = widget.repository.listItems();
    setState(() {
      _itemsFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // The FutureBuilder shows refresh errors without interrupting a saved action.
    }
  }

  Future<void> _refreshAfterCreation(List<Item> created) {
    final visible = _filterItemsByCategory(created, _selectedCategoryId);
    if (visible.length != created.length) _selectedCategoryId = null;
    return _refresh();
  }

  Future<void> _openAddItem() async {
    if (_categories.isEmpty) {
      final categories = await widget.repository.listCategories();
      if (!mounted) return;
      setState(() => _categories = categories);
    }
    final method = await showModalBottomSheet<AddItemMethod>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.46),
      builder: (context) {
        return AddItemMethodSheet(
          onManual: () => Navigator.of(context).pop(AddItemMethod.manual),
          onAiBulk: () => Navigator.of(context).pop(AddItemMethod.aiBulk),
        );
      },
    );
    if (!mounted || method == null) return;
    if (method == AddItemMethod.aiBulk) {
      final items = await showModalBottomSheet<List<Item>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.46),
        builder: (context) {
          return AiBulkAddItemSheet(
            repository: widget.repository,
            categories: _categories,
          );
        },
      );
      if (items != null && items.isNotEmpty && mounted) {
        AppToast.show(context, '添加成功', success: true);
        await _refreshAfterCreation(items);
      }
      return;
    }
    final created = await showModalBottomSheet<Item>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.46),
      builder: (context) {
        return AddItemSheet(
          categories: _categories,
          onSubmit: (name, categoryId, description, photos) {
            return widget.repository.createItem(
              name: name,
              categoryId: categoryId,
              description: description,
              photos: photos,
            );
          },
        );
      },
    );
    if (created != null && mounted) {
      unawaited(_refreshAfterCreation([created]));
      await _openItemDetail(created);
    }
  }

  Future<void> _openItemDetail(Item item) async {
    final result = await showItemDetailSheet(
      context: context,
      item: item,
      itemRepository: widget.repository,
      categories: _categories,
    );
    await _handleDetailResult(result);
  }

  Future<void> _openSearch() async {
    final result = await Navigator.of(context).push<ItemDetailResult>(
      MaterialPageRoute<ItemDetailResult>(
        builder: (context) => ItemSearchPage(itemRepository: widget.repository),
      ),
    );
    await _handleDetailResult(result);
  }

  Future<void> _handleDetailResult(ItemDetailResult? result) async {
    if (mounted && result != null) {
      await _refresh();
    }
  }

  void _handleCategorySelected(String? categoryId) {
    if (categoryId == _selectedCategoryId) return;
    setState(() => _selectedCategoryId = categoryId);
  }

  List<Item> _filterItemsByCategory(List<Item> items, String? categoryId) {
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

  void _handleTabSelected(BottomTab tab) {
    if (tab == BottomTab.item) return;
    _refreshOnTabReturn = true;
    if (tab == BottomTab.pack) {
      Navigator.of(context).push(
        noAnimationRoute<void>(
          (context) => PacksPage(
            itemRepository: widget.repository,
            packRepository: widget.packRepository,
            checklistRepository: widget.checklistRepository,
            meRepository: widget.meRepository,
          ),
        ),
      );
    }
    if (tab == BottomTab.checklist) {
      Navigator.of(context).push(
        noAnimationRoute<void>(
          (context) => ChecklistsPage(
            checklistRepository: widget.checklistRepository,
            itemRepository: widget.repository,
            packRepository: widget.packRepository,
            meRepository: widget.meRepository,
          ),
        ),
      );
    }
    if (tab == BottomTab.me) {
      Navigator.of(context).push(
        noAnimationRoute<void>(
          (context) => MePage(
            meRepository: widget.meRepository,
            itemRepository: widget.repository,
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
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF48B3AF), Color(0xFFA7E399)],
            ),
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  ItemsHeader(onSearch: _openSearch),
                  ItemCategoryTabs(
                    showAll: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: ListingStyle.inset,
                    ),
                    categories: _categories,
                    selectedCategoryId: _selectedCategoryId,
                    onSelected: _handleCategorySelected,
                  ),
                  Expanded(
                    child: FutureBuilder<List<Item>>(
                      future: _itemsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                                ConnectionState.waiting &&
                            (snapshot.data?.isEmpty ?? true)) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          return ItemErrorState(
                            message: '暂时无法加载物品，请稍后重试',
                            onRetry: _refresh,
                          );
                        }
                        final allItems = snapshot.requireData;
                        final items = _filterItemsByCategory(
                          allItems,
                          _selectedCategoryId,
                        );
                        if (items.isEmpty) {
                          return ItemsBlank(
                            onOpenPresets:
                                allItems.isEmpty && _selectedCategoryId == null
                                ? _openPresets
                                : null,
                            onRefresh: _refresh,
                            categoryBarHeight: _categories.isEmpty ? 8 : 52,
                          );
                        }
                        return ItemsList(
                          items: items,
                          onRefresh: _refresh,
                          onItemSelected: _openItemDetail,
                        );
                      },
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: BottomNav(
                    currentTab: BottomTab.item,
                    onTabSelected: _handleTabSelected,
                  ),
                ),
              ),
              ModuleFloatingAddButton(onPressed: _openAddItem),
            ],
          ),
        ),
      ),
    );
  }
}
