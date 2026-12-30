import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/typography.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/item.dart';
import '../../data/item_repository.dart';
import 'add_item_sheet.dart';
import 'item_icon_image.dart';
import 'item_shared_widgets.dart';

part 'add_item_method_sheet.dart';
part 'add_item_panel.dart';
part 'ai_item_input.dart';
part 'ai_item_drafts.dart';

enum _AiBulkStep { input, analyzing, drafts, editing }

class AiBulkAddItemSheet extends StatefulWidget {
  const AiBulkAddItemSheet({
    super.key,
    required this.repository,
    required this.categories,
  });

  final ItemRepository repository;
  final List<ItemCategory> categories;

  @override
  State<AiBulkAddItemSheet> createState() => _AiBulkAddItemSheetState();
}

class _AiBulkAddItemSheetState extends State<AiBulkAddItemSheet> {
  final _controller = TextEditingController();
  _AiBulkStep _step = _AiBulkStep.input;
  List<ItemDraft> _drafts = const [];
  int? _editingDraftIndex;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _step == _AiBulkStep.analyzing) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _step = _AiBulkStep.analyzing;
      _error = null;
    });
    try {
      final drafts = await widget.repository.generateItemDrafts(text);
      if (!mounted) return;
      setState(() {
        _drafts = drafts;
        if (drafts.isEmpty) {
          _step = _AiBulkStep.input;
          _error = '未解析出物品。试试补充目的地、活动或物品名称。';
        } else {
          _step = _AiBulkStep.drafts;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _step = _AiBulkStep.input;
        _error = switch (error) {
          ApiException(statusCode: 429) => '今日批量解析已达 3 次上限，请明日再试',
          ApiException(statusCode: 401) => '登录已过期，请重新登录。',
          _ => '解析失败，请稍后重试。',
        };
      });
    }
  }

  Future<void> _saveAll() async {
    if (_saving || _drafts.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final items = await widget.repository.batchCreateItems(_drafts);
      if (mounted) Navigator.of(context).pop(items);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString();
        });
      }
    }
  }

  void _editDraft(int index) {
    setState(() {
      _editingDraftIndex = index;
      _step = _AiBulkStep.editing;
    });
  }

  void _saveDraftEdit(ItemDraft updated) {
    final index = _editingDraftIndex;
    if (index == null) return;
    setState(() {
      _drafts = [..._drafts.take(index), updated, ..._drafts.skip(index + 1)];
      _editingDraftIndex = null;
      _step = _AiBulkStep.drafts;
    });
    AppToast.show(context, '草稿已更新', success: true);
  }

  void _returnToDrafts() {
    setState(() {
      _editingDraftIndex = null;
      _step = _AiBulkStep.drafts;
    });
  }

  Future<void> _deleteDraft(int index) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 54),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 34, 28, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset('assets/common/trash.svg', width: 118),
                const SizedBox(height: 18),
                Text('确认删除该草稿吗？', style: PicpacTypography.contentTitle),
                const SizedBox(height: 20),
                SizedBox(
                  width: 158,
                  height: 50,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFF5757),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text('删除'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('取消'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (shouldDelete != true || !mounted) return;
    setState(() {
      _drafts = [..._drafts.take(index), ..._drafts.skip(index + 1)];
    });
    AppToast.show(context, '删除成功', success: true);
  }

  void _previewDraft(ItemDraft draft) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (context) {
        return _DraftPreviewSheet(draft: draft);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheet = switch (_step) {
      _AiBulkStep.input => _AiItemInput(
        controller: _controller,
        error: _error,
        onChanged: () => setState(() => _error = null),
        onAnalyze: _analyze,
      ),
      _AiBulkStep.analyzing => _AnalyzingPanel(_controller.text.trim()),
      _AiBulkStep.drafts => _buildDrafts(),
      _AiBulkStep.editing => _buildEditing(),
    };
    return SizedBox(
      height: MediaQuery.sizeOf(context).height,
      child: Align(alignment: Alignment.bottomCenter, child: sheet),
    );
  }

  Widget _buildDrafts() => _DraftReview(
    drafts: _drafts,
    saving: _saving,
    error: _error,
    onPreview: _previewDraft,
    onEdit: _editDraft,
    onDelete: _deleteDraft,
    onSave: _saveAll,
  );

  Widget _buildEditing() {
    final index = _editingDraftIndex;
    if (index == null || index < 0 || index >= _drafts.length) {
      return _buildDrafts();
    }
    final draft = _drafts[index];
    return AddItemSheet(
      initialItem: Item(
        id: 'draft-$index',
        name: draft.name,
        description: draft.description,
        categoryId: draft.categoryId,
        categoryKey: draft.categoryKey,
        categoryName: draft.categoryName,
      ),
      title: '编辑物品',
      submitLabel: '保存',
      categories: widget.categories,
      onBack: _returnToDrafts,
      onCancel: () => Navigator.of(context).pop(),
      popOnSubmit: false,
      onSubmitted: (item) {
        _saveDraftEdit(
          ItemDraft(
            name: item.name,
            description: item.description,
            categoryId: item.categoryId,
            categoryKey: item.categoryKey,
            categoryName: item.categoryName,
          ),
        );
      },
      onSubmit: (name, categoryId, description, photos) async {
        final category = _categoryFor(categoryId);
        return Item(
          id: 'draft-$index',
          name: name,
          description: description,
          categoryId: category?.id ?? categoryId,
          categoryKey: category?.key ?? draft.categoryKey,
          categoryName: category?.name ?? draft.categoryName,
        );
      },
    );
  }

  ItemCategory? _categoryFor(String categoryId) {
    for (final category in widget.categories) {
      if (category.id == categoryId) return category;
    }
    return null;
  }
}
