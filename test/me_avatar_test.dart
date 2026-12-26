import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/features/me/data/me.dart';
import 'package:picpac_fe/features/me/presentation/widgets/me_profile_widgets.dart';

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

  testWidgets('failed remote avatar falls back to the bundled default', (
    tester,
  ) async {
    // Widget tests return HTTP 400 for network images.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MeAvatar(avatarUrl: 'https://example.com/avatar.png', size: 80),
        ),
      ),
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
