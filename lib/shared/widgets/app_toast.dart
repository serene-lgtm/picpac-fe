import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/typography.dart';

/// Shows one transient message above the app's routes and sheets.
class AppToast extends StatefulWidget {
  const AppToast._(this.message, this.success, this.onDismiss);

  static const duration = Duration(seconds: 2);
  static const _background = Color(0xCC000000);
  static final _active = Expando<OverlayEntry>();

  final String message;
  final bool success;
  final VoidCallback onDismiss;

  /// Returns a callback that dismisses only this message, if still visible.
  static VoidCallback show(
    BuildContext context,
    String message, {
    bool success = false,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final previous = _active[overlay];
    if (previous != null) {
      previous.remove();
      previous.dispose();
    }

    late final OverlayEntry entry;
    void dismiss() {
      if (!overlay.mounted || _active[overlay] != entry) return;
      _active[overlay] = null;
      entry.remove();
      entry.dispose();
    }

    entry = OverlayEntry(
      maintainState: true,
      builder: (_) => AppToast._(message, success, dismiss),
    );
    _active[overlay] = entry;
    overlay.insert(entry);
    return dismiss;
  }

  @override
  State<AppToast> createState() => _AppToastState();
}

class _AppToastState extends State<AppToast> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(AppToast.duration, widget.onDismiss);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foreground = widget.success ? const Color(0xFF36C4C3) : Colors.white;
    return IgnorePointer(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Semantics(
            liveRegion: true,
            child: Container(
              width: 320,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppToast._background,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.success) ...[
                    Icon(Icons.check_rounded, color: foreground, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: PicpacTypography.caption.copyWith(
                        inherit: false,
                        fontFamily: Theme.of(
                          context,
                        ).textTheme.bodySmall?.fontFamily,
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
