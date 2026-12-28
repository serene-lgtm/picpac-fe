import 'package:flutter/material.dart';

import '../../app/typography.dart';
import 'debounced_search_controller.dart';

class SearchPillField extends StatelessWidget {
  const SearchPillField({
    super.key,
    required this.controller,
    this.autofocus = false,
    this.enabled = true,
    this.hintText = '请输入关键词',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
  });

  SearchPillField.debounced({
    super.key,
    required DebouncedSearchController this.controller,
    this.autofocus = false,
    this.hintText = '搜索',
  }) : enabled = true,
       onChanged = null,
       onSubmitted = controller.submit,
       onClear = controller.clear;

  final TextEditingController controller;
  final bool autofocus;
  final bool enabled;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, child) => _buildField(value.text.isNotEmpty),
    );
  }

  Widget _buildField(bool hasText) {
    return Container(
      height: 51,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        enabled: enabled,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFFC4C7CC),
          ),
          suffixIcon: hasText
              ? IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.cancel_rounded),
                  color: const Color(0xFFC4C7CC),
                  iconSize: 18,
                )
              : null,
          hintText: hintText,
          hintStyle: PicpacTypography.hint,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}
