import 'package:flutter_test/flutter_test.dart';
import 'package:resemble/services/cloudinary_service.dart';

void main() {
  test('costume URLs use one padded 4:5 Cloudinary transform', () {
    const originalUrl =
        'https://res.cloudinary.com/example/image/upload/v123/costume.jpg';

    final transformedUrl = CloudinaryService.getOptimizedCostumeUrl(
      originalUrl,
    );

    expect(
      transformedUrl,
      contains('/upload/c_pad,w_400,h_500,b_white,f_auto,q_auto/'),
    );
    expect(
      CloudinaryService.getOptimizedCostumeUrl(transformedUrl),
      transformedUrl,
    );
  });

  test('non-Cloudinary image URLs remain unchanged', () {
    const originalUrl = 'https://example.com/costume.jpg';

    expect(CloudinaryService.getOptimizedCostumeUrl(originalUrl), originalUrl);
  });
}
