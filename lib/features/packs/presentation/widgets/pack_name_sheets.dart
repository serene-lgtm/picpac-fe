part of '../pages/create_pack_page.dart';

class _CreatePackNameForm extends StatefulWidget {
  const _CreatePackNameForm({
    required this.itemRepository,
    required this.packRepository,
    required this.onCreated,
  });

  final ItemRepository itemRepository;
  final PackRepository packRepository;
  final ValueChanged<_PackItemsEditResult> onCreated;

  @override
  State<_CreatePackNameForm> createState() => _CreatePackNameFormState();
}

class _CreatePackNameFormState extends State<_CreatePackNameForm> {
  final _packNameController = TextEditingController();
  final _draft = _PackDraft('');
  bool _confirming = false;
  int? _selectedCount;

  void _next() {
    if (ModalRoute.isCurrentOf(context) != true) return;
    _draft.name = _packNameController.text.trim();
    _updateCount();
    // Leave the sheet in place so even an interactive swipe reveals it directly.
    Navigator.of(context).push(
      MaterialPageRoute<_PackItemsEditResult>(
        builder: (_) => PackItemPickerPage._create(
          draft: _draft,
          itemRepository: widget.itemRepository,
          packRepository: widget.packRepository,
          onCreated: widget.onCreated,
          onSelectionChanged: _updateCount,
        ),
      ),
    );
  }

  void _updateCount() {
    setState(() => _selectedCount = _draft.selected.length);
  }

  Future<void> _confirmDiscard() async {
    if (_confirming) return;
    _confirming = true;
    // Don't restore the name editor's keyboard while dismissing the dialog.
    FocusScope.of(context).unfocus();
    final discard = await showDeleteConfirmation(
      context: context,
      title: '放弃创建套组？',
      message: '已填写的名称和选择的物品将不会保存。',
      confirmLabel: '放弃创建',
      cancelLabel: '继续创建',
      waitForDismissal: true,
    );
    _confirming = false;
    if (mounted && discard == true && ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _packNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _draft.selected.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: CreationSheet(
        name: _packNameController,
        nameHint: '套组名称',
        leading: _selectedCount != null
            ? Text('已选 $_selectedCount 件物品', style: PicpacTypography.label)
            : Text('接下来选择物品', style: PicpacTypography.caption),
        submitLabel: '下一步',
        onClose: () => Navigator.of(context).maybePop(),
        onSubmit: _next,
      ),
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

bool _isValidPackName(String name) => _packNameError(name) == null;

String? _packNameError(String name) {
  if (name.trim().isEmpty) return '请输入套组名';
  if (name.characters.length > _packNameMaxLength) {
    return '套组名不能超过$_packNameMaxLength个字符';
  }
  return null;
}
