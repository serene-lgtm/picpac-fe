import 'package:flutter/material.dart';

/// Dismisses the keyboard on unhandled taps, including inside modal routes.
class KeyboardDismissRegion extends StatelessWidget {
  const KeyboardDismissRegion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
