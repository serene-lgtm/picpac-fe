part of '../pages/create_pack_page.dart';

class _PackLoadError extends StatelessWidget {
  const _PackLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: PicpacTypography.body.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}

class _PickerTopBar extends StatelessWidget {
  const _PickerTopBar({
    required this.title,
    required this.onRename,
    required this.submitting,
    required this.onBack,
    required this.onDone,
  });

  final String title;
  final VoidCallback? onRename;
  final bool submitting;
  final VoidCallback onBack;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    return ModuleTopBar(
      title: title,
      titleBuilder: onRename == null ? null : _editableTitle,
      leading: Icons.chevron_left_rounded,
      trailingText: submitting ? null : '完成',
      trailingTextColor: PicpacTypography.heading,
      onLeadingTap: submitting ? null : onBack,
      onTrailingTap: submitting ? null : onDone,
    );
  }

  Widget _editableTitle(Widget name) {
    return Tooltip(
      message: '修改套组名',
      child: TextButton(
        onPressed: submitting ? null : onRename,
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: name),
            const SizedBox(width: 4),
            const DraftPencil(),
          ],
        ),
      ),
    );
  }
}

class _PackSearchField extends StatelessWidget {
  const _PackSearchField({required this.controller, this.autofocus = false});

  final DebouncedSearchController controller;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, child) => _buildField(value.text.isNotEmpty),
    );
  }

  Widget _buildField(bool hasText) {
    return SizedBox(
      height: 52,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        textInputAction: TextInputAction.search,
        onSubmitted: controller.submit,
        decoration: InputDecoration(
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFFC3C5CC),
            size: 28,
          ),
          suffixIcon: hasText
              ? IconButton(
                  onPressed: controller.clear,
                  icon: const CircleAvatar(
                    radius: 8,
                    backgroundColor: Color(0xFFC9C9CF),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                  tooltip: '清空',
                )
              : null,
          hintText: '',
          hintStyle: PicpacTypography.hint,
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(28),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _PickerError extends StatelessWidget {
  const _PickerError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: PicpacTypography.body.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}

class _PackTopBar extends StatelessWidget {
  const _PackTopBar({
    required this.title,
    required this.trailing,
    this.leading,
    this.onLeadingTap,
    this.onTrailingTap,
  });

  final String title;
  final IconData trailing;
  final IconData? leading;
  final VoidCallback? onLeadingTap;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return ModuleTopBar(
      title: title,
      leading: leading,
      trailing: trailing,
      onLeadingTap: onLeadingTap,
      onTrailingTap: onTrailingTap,
    );
  }
}

class _PackDetailBottomActions extends StatelessWidget {
  const _PackDetailBottomActions({
    required this.leftLabel,
    required this.rightLabel,
    required this.onLeft,
    required this.onRight,
  });

  final String leftLabel;
  final String rightLabel;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: Color(0xFFF7FFF8),
        border: Border(top: BorderSide(color: Color(0xFFE7E7EC))),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: onLeft,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF60716F),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 28),
                  child: Text(leftLabel),
                ),
              ),
            ),
          ),
          Expanded(
            child: TextButton(
              onPressed: onRight,
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 28),
                  child: Text(rightLabel),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackDetailItemCard extends StatelessWidget {
  const _PackDetailItemCard({
    this.item,
    required this.name,
    required this.description,
    this.onTap,
  });

  final Item? item;
  final String name;
  final String description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppItemTile(
      item: item,
      title: name,
      description: description,
      onTap: onTap,
      backgroundColor: _packCardColor,
      border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
      borderRadius: 6,
      padding: const EdgeInsets.fromLTRB(20, 6, 18, 6),
    );
  }
}

class _PackGradientBackground extends StatelessWidget {
  const _PackGradientBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _packGradientColors,
        ),
      ),
      child: child,
    );
  }
}
