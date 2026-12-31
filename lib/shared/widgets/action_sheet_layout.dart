import 'package:flutter/material.dart';

import '../../app/typography.dart';

/// Shared keyboard insets, scroll behavior and action row for bottom sheets.
class ActionSheetLayout extends StatelessWidget {
  const ActionSheetLayout({
    super.key,
    required this.content,
    required this.leading,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final Widget content;
  final Widget leading;
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        bottom: false,
        minimum: const EdgeInsets.only(top: 12),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final footer = ActionFooter(
                leading: leading,
                label: label,
                saving: busy,
                onPressed: onPressed,
              );
              // Very short landscape screens need to scroll the actions too.
              if (constraints.maxHeight < 180 ||
                  MediaQuery.textScalerOf(context).scale(16) > 24) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [content, footer],
                  ),
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: SingleChildScrollView(child: content)),
                  footer,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key, this.onClose, this.overPhoto = false});

  final VoidCallback? onClose;
  final bool overPhoto;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    onPressed: onClose ?? () => Navigator.of(context).pop(),
    icon: CircleAvatar(
      radius: 17,
      backgroundColor: overPhoto
          ? const Color(0xE6FFFFFF)
          : const Color(0xFFF4F4F4),
      child: const Icon(
        Icons.close_rounded,
        size: 21,
        color: PicpacTypography.muted,
      ),
    ),
  );
}

/// Shared count or hint and primary action for sheets and full-page pickers.
class ActionFooter extends StatelessWidget {
  const ActionFooter({
    super.key,
    required this.leading,
    required this.label,
    required this.saving,
    required this.onPressed,
    this.minimumPadding = const EdgeInsets.fromLTRB(20, 16, 16, 16),
  });
  static const _buttonWidth = 108.0;

  final Widget leading;
  final String label;
  final bool saving;
  final VoidCallback? onPressed;
  final EdgeInsets minimumPadding;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(_buttonWidth, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
      ),
      onPressed: saving ? null : onPressed,
      child: saving
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label, style: PicpacTypography.action),
    );
    return ColoredBox(
      color: const Color(0xFFFFF7F9),
      child: SafeArea(
        top: false,
        minimum: minimumPadding,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <
                _buttonWidth +
                    52 +
                    5 * MediaQuery.textScalerOf(context).scale(16)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [leading, const SizedBox(height: 8), button],
              );
            }
            return Row(
              children: [
                Expanded(child: leading),
                const SizedBox(width: 8),
                button,
              ],
            );
          },
        ),
      ),
    );
  }
}
