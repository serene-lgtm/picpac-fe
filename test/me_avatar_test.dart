import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/features/me/data/me.dart';
import 'package:picpac_fe/features/me/presentation/widgets/me_profile_widgets.dart';
import 'package:picpac_fe/shared/widgets/fullscreen_image.dart';

void main() {
  testWidgets(
    'empty avatar URL uses the bundled default without a network image',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MeAvatar(avatarUrl: '  ', size: 80)),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<AssetImage>());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('legacy avatar and its fullscreen preview both stay local', (
    tester,
  ) async {
    final profile = MeProfile.fromJson({
      'avatar_url': 'https://oss.example/users/default/avatar.png?Signature=a',
      'avatar_source_url': '/users/default/profile/avatar/source.jpg',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MeAvatar(
            avatarUrl: profile.avatarUrl,
            avatarSourceUrl: profile.avatarSourceUrl,
            size: 80,
          ),
        ),
      ),
    );
    const asset = AssetImage('assets/common/default_avatar.png');
    expect(tester.widget<Image>(find.byType(Image)).image, asset);
    await tester.tap(find.byType(MeAvatar));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).image, asset);
  });

  testWidgets('default thumbnail and preview ignore stale remote URLs', (
    tester,
  ) async {
    const asset = AssetImage('assets/common/default_avatar.png');
    for (final url in [
      '',
      'https://oss.example/users%2Fdefault%2Favatar.png?Signature=test',
      'https://oss.example/default_avatar.png',
      'https://oss.example/default.png',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MeAvatar(
              avatarUrl: url,
              avatarSourceUrl: 'https://oss.example/stale-source.jpg',
              size: 80,
            ),
          ),
        ),
      );
      expect(tester.widget<Image>(find.byType(Image)).image, asset);
      expect(
        tester.widget<ImagePreview>(find.byType(ImagePreview)).sourceUrl,
        isEmpty,
      );
      await tester.tap(find.byType(MeAvatar));
      await tester.pumpAndSettle();
      expect(tester.widget<Image>(find.byType(Image)).image, asset);
      await tester.tap(find.byTooltip('关闭原图'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('failed remote avatar falls back to the bundled default', (
    tester,
  ) async {
    // Widget tests return HTTP 400 for network images.
    const display =
        'https://oss.example/users/user_1/profile/avatar/display.jpg';
    const source = 'https://oss.example/users/user_1/profile/avatar/source.png';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MeAvatar(avatarUrl: display, avatarSourceUrl: source, size: 80),
        ),
      ),
    );
    expect(
      tester.widget<ImagePreview>(find.byType(ImagePreview)).sourceUrl,
      source,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Image && w.image == const NetworkImage(display),
      ),
      findsOneWidget,
    );
    // The first frame shows the local avatar while the network request is pending.
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is AssetImage,
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/common/default_avatar.png',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
