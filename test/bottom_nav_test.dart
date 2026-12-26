import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/shared/widgets/bottom_nav.dart';

void main() {
  testWidgets('switching tabs keeps only the selected icon in color', (
    tester,
  ) async {
    var current = BottomTab.pack;
    await tester.pumpWidget(
      MaterialApp(
        theme: PicpacTheme.light(),
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => BottomNav(
              currentTab: current,
              onTabSelected: (tab) => setState(() => current = tab),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const labels = ['清单', '套组', '物品', '我的'];
    for (final tab in [
      BottomTab.pack,
      BottomTab.item,
      BottomTab.me,
      BottomTab.checklist,
    ]) {
      await tester.tap(find.text(labels[tab.index]));
      await tester.pumpAndSettle();
      expect(current, tab);
      for (final entry in labels.indexed) {
        expect(
          tester.getSemantics(find.text(entry.$2)),
          containsSemantics(isSelected: entry.$1 == tab.index, isButton: true),
        );
      }

      final icons = tester.widgetList<SvgPicture>(find.byType(SvgPicture));
      expect(icons, hasLength(4));
      expect(icons.every((icon) => icon.colorFilter == null), isTrue);
      for (final (index, icon) in icons.indexed) {
        final loader = icon.bytesLoader as SvgAssetLoader;
        final mapper = loader.colorMapper;
        if (index == tab.index) {
          expect(mapper, isNull);
          continue;
        }
        expect(mapper, isNotNull);
        final shades = <Color>{};
        for (final fill in const [
          Color(0xFF48B3AF),
          Color(0xFFA7E399),
          Color(0xFFFEC7B4),
          Color(0xFFFC819E),
        ]) {
          final gray = mapper!.substitute(null, 'path', 'fill', fill);
          expect(gray.r, gray.g);
          expect(gray.g, gray.b);
          shades.add(gray);
        }
        expect(shades.length, greaterThan(1));
      }
    }
  });

  testWidgets('compact bottom bar keeps all labels visible with large text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2.5)),
          child: Center(
            child: SizedBox(
              width: 320,
              child: BottomNav(currentTab: BottomTab.item),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(BottomNav)), const Size(320, 64));
    for (final label in ['清单', '套组', '物品', '我的']) {
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
  });
}
