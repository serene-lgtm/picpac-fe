import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/creation_sheet.dart';
import '../../../../shared/widgets/creation_sheet_selector.dart';
import '../../data/item.dart';

part 'item_category_picker.dart';

/// Shared by manual entry, personal item edits and the AI draft review.
/// The caller supplies the extra controls and decides when to persist the data.
class ItemFormSheet extends StatefulWidget {
  const ItemFormSheet({
    super.key,
    required this.categories,
    required this.onSubmit,
    required this.extra,
    this.initial,
    this.onClose,
    this.saving = false,
  });

  final List<ItemCategory> categories;
  final ItemDraft? initial;
  final ValueChanged<ItemDraft>? onSubmit;
  final VoidCallback? onClose;
  final Widget extra;
  final bool saving;

  @override
  State<ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends State<ItemFormSheet> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _description = TextEditingController(
    text: widget.initial?.description,
  );
  late String _categoryId = widget.initial?.categoryId ?? '';

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  List<ItemCategory> get _options {
    final initial = widget.initial;
    final options = widget.categories;
    // A draft can already have a category while the library is still loading.
    if (initial == null ||
        initial.categoryId.isEmpty ||
        initial.categoryName.isEmpty ||
        options.any((c) => c.id == initial.categoryId)) {
      return options;
    }
    return [
      ...options,
      ItemCategory(
        id: initial.categoryId,
        key: initial.categoryKey,
        name: initial.categoryName,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final selected = options.where((c) => c.id == _categoryId).firstOrNull;
    return CreationSheet(
      name: _name,
      autofocusName: widget.initial == null,
      nameHint: '物品名称',
      description: _description,
      leading: FormField<String>(
        initialValue: _categoryId,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (value) =>
            value == null || value.trim().isEmpty ? '请选择分类' : null,
        builder: (field) => _CategoryPickerField(
          label: selected?.name ?? '',
          categories: options,
          enabled: !widget.saving,
          errorText: field.errorText,
          onChanged: (category) {
            setState(() => _categoryId = category.id);
            field.didChange(category.id);
          },
        ),
      ),
      extra: widget.extra,
      saving: widget.saving,
      onClose: widget.onClose,
      submitLabel: '保存',
      onSubmit: widget.onSubmit == null
          ? null
          : () => widget.onSubmit!(
              ItemDraft(
                name: _name.text.trim(),
                description: _description.text.trim(),
                categoryId: _categoryId,
                categoryKey: selected?.key ?? widget.initial?.categoryKey ?? '',
                categoryName:
                    selected?.name ?? widget.initial?.categoryName ?? '',
              ),
            ),
    );
  }
}
