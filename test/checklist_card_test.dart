import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/features/checklists/data/checklist.dart';
import 'package:picpac_fe/features/checklists/presentation/widgets/checklist_calendar.dart';
import 'package:picpac_fe/features/checklists/presentation/widgets/checklist_list_widgets.dart';
import 'package:picpac_fe/shared/widgets/listing_style.dart';

void main() {
  Future<void> showCard(
    WidgetTester tester, {
    String date = '2027-01-09',
    int checked = 0,
    int total = 0,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PicpacTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 364,
            child: ChecklistCard(
              checklist: Checklist(
                id: '676e93445ff1c46f788a3a00',
                name: '北海道滑雪',
                targetDate: date,
                items: [
                  for (var i = 0; i < total; i++)
                    ChecklistLineItem(
                      id: 'line$i',
                      referenceType: 'item',
                      status: i < checked ? 'checked' : 'unchecked',
                    ),
                ],
              ),
              onTap: () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('calendar keeps full date semantics and uses system type', (
    tester,
  ) async {
    await showCard(tester, checked: 12, total: 16);
    final month = tester.widget<Text>(find.text('1月')).style!;
    final day = tester.widget<Text>(find.text('09')).style!;
    for (final style in [month, day]) {
      expect(style.inherit, isFalse);
      expect(style.fontFamily, isNull);
    }
    expect(month.color, const Color(0xFFFEC7B4));
    expect(day.color, const Color(0xFFF7418F));
    expect(find.bySemanticsLabel(RegExp('2027年1月9日')), findsOneWidget);
    expect(find.text('已打包 12/16 件'), findsOneWidget);
    final ring = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(ring.value, .75);
    expect(ring.backgroundColor, const Color(0xFFC6F4E2));
    expect(ring.color, const Color(0xFF48B3AF));
  });

  testWidgets('calendar colors follow the ID across reorder and search', (
    tester,
  ) async {
    const peach = Color(0xFFFEC7B4);
    const rose = Color(0xFFF7418F);
    const teal = Color(0xFF48B3AF);
    const leaf = Color(0xFFA7E399);
    const colors = [(peach, rose), (leaf, teal), (rose, peach), (teal, leaf)];

    Future<void> showList(List<int> ids, {bool search = false}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChecklistList(
              hasFloatingButton: !search,
              checklists: [
                for (final id in ids)
                  Checklist(
                    id: '676e93445ff1c46f788a3a0$id',
                    name: '清单$id',
                    targetDate: search ? '2027-03-15' : '2027-01-09',
                  ),
              ],
              onRefresh: () async {},
              onTap: (_) {},
            ),
          ),
        ),
      );
      for (final id in ids) {
        final card = find.widgetWithText(ChecklistCard, '清单$id');
        Color? colorOf(String text) => tester
            .widget<Text>(find.descendant(of: card, matching: find.text(text)))
            .style!
            .color;
        expect((
          colorOf(search ? '3月' : '1月'),
          colorOf(search ? '15' : '09'),
        ), colors[id]);
      }
    }

    await showList([0, 1, 2, 3]);
    await showList([3, 2, 0, 1]);
    await showList([1, 3], search: true);
  });

  testWidgets('all packing states share item row metrics and ring alignment', (
    tester,
  ) async {
    for (final checked in [0, 1, 2]) {
      await showCard(tester, checked: checked, total: 2);
      final card = tester.getRect(find.byType(ChecklistCard));
      expect(card.size, const Size(364, 69));
      expect(
        tester.getRect(find.byType(ChecklistCalendar)),
        const Rect.fromLTWH(10, 9, 51, 51),
      );
      final title = find.text('北海道滑雪');
      final caption = find.text('已打包 $checked/2 件');
      expect(tester.widget<Text>(title).style, ListingStyle.title);
      expect(tester.widget<Text>(caption).style, ListingStyle.caption);
      expect(tester.getTopLeft(title).dx, 76);
      expect(tester.getTopLeft(caption).dy - tester.getBottomLeft(title).dy, 4);
      final ring = tester.getRect(find.byType(ChecklistProgressCircle));
      expect(ring.size, const Size.square(28));
      expect(ring.center.dy, card.center.dy);
      expect(card.right - ring.right, 14);
    }
  });

  testWidgets('only non-empty fully packed lists get a check', (tester) async {
    await showCard(tester, date: '2027-02-30');
    expect(find.text('待定'), findsOneWidget);
    expect(find.text('已打包 0/0 件'), findsOneWidget);
    expect(
      tester
          .widget<ChecklistProgressCircle>(find.byType(ChecklistProgressCircle))
          .progress,
      0,
    );
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    await showCard(tester, date: '2027-12-31', checked: 8, total: 8);
    expect(find.text('12月'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'large text fits a narrow search result and calendar stays tappable',
    (tester) async {
      const trip = Checklist(
        id: 'test',
        name: '周末去山里露营的长名称清单',
        targetDate: '2028-02-29',
      );
      Checklist? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SizedBox(
                width: 320,
                child: ChecklistList(
                  checklists: const [trip],
                  onRefresh: () async {},
                  onTap: (value) => selected = value,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('29'), findsOneWidget);
      await tester.tap(find.byType(ChecklistCalendar));
      expect(selected, same(trip));
    },
  );
}
