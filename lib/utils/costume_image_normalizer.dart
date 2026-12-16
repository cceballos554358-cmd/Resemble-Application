import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../theme/dimensions.dart';

Uint8List normalizeCostumeImage(Uint8List sourceBytes) {
  final decoded = img.decodeImage(sourceBytes);
  if (decoded == null) {
    throw const FormatException('The selected file is not a supported image.');
  }

  final source = img.bakeOrientation(decoded);
  final scale = math.min(
    AppDimensions.costumeImageWidth / source.width,
    AppDimensions.costumeImageHeight / source.height,
  );
  final fittedWidth = math.max(1, (source.width * scale).round()).toInt();
  final fittedHeight = math.max(1, (source.height * scale).round()).toInt();
  final resized = img.copyResize(
    source,
    width: fittedWidth,
    height: fittedHeight,
    maintainAspect: false,
    interpolation: img.Interpolation.average,
  );

  final canvas = img.Image(
    width: AppDimensions.costumeImageWidth,
    height: AppDimensions.costumeImageHeight,
    numChannels: 3,
  );
  img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(
    canvas,
    resized,
    dstX: (AppDimensions.costumeImageWidth - fittedWidth) ~/ 2,
    dstY: (AppDimensions.costumeImageHeight - fittedHeight) ~/ 2,
  );

  return Uint8List.fromList(img.encodeJpg(canvas, quality: 85));
}
