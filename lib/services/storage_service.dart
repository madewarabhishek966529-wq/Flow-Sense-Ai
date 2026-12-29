import 'dart:io';

class StorageService {
  static Future<String> uploadScreenshot(File file, String projectId) async {
    // Simulates uploading to Firebase Storage and returns local path or mock URL
    await Future.delayed(const Duration(milliseconds: 300));
    return file.path;
  }
}
