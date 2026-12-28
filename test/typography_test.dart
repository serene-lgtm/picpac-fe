import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/app/theme.dart';
import 'package:picpac_fe/app/typography.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/presentation/widgets/ai_bulk_add_item_sheet.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_shared_widgets.dart';
import 'package:picpac_fe/features/me/data/me.dart';
import 'package:picpac_fe/features/me/presentation/widgets/me_dashboard_widgets.dart';
import 'package:picpac_fe/shared/widgets/listing_style.dart';
import 'package:picpac_fe/shared/widgets/module_top_bar.dart';

void main() {
  testWidgets(
    'all nine roles inherit platform fonts and preserve the shared type scale',
    (tester) async {
      final platform = ThemeData().textTheme.bodyMedium!;
      for (final role in [
        PicpacTypography.display,
        PicpacTypography.pageTitle,
        PicpacTypography.contentTitle,
        PicpacTypography.listTitle,
        PicpacTypography.body,
        PicpacTypography.action,
        PicpacTypography.label,
        PicpacTypography.caption,
        PicpacTypography.navigation,
      ]) {
        expect(role.fontFamily, isNull);
        expect(role.fontFamilyFallback, isNull);
        expect(role.fontVariations, isNull);
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: PicpacTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                const ModuleTopBar(title: '选择物品'),
                Text('相机 X2', style: ListingStyle.title),
                Text('电子设备', style: ListingStyle.caption),
                const TextField(),
              ],
            ),
          ),
        ),
      );

      TextStyle effective(String text) => tester
          .widget<RichText>(
            find.descendant(
              of: find.text(text),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      final input = tester.widget<EditableText>(find.byType(EditableText));
      for (final (actual, role) in [
        (effective('选择物品'), PicpacTypography.pageTitle),
        (effective('相机 X2'), PicpacTypography.listTitle),
        (effective('电子设备'), PicpacTypography.caption),
        (input.style, PicpacTypography.body),
      ]) {
        expect(actual.fontFamily, platform.fontFamily);
        expect(actual.fontFamilyFallback, platform.fontFamilyFallback);
        expect(actual.fontVariations, platform.fontVariations);
        expect(actual.fontSize, role.fontSize);
        expect(actual.height, role.height);
        expect(actual.fontWeight, role.fontWeight);
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  test('selection adds emphasis without changing line geometry', () {
    for (final (normal, selected) in [
      (PicpacTypography.label, PicpacTypography.selectedLabel),
      (PicpacTypography.navigation, PicpacTypography.selectedNavigation),
    ]) {
      expect(selected.fontSize, normal.fontSize);
      expect(selected.height, normal.height);
      expect(selected.fontWeight!.value, greaterThan(normal.fontWeight!.value));
    }
  });

  testWidgets(
    'picker, add options and profile fit a narrow screen with large type',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      const item = Item(id: '1', name: '旅行充电器 USB-C', categoryName: '电子设备');
      await tester.pumpWidget(
        MaterialApp(
          theme: PicpacTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.6),
            ),
            child: Scaffold(
              body: ListView(
                children: [
                  AppItemTile(title: item.name, item: item),
                  AddItemMethodSheet(onManual: () {}, onAiBulk: () {}),
                  MeDashboardHeader(
                    user: const MeUser(
                      id: '1',
                      profile: MeProfile(username: '每周都去旅行的人'),
                    ),
                    onProfileTap: () {},
                    onSettingsTap: () {},
                  ),
                  const MeStatsCard(
                    itemCount: 1024,
                    packCount: 22,
                    checklistCount: 6,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getBottomLeft(find.text(item.categoryName)).dy,
        lessThanOrEqualTo(tester.getBottomLeft(find.byType(AppItemTile)).dy),
      );
      expect(
        tester.widget<Text>(find.text(item.name)).style,
        ListingStyle.title,
      );
      expect(
        tester.widget<Text>(find.text('添加物品')).style,
        PicpacTypography.contentTitle,
      );
      await tester.scrollUntilVisible(
        find.text('1024'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('每周都去旅行的人'), findsOneWidget);
      expect(find.text('1024'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
