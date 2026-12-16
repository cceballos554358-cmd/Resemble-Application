import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/cloudinary_config.dart';
import '../theme/dimensions.dart';

class CloudinaryService {
  final String cloudName;
  final String uploadPreset;

  CloudinaryService({
    this.cloudName = CloudinaryConfig.cloudName,
    this.uploadPreset = CloudinaryConfig.uploadPreset,
  });

  /// Upload image bytes to Cloudinary using unsigned upload preset
  Future<String?> uploadImageBytes(
    Uint8List bytes, {
    String folder = 'costumes',
    String? filename,
  }) async {
    try {
      final uri = Uri.parse(CloudinaryConfig.uploadUrl);
      final request = http.MultipartRequest('POST', uri);

      request.fields['upload_preset'] = uploadPreset;
      request.fields['folder'] = folder;

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename:
              filename ??
              'costume_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final String? secureUrl = data['secure_url'] as String?;
        return secureUrl;
      } else {
        debugPrint(
          'Cloudinary upload response status ${response.statusCode}: ${response.body}',
        );
        // If preset not yet created in console, fallback to helpful error
        throw Exception(
          'Cloudinary upload failed (${response.statusCode}). Please ensure preset "$uploadPreset" is configured.',
        );
      }
    } catch (e) {
      debugPrint('CloudinaryService error: $e');
      rethrow;
    }
  }

  /// Returns a padded, optimized Cloudinary image URL in the costume ratio.
  static String getOptimizedCostumeUrl(
    String originalUrl, {
    int width = AppDimensions.costumeImageWidth,
    int height = AppDimensions.costumeImageHeight,
  }) {
    if (!originalUrl.contains('cloudinary.com')) return originalUrl;
    final transformation = 'c_pad,w_$width,h_$height,b_white,f_auto,q_auto';
    if (originalUrl.contains('/upload/$transformation/')) return originalUrl;

    return originalUrl.replaceFirst('/upload/', '/upload/$transformation/');
  }
}
