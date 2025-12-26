// lib/services/cloudinary_service.dart
import 'dart:io';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  static const String _cloudName = 'dlabashql'; // your Cloudinary name
  static const String _uploadPreset = 'FlutterProject'; // your upload preset

  final CloudinaryPublic _cloudinary =
      CloudinaryPublic(_cloudName, _uploadPreset, cache: false);

  Future<String?> uploadImage(File imageFile, {String? userId}) async {
    try {
      final String publicId = userId != null
          ? 'smart_guard_ai/profiles/$userId/${DateTime.now().millisecondsSinceEpoch}'
          : 'smart_guard_ai/profiles/${DateTime.now().millisecondsSinceEpoch}';

      final CloudinaryResponse response = await _cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          imageFile.path,
          publicId: publicId,
          resourceType: CloudinaryResourceType.Image,
        ),
      );

      return response.secureUrl;
    } on CloudinaryException catch (e) {
      if (kDebugMode) {
        print('CloudinaryException: ${e.message}');
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Upload error: $e');
      }
      return null;
    }
  }
}
