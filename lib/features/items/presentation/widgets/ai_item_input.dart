part of 'ai_bulk_add_item_sheet.dart';

class _AiItemInput extends StatelessWidget {
  const _AiItemInput({
    required this.controller,
    required this.error,
    required this.onChanged,
    required this.onAnalyze,
  });
  final TextEditingController controller;
  final String? error;
  final VoidCallback onChanged;
  final VoidCallback onAnalyze;

  static const _maxLength = 200;
  static const _examples = {
    '西藏旅行': '帮我添加去西藏旅行需要的东西',
    '常用药': '帮我添加一些常用药',
    '露营用品': '周末露营过夜，已有帐篷和睡袋，还需要带什么？',
    '办公必备': '笔记本电脑、鼠标、充电器、工牌、降噪耳机',
  };

  @override
  Widget build(BuildContext context) {
    final text = controller.text;
    final count = text.characters.length;
    final full = count == _maxLength;
    return _ItemBottomPanel(
      footer: _ActionFooter(
        label: '开始解析',
        onPressed: text.trim().isEmpty ? null : onAnalyze,
        analyze: true,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandleHeader(
            title: 'AI 批量添加',
            leading: SizedBox(
              width: 26,
              height: 22,
              child: Stack(
                children: [
                  Positioned(left: 0, top: 0, child: _Sparkle(17, _teal)),
                  Positioned(right: 0, bottom: 0, child: _Sparkle(11, _rose)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              error ?? '列出物品，或描述场景让 AI 推荐',
              style: error == null
                  ? PicpacTypography.body
                  : PicpacTypography.caption.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              color: _teal.withValues(alpha: .05),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _teal),
            ),
            child: TextField(
              controller: controller,
              style: PicpacTypography.body,
              cursorColor: _teal,
              minLines: 3,
              maxLines: 3,
              maxLength: _maxLength,
              textInputAction: TextInputAction.newline,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              onChanged: (_) => onChanged(),
              decoration: InputDecoration(
                hintText: '例如：去海边游泳要带什么？已有泳镜，只推荐 5 件。',
                hintStyle: PicpacTypography.hint,
                hintMaxLines: 3,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                counterText: '$count/$_maxLength${full ? ' · 已达字数上限' : ''}',
                counterStyle: full
                    ? PicpacTypography.caption.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      )
                    : PicpacTypography.caption,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
            child: Text('快捷示例', style: PicpacTypography.caption),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final example in _examples.entries)
                _ExampleChip(
                  label: example.key,
                  selected: text == example.value,
                  onTap: () {
                    controller.value = TextEditingValue(
                      text: example.value,
                      selection: TextSelection.collapsed(
                        offset: example.value.length,
                      ),
                    );
                    onChanged();
                  },
                ),
            ],
          ),
          const SizedBox(height: 27),
        ],
      ),
    );
  }
}

class _ExampleChip extends StatelessWidget {
  const _ExampleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? _teal : _teal.withValues(alpha: .115),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: PicpacTypography.tab(
              selected,
              inactiveColor: PicpacTypography.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

class _AnalyzingPanel extends StatefulWidget {
  const _AnalyzingPanel(this.prompt);
  final String prompt;

  @override
  State<_AnalyzingPanel> createState() => _AnalyzingPanelState();
}

class _AnalyzingPanelState extends State<_AnalyzingPanel>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  double _dotScale(int index) {
    final phase = (_animation.value * 3 - index) % 3;
    if (phase > 1) return 1;
    return 1 + .3 * (1 - (2 * phase - 1).abs());
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ItemBottomPanel(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Handle(),
        const SizedBox(height: 21),
        SvgPicture.asset(
          'assets/common/add_item_processing.svg',
          height: 100,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 15),
        Text('AI 正在解析', style: PicpacTypography.contentTitle),
        const SizedBox(height: 12),
        Text(
          widget.prompt,
          style: PicpacTypography.caption,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 19),
        AnimatedBuilder(
          animation: _animation,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final (i, color) in const [_teal, _green, _coral].indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Transform.scale(
                    scale: _dotScale(i),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                      child: const SizedBox.square(dimension: 8),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
    ),
  );
}
