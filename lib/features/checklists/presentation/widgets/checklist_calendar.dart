import 'package:flutter/material.dart';

import 'checklist_theme.dart';

// The order is part of the ID-to-color mapping, including in search results.
const _palettes = [
  (paper: checklistPeach, ink: checklistRose, grid: checklistPink),
  (paper: checklistTeal, ink: checklistLeaf, grid: checklistLeaf),
  (paper: checklistRose, ink: checklistPeach, grid: checklistPink),
  (paper: checklistLeaf, ink: checklistTeal, grid: checklistTeal),
];

int _paletteIndex(String id) {
  // String.hashCode isn't guaranteed to stay the same across app launches.
  var hash = 0;
  for (final unit in id.codeUnits) {
    hash = (hash * 31 + unit) & 0xffffffff;
  }
  return (hash ^ (hash >>> 16)) % _palettes.length;
}

class ChecklistCalendar extends StatelessWidget {
  const ChecklistCalendar({
    super.key,
    required this.checklistId,
    required this.targetDate,
  });

  final String checklistId;
  final String targetDate;

  @override
  Widget build(BuildContext context) {
    final palette = _palettes[_paletteIndex(checklistId)];
    final parsed = DateTime.tryParse(targetDate);
    // DateTime.tryParse normalizes out-of-range days into the following month.
    final date = parsed != null && checklistApiDate(parsed) == targetDate
        ? parsed
        : null;
    final calendar = SizedBox(
      width: 73,
      height: 84,
      child: Stack(
        children: [
          Positioned.fill(
            top: 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ColoredBox(
                color: palette.paper,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 27,
                      color: palette.ink,
                      padding: const EdgeInsets.only(top: 3),
                      child: _CalendarText(
                        date == null ? '待定' : '${date.month}月',
                        color: palette.paper,
                        month: true,
                      ),
                    ),
                    Expanded(
                      child: date == null
                          ? _CalendarText('–', color: palette.ink)
                          : Transform.translate(
                              offset: const Offset(0, 2),
                              child: _CalendarText(
                                date.day.toString().padLeft(2, '0'),
                                color: palette.ink,
                              ),
                            ),
                    ),
                    CustomPaint(
                      size: const Size.fromHeight(13),
                      painter: _CalendarGrid(palette.grid),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final left in [15.0, 48.0])
            Positioned(
              top: 0,
              left: left,
              child: SizedBox(
                width: 10,
                height: 16,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: palette.paper,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      label: date == null ? '日期未定' : checklistDisplayDate(targetDate),
      excludeSemantics: true,
      child: FittedBox(child: calendar),
    );
  }
}

class _CalendarText extends StatelessWidget {
  const _CalendarText(this.text, {required this.color, this.month = false});

  final String text;
  final Color color;
  final bool month;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          // Use the platform's default sans serif for both lines of the icon.
          inherit: false,
          color: color,
          fontSize: month ? 16 : 34,
          fontWeight: month ? FontWeight.w800 : FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

class _CalendarGrid extends CustomPainter {
  const _CalendarGrid(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const columns = 8;
    final paint = Paint()..isAntiAlias = false;
    final width = size.width / columns;
    final height = size.height / 2;
    for (var column = 0; column < columns; column++) {
      final strength = .035 + .965 * column / (columns - 1);
      for (var row = 0; row < 2; row++) {
        paint.color = color.withValues(alpha: strength * (row == 0 ? .48 : 1));
        canvas.drawRect(
          Rect.fromLTWH(column * width, row * height, width, height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CalendarGrid oldDelegate) => color != oldDelegate.color;
}
