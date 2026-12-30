import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/typography.dart';
import 'action_sheet_layout.dart';
import 'creation_sheet_selector.dart';

/// A bottom-aligned, keyboard-aware form shared by the three creation flows.
class CreationSheet extends StatelessWidget {
  const CreationSheet({
    super.key,
    required this.name,
    required this.nameHint,
    required this.leading,
    required this.submitLabel,
    required this.onSubmit,
    this.description,
    this.extra,
    this.onClose,
    this.autofocusName = true,
    this.saving = false,
  });

  static const nameLimit = 20;
  static const descriptionLimit = 200;

  final TextEditingController name;
  final String nameHint;
  final TextEditingController? description;
  final Widget? extra;
  final Widget leading;
  final String submitLabel;
  final VoidCallback? onSubmit;
  final VoidCallback? onClose;
  final bool autofocusName;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return Form(
      child: Builder(
        builder: (context) => ActionSheetLayout(
          leading: leading,
          label: submitLabel,
          busy: saving,
          onPressed: onSubmit == null
              ? null
              : () {
                  if (Form.of(context).validate()) {
                    FocusScope.of(context).unfocus();
                    onSubmit!();
                  }
                },
          content: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NameField(
                  controller: name,
                  autofocus: autofocusName,
                  hint: nameHint,
                  onClose: onClose ?? () => Navigator.of(context).pop(),
                ),
                if (description != null) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _DescriptionField(controller: description!),
                  ),
                ] else
                  const SizedBox(height: 60),
                if (extra != null) ...[const SizedBox(height: 12), extra!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.autofocus,
    required this.hint,
    required this.onClose,
  });

  final TextEditingController controller;
  final bool autofocus;
  final String hint;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final field = TextFormField(
      controller: controller,
      autofocus: autofocus,
      minLines: 1,
      maxLines: 3,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
      maxLength: CreationSheet.nameLimit,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      style: PicpacTypography.listTitle,
      cursorColor: Theme.of(context).colorScheme.primary,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) =>
          value == null || value.trim().isEmpty ? '请输入$hint' : null,
      decoration: InputDecoration(
        hint: Padding(
          padding: const EdgeInsets.only(left: 5),
          child: RequiredLabel(
            hint,
            style: PicpacTypography.hint.copyWith(color: PicpacTypography.ink),
          ),
        ),
        isDense: true,
        filled: false,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        counterText: '',
        errorStyle: PicpacTypography.caption.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    );
    return ValueListenableBuilder(
      valueListenable: controller,
      child: field,
      builder: (context, value, child) {
        final length = value.text.characters.length;
        final below =
            length == CreationSheet.nameLimit ||
            MediaQuery.textScalerOf(context).scale(16) > 20;
        final counter = _Counter(length, CreationSheet.nameLimit);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              children: [
                Expanded(child: child!),
                if (!below) ...[const SizedBox(width: 8), counter],
                const SizedBox(width: 4),
                SheetCloseButton(onClose: onClose),
              ],
            ),
            if (below) counter,
          ],
        );
      },
    );
  }
}

class _DescriptionField extends StatelessWidget {
  const _DescriptionField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      style: PicpacTypography.body,
      minLines: 5,
      maxLines: 5,
      textInputAction: TextInputAction.newline,
      maxLength: CreationSheet.descriptionLimit,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      cursorColor: Theme.of(context).colorScheme.primary,
      decoration: InputDecoration(
        hintText: '添加描述（选填）',
        hintStyle: PicpacTypography.hint,
        filled: false,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        border: InputBorder.none,
      ),
      buildCounter:
          (context, {required currentLength, required isFocused, maxLength}) =>
              _Counter(currentLength, CreationSheet.descriptionLimit),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter(this.length, this.limit);
  final int length;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final full = length == limit;
    return Text(
      '$length/$limit${full ? ' · 已达字数上限' : ''}',
      style: full
          ? PicpacTypography.caption.copyWith(
              color: Theme.of(context).colorScheme.error,
            )
          : PicpacTypography.caption,
    );
  }
}
