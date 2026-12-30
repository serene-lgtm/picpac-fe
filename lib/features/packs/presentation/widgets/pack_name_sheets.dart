part of '../pages/create_pack_page.dart';

class _CreatePackNameForm extends StatefulWidget {
  const _CreatePackNameForm();

  @override
  State<_CreatePackNameForm> createState() => _CreatePackNameFormState();
}

class _CreatePackNameFormState extends State<_CreatePackNameForm> {
  final _packNameController = TextEditingController();

  @override
  void dispose() {
    _packNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CreationSheet(
      name: _packNameController,
      nameHint: '套组名称',
      leading: Text('接下来选择物品', style: PicpacTypography.caption),
      submitLabel: '下一步',
      onSubmit: () =>
          Navigator.of(context).pop(_packNameController.text.trim()),
    );
  }
}

class _PackNameSheetSurface extends StatelessWidget {
  const _PackNameSheetSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Modal bottom sheets do not resize themselves when the keyboard opens.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        clipBehavior: Clip.antiAlias,
        elevation: 10,
        shadowColor: const Color(0x33000000),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 36),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}

class _PackMoreActionsSheet extends StatelessWidget {
  const _PackMoreActionsSheet({
    required this.deleting,
    required this.onEditName,
    required this.onDelete,
  });

  final bool deleting;
  final VoidCallback onEditName;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 64,
              child: TextButton(
                onPressed: onEditName,
                style: TextButton.styleFrom(foregroundColor: Colors.black),
                child: Text('修改套组名', style: PicpacTypography.action),
              ),
            ),
            SizedBox(
              height: 64,
              child: TextButton(
                onPressed: deleting ? null : onDelete,
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: Text(
                  deleting ? '删除中...' : '删除套组',
                  style: PicpacTypography.action,
                ),
              ),
            ),
            const Divider(height: 8, thickness: 8, color: Color(0xFFF3F3F6)),
            SizedBox(
              height: 64,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: Colors.black),
                child: Text('取消', style: PicpacTypography.action),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

bool _isValidPackName(String name) => _packNameError(name) == null;

String? _packNameError(String name) {
  if (name.trim().isEmpty) return '请输入套组名';
  if (name.characters.length > _packNameMaxLength) {
    return '套组名不能超过$_packNameMaxLength个字符';
  }
  return null;
}
