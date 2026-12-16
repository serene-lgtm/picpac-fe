import 'dart:io';

import 'package:flutter_native_splash/cli_commands.dart';
import 'package:image/image.dart' as img;

void main() {
  final source = img.decodePng(
    File('assets/launch-screen.png').readAsBytesSync(),
  )!;
  // Frame the bird in the 1008 x 2240 artwork. Android 12 masks the outer
  // third of the 1152 px icon, so keep the illustration inside 768 px.
  final bird = img.copyCropCircle(
    source.convert(numChannels: 4),
    centerX: (source.width * 760 / 1008).round(),
    centerY: (source.height * 560 / 2240).round(),
    radius: (source.width * 200 / 1008).round(),
  );
  final icon = img.Image(width: 1152, height: 1152, numChannels: 4);
  img.compositeImage(
    icon,
    img.copyResize(bird, width: 768, interpolation: img.Interpolation.linear),
    center: true,
  );
  File('scripts/launch-android12.png').writeAsBytesSync(img.encodePng(icon));
  createSplash(path: 'flutter_native_splash.yaml', flavor: null);
}
