import 'package:flutter/material.dart';

/// iPhone phone and number pads can omit the system return key.
class IosNumberKeyboardBar extends StatelessWidget {
  const IosNumberKeyboardBar({super.key, required this.child, this.editor});

  final Widget child;
  final EditableTextState? editor;

  static const _height = 44.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottom = media.viewInsets.bottom;
    final field = editor?.widget;
    final isNumberPad =
        field?.keyboardType == TextInputType.phone ||
        field?.keyboardType == TextInputType.number;
    final action = field?.textInputAction ?? TextInputAction.done;
    final visible = isNumberPad && bottom > 0;
    return Stack(
      fit: StackFit.expand,
      children: [
        MediaQuery(
          data: visible
              ? media.copyWith(
                  viewInsets: media.viewInsets.copyWith(
                    bottom: bottom + _height,
                  ),
                )
              : media,
          child: child,
        ),
        if (visible)
          Positioned(
            left: 0,
            right: 0,
            bottom: bottom,
            height: _height,
            child: TextFieldTapRegion(
              child: Material(
                color: const Color(0xFFF2F2F7),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ExcludeFocus(
                    child: TextButton(
                      onPressed: () {
                        if (editor?.mounted == true &&
                            field!.focusNode.hasFocus) {
                          editor!.performAction(action);
                        }
                      },
                      child: Text(switch (action) {
                        TextInputAction.next => '下一项',
                        TextInputAction.go => '前往',
                        _ => '完成',
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
