import 'dart:io';
import 'package:image_picker/image_picker.dart';

class MediaPicker {
  static final ImagePicker _picker = ImagePicker();

  /// Pick image from gallery
  static Future<File?> pickImageFromGallery() async {
    final p = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    return p == null ? null : File(p.path);
  }

  /// Pick image from camera
  static Future<File?> pickImageFromCamera() async {
    final p = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    return p == null ? null : File(p.path);
  }

  /// Pick video from gallery
  static Future<File?> pickVideoFromGallery() async {
    final p = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 60),
    );
    return p == null ? null : File(p.path);
  }

  /// Capture video from camera
  static Future<File?> pickVideoFromCamera() async {
    final p = await _picker.pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(seconds: 60),
    );
    return p == null ? null : File(p.path);
  }
}
