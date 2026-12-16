import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:resemble/theme/dimensions.dart';
import 'package:resemble/utils/costume_image_normalizer.dart';

void main() {
  test('pads landscape images to the fixed outfit dimensions', () {
    final normalized = _normalizeSolidImage(width: 800, height: 400);

    expect(normalized.width, AppDimensions.costumeImageWidth);
    expect(normalized.height, AppDimensions.costumeImageHeight);
    _expectWhite(normalized.getPixel(10, 10));
    _expectRed(normalized.getPixel(200, 250));
  });

  test('pads portrait images without cropping the outfit', () {
    final normalized = _normalizeSolidImage(width: 400, height: 1000);

    expect(normalized.width, AppDimensions.costumeImageWidth);
    expect(normalized.height, AppDimensions.costumeImageHeight);
    _expectWhite(normalized.getPixel(10, 250));
    _expectRed(normalized.getPixel(200, 250));
  });

  test('rejects unsupported image bytes', () {
    expect(
      () => normalizeCostumeImage(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<FormatException>()),
    );
  });
}

img.Image _normalizeSolidImage({required int width, required int height}) {
  final source = img.Image(width: width, height: height);
  img.fill(source, color: img.ColorRgb8(220, 20, 20));

  final encoded = Uint8List.fromList(img.encodeJpg(source));
  final normalized = img.decodeImage(normalizeCostumeImage(encoded));
  expect(normalized, isNotNull);
  return normalized!;
}

void _expectWhite(img.Pixel pixel) {
  expect(pixel.r, greaterThan(245));
  expect(pixel.g, greaterThan(245));
  expect(pixel.b, greaterThan(245));
}

void _expectRed(img.Pixel pixel) {
  expect(pixel.r, greaterThan(200));
  expect(pixel.g, lessThan(50));
  expect(pixel.b, lessThan(50));
}
