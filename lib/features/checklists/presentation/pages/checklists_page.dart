import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../items/data/item_repository.dart';
import '../../../items/presentation/pages/items_page.dart' show showItemsTab;
import '../../../me/data/me_repository.dart';
import '../../../me/presentation/pages/me_page.dart';
import '../../../packs/data/pack_repository.dart';
import '../../../packs/presentation/pages/create_pack_page.dart';
import '../../data/checklist.dart';
import '../../data/checklist_repository.dart';
import '../../../../shared/navigation/no_animation_route.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../../../../shared/widgets/listing_style.dart';
import '../../../../shared/widgets/module_floating_add_button.dart';
import '../../../../shared/widgets/module_top_bar.dart';
import '../widgets/checklist_common_widgets.dart';
import '../widgets/checklist_list_widgets.dart';
import '../widgets/checklist_meta_sheet.dart';
import '../widgets/checklist_sunset.dart';
import 'checklist_detail_page.dart';
import 'checklist_import_page.dart';
import 'checklist_search_page.dart';

class ChecklistsPage extends StatefulWidget {
  const ChecklistsPage({
    super.key,
    required this.checklistRepository,
    required this.itemRepository,
    required this.packRepository,
    required this.meRepository,
  });

  final ChecklistRepository checklistRepository;
  final ItemRepository itemRepository;
  final PackRepository packRepository;
  final MeRepository meRepository;

  @override
  State<ChecklistsPage> createState() => _ChecklistsPageState();
}

class _ChecklistsPageState extends State<ChecklistsPage> {
  late Future<List<Checklist>> _checklistsFuture;

  @override
  void initState() {
    super.initState();
    _checklistsFuture = widget.checklistRepository.listChecklists();
  }

  Future<void> _refresh() async {
    final future = widget.checklistRepository.listChecklists();
    setState(() {
      _checklistsFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // FutureBuilder renders the error and retry action.
    }
  }

  Future<void> _openCreateSheet() async {
    final draft = await showModalBottomSheet<ChecklistDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (sheetContext) => ChecklistMetaSheet(
        title: '新增清单',
        submitLabel: '下一步',
        onSubmit: (draft) => Navigator.of(sheetContext).pop(draft),
      ),
    );
    if (draft == null || !mounted) return;
    final created = await Navigator.of(context).push(
      MaterialPageRoute<Checklist>(
        builder: (_) => ChecklistImportPage.create(
          draft: draft,
          checklistRepository: widget.checklistRepository,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
        ),
      ),
    );
    if (created == null || !mounted) return;
    await _openChecklist(created, showSuccessBanner: true);
  }

  Future<void> _openChecklist(
    Checklist checklist, {
    bool showSuccessBanner = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChecklistDetailPage(
          checklist: checklist,
          checklistRepository: widget.checklistRepository,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
          showSuccessBanner: showSuccessBanner,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  void _handleTabSelected(BottomTab tab) {
    if (tab == BottomTab.checklist) return;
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
    if (tab == BottomTab.pack) {
      Navigator.of(context).pushReplacement(
        noAnimationRoute<void>(
          (_) => PacksPage(
            itemRepository: widget.itemRepository,
            packRepository: widget.packRepository,
            checklistRepository: widget.checklistRepository,
            meRepository: widget.meRepository,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      noAnimationRoute<void>(
        (_) => MePage(
          meRepository: widget.meRepository,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
          checklistRepository: widget.checklistRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: ChecklistScaffold(
        background: const ChecklistSunset(),
        floating: ModuleFloatingAddButton(onPressed: _openCreateSheet),
        bottomBar: SafeArea(
          top: false,
          child: BottomNav(
            currentTab: BottomTab.checklist,
            onTabSelected: _handleTabSelected,
          ),
        ),
        children: [
          ModuleTopBar(
            title: '我的清单',
            foregroundColor: ListingStyle.header,
            trailing: Icons.search_rounded,
            onTrailingTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChecklistSearchPage(
                    checklistRepository: widget.checklistRepository,
                    itemRepository: widget.itemRepository,
                    packRepository: widget.packRepository,
                  ),
                ),
              );
              if (mounted) await _refresh();
            },
          ),
          Expanded(
            child: FutureBuilder<List<Checklist>>(
              future: _checklistsFuture,
              builder: (context, snapshot) {
                final checklists = snapshot.data ?? const <Checklist>[];
                if (snapshot.connectionState == ConnectionState.waiting &&
                    checklists.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError && checklists.isEmpty) {
                  return ChecklistErrorView(
                    message: snapshot.error.toString(),
                    onRetry: _refresh,
                  );
                }
                if (checklists.isEmpty) return const ChecklistEmptyState();
                return ChecklistList(
                  checklists: checklists,
                  hasFloatingButton: true,
                  topPadding: ChecklistSunset.listPadding(context),
                  spacing: 12,
                  onRefresh: _refresh,
                  onTap: _openChecklist,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
