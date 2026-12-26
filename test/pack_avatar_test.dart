import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/features/items/data/item.dart';
import 'package:picpac_fe/features/items/presentation/widgets/item_icon_image.dart';
import 'package:picpac_fe/features/packs/presentation/widgets/pack_avatar.dart';

void main() {
  const none = Item(id: '0', name: '旅行小样');
  const signed = Item(
    id: '1',
    name: '备用物品',
    coverImageUrl: 'https://oss.example/items/default/cover.webp?Signature=a',
  );
  const legacy = Item(
    id: '2',
    name: '旧物品',
    coverImageUrl: '/items/default/cover.jpg?Signature=b',
  );
  const phone = 'https://oss.example/item_icons/electronics/phone.webp';
  const camera = 'https://oss.example/item_icons/electronics/camera.webp';
  const first = Item(id: '3', name: '手机', iconUrl: phone);
  const second = Item(id: '4', name: '备用机', iconUrl: phone);
  const fifth = Item(id: '5', name: '相机', iconUrl: camera);
  final icons = find.byType(ItemIconImage);
  final cover = find.byType(PackAvatar);

  Future<void> render(WidgetTester tester, List<Item?> items) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: PackAvatar(items: items)),
      ),
    );
    expect(tester.getSize(cover), const Size.square(72));
  }

  testWidgets('empty and all-default packs have distinct covers', (
    tester,
  ) async {
    await render(tester, []);
    expect(
      find.image(const AssetImage('assets/preset_avatars/pack/open_box.webp')),
      findsOneWidget,
    );
    await render(tester, [signed, legacy, none]);
    final fallback = tester.widget<DefaultItemCover>(
      find.byType(DefaultItemCover),
    );
    expect(fallback.backgroundColor, Colors.transparent);
    expect(
      find.image(const AssetImage(DefaultItemCover.asset)),
      findsOneWidget,
    );
    expect(tester.getSize(icons), const Size.square(40));
    expect(tester.getCenter(icons), tester.getCenter(cover));
  });

  testWidgets('first four only, keep first default and repeated preset icons', (
    tester,
  ) async {
    await render(tester, [first, signed, second, none, fifth]);
    await tester.pumpAndSettle();
    expect(tester.widgetList<ItemIconImage>(icons).map((icon) => icon.url), [
      phone,
      '',
      phone,
    ]);
    final center = tester.getCenter(cover);
    expect(tester.getCenter(icons.at(0)), center + const Offset(0, -16));
    expect(tester.getCenter(icons.at(1)), center + const Offset(-16, 16));
    expect(tester.getCenter(icons.at(2)), center + const Offset(16, 16));

    await render(tester, [none, signed, legacy, first, fifth]);
    expect(tester.getCenter(icons.at(0)), center + const Offset(-16, 0));
    expect(tester.getCenter(icons.at(1)), center + const Offset(16, 0));
    expect(tester.widget<ItemIconImage>(icons.last).url, phone);
  });

  testWidgets(
    'missing IDs never promote item five, additions follow saved order',
    (tester) async {
      await render(tester, [first, null, second, legacy, fifth]);
      expect(icons, findsNWidgets(3));
      await render(tester, [fifth, first, second, legacy]);
      expect(tester.widgetList<ItemIconImage>(icons).map((icon) => icon.url), [
        camera,
        phone,
        phone,
        '',
      ]);
      final center = tester.getCenter(cover);
      expect(tester.getCenter(icons.first), center + const Offset(-16, -16));
      expect(tester.getCenter(icons.last), center + const Offset(16, 16));
      expect(tester.getSize(icons.first), const Size.square(32));
    },
  );

  testWidgets('repeated photos stay separate and fall back in place', (
    tester,
  ) async {
    const photo = 'https://oss.example/user/first.jpg';
    const photos = [ItemPhoto(id: 'p', displayImageUrl: photo)];
    await render(tester, [
      const Item(id: 'a', name: 'A', photos: photos, iconUrl: camera),
      const Item(id: 'b', name: 'B', photos: photos),
      signed,
      first,
      fifth,
    ]);
    final images = tester.widgetList<Image>(find.byType(Image)).where((image) {
      final provider = image.image;
      return provider is ResizeImage &&
          provider.imageProvider == const NetworkImage(photo);
    });
    expect(images, hasLength(2));
    expect(images.first.fit, BoxFit.cover);
    // Widget tests return HTTP errors. The same four slots must remain.
    await tester.pumpAndSettle();
    expect(tester.widgetList<ItemIconImage>(icons).map((icon) => icon.url), [
      camera,
      '',
      '',
      phone,
    ]);
    expect(find.byType(DefaultItemCover), findsNWidgets(2));
  });
}
