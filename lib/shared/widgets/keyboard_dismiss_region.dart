import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ios_number_keyboard_bar.dart';

/// Coordinates outside taps and iOS input teardown above the Navigator.
class KeyboardDismissRegion extends StatefulWidget {
  const KeyboardDismissRegion({super.key, required this.child});

  final Widget child;

  @override
  State<KeyboardDismissRegion> createState() => _KeyboardDismissRegionState();
}

class _KeyboardDismissRegionState extends State<KeyboardDismissRegion>
    with WidgetsBindingObserver {
  final Map<int, Offset> _outsideDownPositions = {};
  EditableTextState? _editor;
  bool _nativeCleanupScheduled = false;

  EditableTextState? get _focusedEditor {
    final editor = _editor;
    if (editor == null || !editor.mounted) return null;
    return editor.widget.focusNode.hasPrimaryFocus ? editor : null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_handleFocusChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_handleFocusChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleFocusChanged() {
    // Focus notifications run outside build. Keyboard metrics and rebuilds can
    // arrive after a field deactivates but before its focus node detaches.
    final previous = _editor;
    final target = FocusManager.instance.primaryFocus?.context;
    _editor = target != null && target.mounted
        ? target.findAncestorStateOfType<EditableTextState>()
        : null;
    if (previous != null && _editor == null) _scheduleNativeCleanup();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _focusedEditor == null) {
      _scheduleNativeCleanup();
    }
  }

  @override
  void didChangeMetrics() {
    // UIKit can re-present a stale responder after resume, even though Flutter
    // has already lost focus. Reconcile only after this frame's focus updates.
    if (_focusedEditor == null &&
        WidgetsBinding.instance.platformDispatcher.views.any(
          (view) => view.viewInsets.bottom > 0,
        )) {
      _scheduleNativeCleanup();
    }
  }

  void _scheduleNativeCleanup() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    if (_nativeCleanupScheduled) return;
    _nativeCleanupScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _nativeCleanupScheduled = false;
      // Let Flutter finish composing, dispatch onSubmitted and transfer focus
      // first. A delayed hide must never close a newly focused field.
      if (!mounted || _focusedEditor != null) return;

      // Flutter 3.35 drops its connection on a native onConnectionClosed but
      // does not clear the engine's client. Later unfocus() is then a no-op.
      // Send both messages in order, without an await between them (which could
      // race a new TextInput.setClient). No UIKit/private API or SDK patch.
      // https://github.com/flutter/flutter/issues/189263
      unawaited(
        SystemChannels.textInput.invokeMethod<void>('TextInput.clearClient'),
      );
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Object? _onOutsideDown(EditableTextTapOutsideIntent intent) {
    _outsideDownPositions[intent.pointerDownEvent.pointer] =
        intent.pointerDownEvent.position;
    return null;
  }

  Object? _onOutsideUp(EditableTextTapUpOutsideIntent intent) {
    final event = intent.pointerUpEvent;
    final down = _outsideDownPositions.remove(event.pointer);
    if (down == null || (event.position - down).distance > kTouchSlop) {
      return null;
    }
    if (!intent.focusNode.hasFocus) return null;
    // Keep the text, but finish the composing range before closing the IME.
    _focusedEditor?.widget.controller.clearComposing();
    intent.focusNode.unfocus();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      // Observe movement only; do not steal the gesture or unfocus on down.
      onPointerMove: (event) {
        final down = _outsideDownPositions[event.pointer];
        if (down != null && (event.position - down).distance > kTouchSlop) {
          _outsideDownPositions.remove(event.pointer);
        }
      },
      onPointerCancel: (event) => _outsideDownPositions.remove(event.pointer),
      onPointerUp: (event) {
        // TapRegionSurface dispatches outside-up after this Listener.
        scheduleMicrotask(() => _outsideDownPositions.remove(event.pointer));
      },
      child: Actions(
        actions: {
          // TextFieldTapRegion excludes other fields and their suffix controls.
          // Unlike a parent GestureDetector this also works when a sheet or a
          // button wins the tap, and applies to touch as well as mouse input.
          EditableTextTapOutsideIntent:
              CallbackAction<EditableTextTapOutsideIntent>(
                onInvoke: _onOutsideDown,
              ),
          EditableTextTapUpOutsideIntent:
              CallbackAction<EditableTextTapUpOutsideIntent>(
                onInvoke: _onOutsideUp,
              ),
        },
        child: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
            ? ListenableBuilder(
                listenable: FocusManager.instance,
                builder: (context, child) =>
                    IosNumberKeyboardBar(editor: _focusedEditor, child: child!),
                child: widget.child,
              )
            : widget.child,
      ),
    );
  }
}
