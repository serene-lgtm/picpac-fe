import 'package:flutter/material.dart';

const moduleFloatingButtonRight = 18.0;
const moduleFloatingButtonBottom = 92.0;
const moduleFloatingButtonSize = 58.0;
const moduleFloatingButtonClearance = moduleFloatingButtonSize + 12;

class ModuleFloatingAddButton extends StatelessWidget {
  const ModuleFloatingAddButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: moduleFloatingButtonRight,
      bottom: moduleFloatingButtonBottom,
      child: SafeArea(
        top: false,
        child: SizedBox.square(
          dimension: moduleFloatingButtonSize,
          child: FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: const Color(0xFFFC819E),
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              elevation: 8,
              shadowColor: const Color(0x33000000),
            ),
            child: const Icon(Icons.add_rounded, size: 31),
          ),
        ),
      ),
    );
  }
}
