import 'package:flutter/material.dart';

import 'checklist_theme.dart';

class ChecklistCalendar extends StatelessWidget {
  const ChecklistCalendar({
    super.key,
    required this.targetDate,
    this.compact = false,
  });

  final String targetDate;
  final bool compact;

  @override
  Widget build(BuildContext context) {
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
                color: checklistPeach,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 27,
                      color: checklistRose,
                      padding: const EdgeInsets.only(top: 3),
                      child: _CalendarText(
                        date == null ? '待定' : '${date.month}月',
                        month: true,
                      ),
                    ),
                    Expanded(
                      child: date == null
                          ? const _CalendarText('–')
                          : Transform.translate(
                              offset: const Offset(0, 2),
                              child: _CalendarText(
                                date.day.toString().padLeft(2, '0'),
                              ),
                            ),
                    ),
                    const CustomPaint(
                      size: Size.fromHeight(13),
                      painter: _CalendarGrid(),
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
              child: const SizedBox(
                width: 10,
                height: 16,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: StadiumBorder(),
                    color: checklistPeach,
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
      child: Transform.scale(
        scale: .9,
        child: compact
            ? SizedBox(width: 58, child: FittedBox(child: calendar))
            : calendar,
      ),
    );
  }
}

class _CalendarText extends StatelessWidget {
  const _CalendarText(this.text, {this.month = false});

  final String text;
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
          color: month ? checklistPeach : checklistRose,
          fontSize: month ? 16 : 34,
          fontWeight: month ? FontWeight.w800 : FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

class _CalendarGrid extends CustomPainter {
  const _CalendarGrid();

  @override
  void paint(Canvas canvas, Size size) {
    const columns = 8;
    final paint = Paint()..isAntiAlias = false;
    final width = size.width / columns;
    final height = size.height / 2;
    for (var column = 0; column < columns; column++) {
      final strength = .035 + .965 * column / (columns - 1);
      for (var row = 0; row < 2; row++) {
        paint.color = checklistPink.withValues(
          alpha: strength * (row == 0 ? .48 : 1),
        );
        canvas.drawRect(
          Rect.fromLTWH(column * width, row * height, width, height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CalendarGrid oldDelegate) => false;
}
