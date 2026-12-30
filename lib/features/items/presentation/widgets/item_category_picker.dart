part of 'item_form_sheet.dart';

class _CategoryPickerField extends StatelessWidget {
  const _CategoryPickerField({
    required this.label,
    required this.categories,
    required this.enabled,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final List<ItemCategory> categories;
  final bool enabled;
  final ValueChanged<ItemCategory> onChanged;
  final String? errorText;

  // The selector sits at the bottom edge. Give its
  // searchable list a separate route so it stays above the keyboard.
  Future<void> _openCategoryMenu(BuildContext context) async {
    final category = await showModalBottomSheet<ItemCategory>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          minimum: const EdgeInsets.all(12),
          child: _CategoryPickerMenu(
            categories: categories,
            onSelected: (category) => Navigator.of(context).pop(category),
          ),
        ),
      ),
    );
    if (context.mounted && category != null) onChanged(category);
  }

  @override
  Widget build(BuildContext context) {
    final hasValue = label.trim().isNotEmpty;
    return CreationSheetSelector(
      iconAsset: 'assets/common/create_category.svg',
      label: hasValue ? label : '选择分类',
      requiredHint: !hasValue,
      error: errorText,
      onTap: enabled ? () => _openCategoryMenu(context) : null,
    );
  }
}

class _CategoryPickerMenu extends StatefulWidget {
  const _CategoryPickerMenu({
    required this.categories,
    required this.onSelected,
  });

  final List<ItemCategory> categories;
  final ValueChanged<ItemCategory> onSelected;

  @override
  State<_CategoryPickerMenu> createState() => _CategoryPickerMenuState();
}

class _CategoryPickerMenuState extends State<_CategoryPickerMenu> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final query = _search.trim().toLowerCase();
    final categories = query.isEmpty
        ? widget.categories
        : widget.categories
              .where(
                (category) =>
                    category.name.toLowerCase().contains(query) ||
                    category.key.toLowerCase().contains(query),
              )
              .toList(growable: false);
    return Container(
      constraints: const BoxConstraints(maxHeight: 286),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE1E4EA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: SizedBox(
              height: 40,
              child: TextField(
                textInputAction: TextInputAction.search,
                autofocus: true,
                onChanged: (value) => setState(() => _search = value),
                decoration: InputDecoration(
                  hintText: '搜索分类',
                  hintStyle: PicpacTypography.hint,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFFAEB5BE),
                    size: 20,
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 38),
                  filled: true,
                  fillColor: const Color(0xFFF0F1F6),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          Flexible(
            child: categories.isEmpty
                ? Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Text('没有匹配分类', style: PicpacTypography.hint),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 6),
                    shrinkWrap: true,
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return InkWell(
                        onTap: () => widget.onSelected(category),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 13,
                          ),
                          child: Text(
                            category.name,
                            style: PicpacTypography.listTitle,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
