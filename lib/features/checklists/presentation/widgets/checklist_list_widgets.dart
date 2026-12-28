import 'package:flutter/material.dart';

import '../../../../app/typography.dart';
import '../../../../shared/widgets/listing_card.dart';
import '../../../../shared/widgets/listing_style.dart';
import '../../../../shared/widgets/module_empty_state.dart';
import '../../../../shared/widgets/module_floating_add_button.dart';
import '../../data/checklist.dart';
import 'checklist_calendar.dart';
import 'checklist_theme.dart';

class ChecklistEmptyState extends StatelessWidget {
  const ChecklistEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const ModuleEmptyState(
      message: '是时候罗列一些清单咯',
      semanticLabel: '空清单插画',
    );
  }
}

class ChecklistList extends StatelessWidget {
  const ChecklistList({
    super.key,
    required this.checklists,
    required this.onRefresh,
    required this.onTap,
    this.hasFloatingButton = false,
    this.topPadding = 20,
    this.spacing = ListingCard.spacing,
  });

  final List<Checklist> checklists;
  final Future<void> Function() onRefresh;
  final ValueChanged<Checklist> onTap;
  final bool hasFloatingButton;
  final double topPadding;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom:
            MediaQuery.paddingOf(context).bottom +
            (hasFloatingButton ? moduleFloatingButtonBottom : 0),
      ),
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            ListingStyle.inset,
            topPadding,
            ListingStyle.inset,
            hasFloatingButton ? moduleFloatingButtonClearance : 20,
          ),
          itemCount: checklists.length,
          separatorBuilder: (_, _) => SizedBox(height: spacing),
          itemBuilder: (context, index) {
            final checklist = checklists[index];
            return ChecklistCard(
              checklist: checklist,
              onTap: () => onTap(checklist),
            );
          },
        ),
      ),
    );
  }
}

class ChecklistCard extends StatelessWidget {
  const ChecklistCard({
    super.key,
    required this.checklist,
    required this.onTap,
  });

  final Checklist checklist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = checklist.items.length;
    final checked = checklist.items.where((item) => item.checked).length;
    final progress = total == 0 ? 0.0 : checked / total;
    return ListingCard(
      surface: Colors.white,
      onTap: onTap,
      leading: ChecklistCalendar(
        checklistId: checklist.id,
        targetDate: checklist.targetDate,
      ),
      title: checklist.name,
      caption: '已打包 $checked/$total 件',
      trailing: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(right: _ringInset),
          child: ChecklistProgressCircle(progress: progress, size: 28),
        ),
      ),
    );
  }
}

// Shift all rings together while leaving the completion stars in place.
const _ringInset = 4.0;

class ChecklistProgressCircle extends StatelessWidget {
  const ChecklistProgressCircle({
    super.key,
    required this.progress,
    this.size = 56,
  });

  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final value = progress.clamp(0.0, 1.0);
    final teal = checklistGradientColors.first;
    // Keep the 28 × 25 star pair centered just above the circle's top-right corner.
    final starUnit = size / 32;
    return SizedBox.square(
      dimension: size,
      child: value == 1
          ? Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: teal,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: size * .68,
                  ),
                ),
                Positioned(
                  top: -13 * starUnit,
                  right: -8 * starUnit - _ringInset,
                  width: 28 * starUnit,
                  height: 25 * starUnit,
                  child: const CustomPaint(painter: _CompletionStars()),
                ),
              ],
            )
          : CircularProgressIndicator(
              value: value,
              strokeWidth: size / 7,
              strokeAlign: CircularProgressIndicator.strokeAlignInside,
              backgroundColor: const Color(0xFFC6F4E2),
              color: teal,
              strokeCap: StrokeCap.round,
            ),
    );
  }
}

class _CompletionStars extends CustomPainter {
  const _CompletionStars();

  @override
  void paint(Canvas canvas, Size size) {
    final star = Path()
      ..moveTo(0, -7)
      ..quadraticBezierTo(1, -1, 7, 0)
      ..quadraticBezierTo(1, 1, 0, 7)
      ..quadraticBezierTo(-1, 1, -7, 0)
      ..quadraticBezierTo(-1, -1, 0, -7)
      ..close();
    canvas.scale(size.width / 28);
    canvas.drawPath(
      star.shift(const Offset(8, 7)),
      Paint()..color = checklistGradientColors.last,
    );
    canvas.drawPath(
      star.shift(const Offset(21, 18)),
      Paint()..color = checklistPeach,
    );
  }

  @override
  bool shouldRepaint(_CompletionStars oldDelegate) => false;
}

class ChecklistErrorView extends StatelessWidget {
  const ChecklistErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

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
