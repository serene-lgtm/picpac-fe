part of '../pages/create_pack_page.dart';

enum _PackAction { editName, deleted }

Future<_PackAction?> _showPackMoreActions(
  BuildContext context, {
  required String name,
  Future<void> Function()? onDelete,
}) {
  FocusScope.of(context).unfocus();
  return showModalBottomSheet<_PackAction>(
    context: context,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    builder: (_) => _PackMoreActionsSheet(name: name, onDelete: onDelete),
  );
}

Future<_PackAction?> _showSavedPackActions(
  BuildContext context, {
  required Pack pack,
  required PackRepository repository,
  required ValueChanged<Pack> onRenamed,
}) async {
  final action = await _showPackMoreActions(
    context,
    name: pack.name,
    onDelete: () => repository.deletePack(pack.id),
  );
  if (!context.mounted || action != _PackAction.editName) return action;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    builder: (_) => _EditPackNameSheet(
      initialName: pack.name,
      onSave: (name) async {
        try {
          final updated = await repository.updatePackProfile(
            packId: pack.id,
            name: name,
            description: pack.description,
          );
          if (!context.mounted) return false;
          onRenamed(updated);
          AppToast.show(context, '修改成功', success: true);
          return true;
        } catch (_) {
          if (context.mounted) AppToast.show(context, '保存失败，请稍后重试');
          return false;
        }
      },
    ),
  );
  return action;
}

class _PackMoreActionsSheet extends StatefulWidget {
  const _PackMoreActionsSheet({required this.name, required this.onDelete});

  final String name;

  final Future<void> Function()? onDelete;

  @override
  State<_PackMoreActionsSheet> createState() => _PackMoreActionsSheetState();
}

class _PackMoreActionsSheetState extends State<_PackMoreActionsSheet> {
  bool _deleting = false;

  Future<void> _delete() async {
    final confirmed = await showDeleteConfirmation(
      context: context,
      title: '确认删除套组「${widget.name}」吗？',
      message: widget.onDelete == null ? '将放弃本次创建，物品库中的物品会保留。' : '物品库中的物品会保留。',
      confirmLabel: '删除',
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.onDelete?.call();
      if (!mounted) return;
      AppToast.show(context, '删除成功', success: true);
      Navigator.of(context).pop(_PackAction.deleted);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      AppToast.show(context, '删除失败，请稍后重试');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<_PackAction>(
      canPop: !_deleting,
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _action(
                  '编辑套组名',
                  () => Navigator.of(context).pop(_PackAction.editName),
                ),
                _action(
                  _deleting ? '删除中...' : '删除套组',
                  _delete,
                  destructive: true,
                ),
                const Divider(
                  height: 8,
                  thickness: 8,
                  color: Color(0xFFF3F3F6),
                ),
                _action('取消', () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _action(String label, VoidCallback onTap, {bool destructive = false}) {
    return TextButton(
      onPressed: _deleting ? null : onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(64),
        foregroundColor: destructive ? Colors.red : PicpacTypography.ink,
      ),
      child: Text(label, style: PicpacTypography.action),
    );
  }
}
