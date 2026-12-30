part of 'ai_bulk_add_item_sheet.dart';

const _draftCover = 'assets/common/ai_draft.svg';

class _DraftReview extends StatelessWidget {
  const _DraftReview({
    required this.drafts,
    required this.saving,
    required this.error,
    required this.onPreview,
    required this.onEdit,
    required this.onDelete,
    required this.onSave,
  });
  final List<ItemDraft> drafts;
  final bool saving;
  final String? error;
  final ValueChanged<ItemDraft> onPreview;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onDelete;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => _ItemBottomPanel(
    scrollable: false,
    footer: _ActionFooter(
      label: '全部保存（${drafts.length} 件）',
      onPressed: drafts.isEmpty ? null : onSave,
      saving: saving,
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 520),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHandleHeader(
            title: '解析完成',
            leading: const Icon(
              Icons.check_circle_rounded,
              size: 23,
              color: _teal,
            ),
            suffix: '共 ${drafts.length} 件',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 13),
            child: Text('请核对物品，保存前可编辑或删除', style: PicpacTypography.caption),
          ),
          Flexible(
            child: drafts.isEmpty
                ? Center(
                    heightFactor: 4,
                    child: Text('未解析出物品', style: PicpacTypography.hint),
                  )
                : AbsorbPointer(
                    absorbing: saving,
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: drafts.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        thickness: .6,
                        indent: 60,
                        endIndent: 4,
                        color: PicpacTypography.muted.withValues(alpha: .18),
                      ),
                      itemBuilder: (_, index) => _ItemDraftTile(
                        draft: drafts[index],
                        onTap: () => onPreview(drafts[index]),
                        onEdit: () => onEdit(index),
                        onDelete: () => onDelete(index),
                      ),
                    ),
                  ),
          ),
          if (error != null)
            Text(
              error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: PicpacTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          const SizedBox(height: 14),
        ],
      ),
    ),
  );
}

class _ItemDraftTile extends StatelessWidget {
  const _ItemDraftTile({
    required this.draft,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });
  final ItemDraft draft;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subtitle = draft.categoryName.isEmpty
        ? draft.description
        : draft.categoryName;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
        child: Row(
          children: [
            SvgPicture.asset(
              _draftCover,
              width: 42,
              height: 42,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.name,
                    style: PicpacTypography.listTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: PicpacTypography.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: '编辑草稿',
              onPressed: onEdit,
              icon: SvgPicture.asset(
                'assets/common/draft_pencil.svg',
                width: 24,
                height: 24,
              ),
            ),
            IconButton(
              tooltip: '删除草稿',
              onPressed: onDelete,
              icon: const Icon(CupertinoIcons.trash, size: 21, color: _rose),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftPreviewSheet extends StatelessWidget {
  const _DraftPreviewSheet({required this.draft});

  final ItemDraft draft;

  @override
  Widget build(BuildContext context) {
    return _ItemBottomPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandleHeader(title: '查看物品'),
          const SizedBox(height: 20),
          Center(
            child: SvgPicture.asset(
              _draftCover,
              width: 180,
              height: 180,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: 16),
          Text(draft.name, style: PicpacTypography.contentTitle),
          if (draft.categoryName.isNotEmpty) ...[
            const SizedBox(height: 10),
            ItemCategoryPill(label: draft.categoryName),
          ],
          const SizedBox(height: 10),
          const Divider(color: Color(0xFFE1E4E8)),
          const SizedBox(height: 10),
          Text(
            draft.description.isEmpty ? '暂无描述' : draft.description,
            style: PicpacTypography.body,
          ),
        ],
      ),
    );
  }
}
