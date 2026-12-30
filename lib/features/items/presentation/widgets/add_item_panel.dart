part of 'ai_bulk_add_item_sheet.dart';

const _peach = Color(0xFFFEC7B4);
const _coral = Color(0xFFFC819E);
const _rose = Color(0xFFF7418F);
const _teal = Color(0xFF48B3AF);
const _green = Color(0xFFA7E399);

class _Sparkle extends StatelessWidget {
  const _Sparkle(this.size, this.color);
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/common/ai_sparkle.svg',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}

/// The input and review sheets keep the primary action above the keyboard.
/// On very short screens let the action scroll with the content.
class _ItemBottomPanel extends StatelessWidget {
  const _ItemBottomPanel({
    required this.child,
    this.footer,
    this.scrollable = true,
  });

  final Widget child;
  final Widget? footer;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
              final content = Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: child,
              );
              if (footer == null) {
                return SingleChildScrollView(
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.only(bottom: 24),
                    child: content,
                  ),
                );
              }
              if (constraints.maxHeight < (scrollable ? 240 : 340) ||
                  MediaQuery.textScalerOf(context).scale(16) > 24) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [content, footer!],
                  ),
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: scrollable
                        ? SingleChildScrollView(child: content)
                        : content,
                  ),
                  footer!,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.only(top: 10),
      width: 38,
      height: 4,
      decoration: BoxDecoration(
        color: PicpacTypography.muted.withValues(alpha: .22),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

class _SheetHandleHeader extends StatelessWidget {
  const _SheetHandleHeader({required this.title, this.leading, this.suffix});
  final String title;
  final Widget? leading;
  final String? suffix;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const _Handle(),
      Padding(
        padding: const EdgeInsets.only(left: 4, top: 1),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Expanded(
              child: Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(title, style: PicpacTypography.contentTitle),
                  if (suffix != null)
                    Text(suffix!, style: PicpacTypography.caption),
                ],
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              alignment: Alignment.centerRight,
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.of(context).pop(),
              icon: CircleAvatar(
                radius: 17,
                backgroundColor: PicpacTypography.muted.withValues(alpha: .07),
                child: const Icon(
                  Icons.close_rounded,
                  size: 21,
                  color: PicpacTypography.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ActionFooter extends StatelessWidget {
  const _ActionFooter({
    required this.label,
    required this.onPressed,
    this.saving = false,
    this.analyze = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool saving;
  final bool analyze;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(
      onPressed: saving ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _teal,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: const StadiumBorder(),
      ),
      child: saving
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (analyze) ...[
                  _Sparkle(
                    16,
                    onPressed == null ? PicpacTypography.muted : Colors.white,
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: PicpacTypography.action,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
    );
    return ColoredBox(
      color: _coral.withValues(alpha: .075),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (!analyze) return button;
            final limits = Text(
              '每天可解析 3 次\n场景推荐最多 12 件',
              style: PicpacTypography.caption,
            );
            final scale = MediaQuery.textScalerOf(context);
            if (constraints.maxWidth <
                scale.scale(13) * 10 + scale.scale(16) * 4 + 64) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [limits, const SizedBox(height: 8), button],
              );
            }
            return Row(
              children: [
                Expanded(child: limits),
                const SizedBox(width: 8),
                SizedBox(
                  width: (constraints.maxWidth * .46).clamp(120.0, 162.0),
                  child: button,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
