import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:picpac_fe/shared/widgets/keyboard_dismiss_region.dart';

void main() {
  Future<void> pumpForm(WidgetTester tester, {VoidCallback? onBlankTap}) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => KeyboardDismissRegion(child: child!),
        home: Scaffold(
          body: ListView(
            children: [
              TextField(
                key: ValueKey('first'),
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  suffixIcon: IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.visibility),
                  ),
                ),
              ),
              const TextField(
                key: ValueKey('second'),
                textInputAction: TextInputAction.search,
              ),
              GestureDetector(
                key: const ValueKey('blank'),
                behavior: HitTestBehavior.opaque,
                onTap: onBlankTap ?? () {},
                child: const SizedBox(height: 200),
              ),
              const SizedBox(height: 1200),
            ],
          ),
        ),
      ),
    );
  }

  final first = find.byKey(const ValueKey('first'));
  final second = find.byKey(const ValueKey('second'));
  final blank = find.byKey(const ValueKey('blank'));
  List<String> methods(WidgetTester tester) =>
      tester.testTextInput.log.map((call) => call.method).toList();

  testWidgets(
    'touch on a handled blank dismisses without swallowing its tap',
    (tester) async {
      var taps = 0;
      await pumpForm(tester, onBlankTap: () => taps++);
      await tester.enterText(first, '旅行充电器');
      await tester.tap(blank, kind: PointerDeviceKind.touch);
      await tester.pump();
      expect(taps, 1);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('旅行充电器'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'keyboard metrics during editor removal do not query inactive ancestors',
    (tester) async {
      final closing = ValueNotifier(false);
      addTearDown(closing.dispose);
      late final WidgetsBindingObserver region;
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => KeyboardDismissRegion(child: child!),
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: closing,
              builder: (context, leaving, _) {
                if (!leaving) return const TextField();
                return Builder(
                  builder: (context) {
                    // The field has deactivated, but focus detaches at disposal.
                    region.didChangeMetrics();
                    return const SizedBox.shrink();
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.showKeyboard(find.byType(TextField));
      await tester.pumpAndSettle();
      region =
          tester.state(find.byType(KeyboardDismissRegion))
              as WidgetsBindingObserver;
      closing.value = true;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'native connection close clears the orphaned iOS client',
    (tester) async {
      await pumpForm(tester);
      await tester.enterText(first, '保留内容');
      tester.testTextInput.log.clear();
      tester.testTextInput.closeConnection();
      await tester.pump();
      expect(
        methods(tester),
        containsAllInOrder(['TextInput.clearClient', 'TextInput.hide']),
      );
      expect(find.text('保留内容'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'switching fields keeps the new input connection open',
    (tester) async {
      await pumpForm(tester);
      await tester.enterText(first, 'first');
      tester.testTextInput.log.clear();
      await tester.tap(second);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(methods(tester), isNot(contains('TextInput.hide')));
      await tester.enterText(second, 'second');
      expect(find.text('first'), findsOneWidget);
      expect(find.text('second'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'a drag outside the field is not a blank tap',
    (tester) async {
      await pumpForm(tester);
      await tester.showKeyboard(first);
      await tester.drag(blank, const Offset(0, -80));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'field suffix controls do not dismiss the keyboard',
    (tester) async {
      await pumpForm(tester);
      await tester.showKeyboard(first);
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'pending iOS cleanup does not close a newly focused field',
    (tester) async {
      await pumpForm(tester);
      await tester.showKeyboard(first);
      tester.testTextInput.closeConnection();
      await tester.idle();
      final next = tester.widget<EditableText>(
        find.descendant(of: second, matching: find.byType(EditableText)),
      );
      next.focusNode.requestFocus();
      await tester.idle();
      tester.testTextInput.log.clear();
      await tester.pump();
      expect(next.focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(methods(tester), isNot(contains('TextInput.clearClient')));
      expect(methods(tester), isNot(contains('TextInput.hide')));
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'resume and orphaned keyboard metrics reconcile native state',
    (tester) async {
      await pumpForm(tester);
      await tester.showKeyboard(first);
      tester.testTextInput.closeConnection();
      await tester.pump();
      tester.testTextInput.log.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(
        methods(tester),
        containsAllInOrder(['TextInput.clearClient', 'TextInput.hide']),
      );
      tester.testTextInput.log.clear();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      expect(
        methods(tester),
        containsAllInOrder(['TextInput.clearClient', 'TextInput.hide']),
      );
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'resume preserves an active editor',
    (tester) async {
      await pumpForm(tester);
      await tester.showKeyboard(first);
      tester.testTextInput.log.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(methods(tester), isNot(contains('TextInput.hide')));
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'outside taps preserve composing text',
    (tester) async {
      await pumpForm(tester);
      await tester.showKeyboard(first);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '旅行',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tester.tap(blank);
      await tester.pump();
      final editor = tester.widget<EditableText>(
        find.descendant(of: first, matching: find.byType(EditableText)),
      );
      expect(editor.controller.text, '旅行');
      expect(editor.controller.value.composing, TextRange.empty);
      expect(tester.testTextInput.isVisible, isFalse);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'Android native close does not use the iOS workaround',
    (tester) async {
      await pumpForm(tester);
      await tester.showKeyboard(first);
      tester.testTextInput.log.clear();
      tester.testTextInput.closeConnection();
      await tester.pump();
      expect(methods(tester), isNot(contains('TextInput.clearClient')));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  for (final action in [TextInputAction.done, TextInputAction.search]) {
    testWidgets(
      '$action finishes composing and closes the native input',
      (tester) async {
        await pumpForm(tester);
        await tester.showKeyboard(
          action == TextInputAction.done ? first : second,
        );
        tester.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: '旅行',
            selection: TextSelection.collapsed(offset: 2),
            composing: TextRange(start: 0, end: 2),
          ),
        );
        tester.testTextInput.log.clear();
        await tester.testTextInput.receiveAction(action);
        await tester.pump();
        expect(tester.testTextInput.isVisible, isFalse);
        expect(find.text('旅行'), findsOneWidget);
        expect(
          methods(tester),
          containsAllInOrder(['TextInput.clearClient', 'TextInput.hide']),
        );
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );
  }
}
