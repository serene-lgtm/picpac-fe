import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/typography.dart';

Future<bool?> showDeleteConfirmation({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  String? message,
  String cancelLabel = '取消',
  bool waitForDismissal = false,
}) async {
  ModalRoute<bool>? dialog;
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.38),
    builder: (context) {
      if (waitForDismissal) dialog = ModalRoute.of<bool>(context);
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 54),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 34, 28, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/common/trash.svg',
                width: 126,
                height: 126,
                semanticsLabel: confirmLabel,
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: PicpacTypography.contentTitle,
              ),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: PicpacTypography.body,
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: 158,
                height: 50,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5757),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    elevation: 8,
                    shadowColor: const Color(0x33000000),
                  ),
                  child: Text(confirmLabel, style: PicpacTypography.action),
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  cancelLabel,
                  style: PicpacTypography.action.copyWith(
                    color: PicpacTypography.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  // A caller closing its own input sheet must not tear down both overlays at once.
  if (waitForDismissal) await dialog?.completed;
  return result;
}
