import 'dart:io';

import 'package:flutter_native_splash/cli_commands.dart';
import 'package:image/image.dart' as img;

void main() {
  // Transparent at every density, including mdpi (one quarter of the size).
  final icon = img.Image(width: 4, height: 4, numChannels: 4);
  File('scripts/launch-android12.png').writeAsBytesSync(img.encodePng(icon));
  createSplash(path: 'flutter_native_splash.yaml', flavor: null);
}
