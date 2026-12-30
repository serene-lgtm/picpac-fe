part of 'ai_bulk_add_item_sheet.dart';

enum AddItemMethod { manual, aiBulk }

class AddItemMethodSheet extends StatelessWidget {
  const AddItemMethodSheet({
    super.key,
    required this.onManual,
    required this.onAiBulk,
  });
  final VoidCallback onManual;
  final VoidCallback onAiBulk;

  @override
  Widget build(BuildContext context) => _ItemBottomPanel(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _SheetHandleHeader(title: '添加物品'),
        const SizedBox(height: 6),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _AddMethodCard(
                  icon: SvgPicture.asset(
                    'assets/common/add_item_manual.svg',
                    width: 75,
                    excludeFromSemantics: true,
                  ),
                  color: _peach,
                  title: '逐一添加',
                  subtitle: '手动填写物品信息',
                  onTap: onManual,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AddMethodCard(
                  icon: const _BulkIllustration(),
                  color: _teal,
                  title: 'AI 批量添加',
                  subtitle: '列出物品或描述场景',
                  onTap: onAiBulk,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AddMethodCard extends StatelessWidget {
  const _AddMethodCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: color.withValues(alpha: .36),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 15, 8, 23),
          child: Column(
            children: [
              SizedBox(
                height: 80,
                child: Center(
                  child: FittedBox(fit: BoxFit.scaleDown, child: icon),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                style: PicpacTypography.listTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: PicpacTypography.caption.copyWith(
                  color: PicpacTypography.ink,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _BulkIllustration extends StatelessWidget {
  const _BulkIllustration();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 132,
    height: 80,
    child: Stack(
      children: [
        const Positioned(left: 18, top: 3, child: _Sparkle(16, _teal)),
        Positioned(
          left: 6,
          top: 24,
          child: Transform.rotate(
            angle: -.28,
            child: const ItemIconImage(
              url: '',
              presetKey: 'charging_cable',
              size: 44,
              tiled: true,
            ),
          ),
        ),
        Positioned(
          right: 6,
          top: 24,
          child: Transform.rotate(
            angle: .28,
            child: const ItemIconImage(
              url: '',
              presetKey: 'power_bank',
              size: 44,
              tiled: true,
            ),
          ),
        ),
        const Positioned(
          top: 10,
          left: 39.5,
          child: ItemIconImage(
            url: '',
            presetKey: 'headphones',
            size: 53,
            tiled: true,
          ),
        ),
        const Positioned(right: 2, bottom: 1, child: _Sparkle(12, _rose)),
      ],
    ),
  );
}
