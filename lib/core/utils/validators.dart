import 'dart:typed_data';

class Validators {
  static const int maxUploadBytes = 10 * 1024 * 1024; // 10 MB per screenshot
  static const int maxUploadBatchCount = 20;
  static const Set<String> allowedImageExtensions = {'png', 'jpg', 'jpeg', 'webp'};

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? validateEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Email address is required.';
    if (v.length > 254 || !_emailRegex.hasMatch(v)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validatePassword(String? value, {bool isRegistration = false}) {
    final v = value ?? '';
    final minLen = isRegistration ? 8 : 6;
    if (v.isEmpty) return 'Password is required.';
    if (v.length < minLen) {
      return 'Password must be at least $minLen characters.';
    }
    if (v.length > 128) return 'Password is too long.';
    return null;
  }

  static String? validateDisplayName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Full name is required.';
    if (v.length < 2) return 'Name must be at least 2 characters.';
    if (v.length > 60) return 'Name must be 60 characters or fewer.';
    return null;
  }

  static String? validateProjectName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Project name is required.';
    if (v.length < 2) return 'Project name must be at least 2 characters.';
    if (v.length > 80) return 'Project name must be 80 characters or fewer.';
    return null;
  }

  static String? validateDescription(String? value) {
    final v = (value ?? '').trim();
    if (v.length > 500) return 'Description must be 500 characters or fewer.';
    return null;
  }

  static String sanitizeFileName(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (cleaned.isEmpty) return 'FlowSense_Report';
    return cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned;
  }

  static String safeInitial(String? name) {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) return 'U';
    return trimmed.substring(0, 1).toUpperCase();
  }

  static String? validateUploadFile({
    required String name,
    required int sizeBytes,
    Uint8List? bytes,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.contains('..') || trimmed.contains('/') || trimmed.contains('\\')) {
      return 'Unsafe file name: $name';
    }
    final dotIdx = trimmed.lastIndexOf('.');
    if (dotIdx <= 0 || dotIdx == trimmed.length - 1) {
      return 'Missing file extension: $name';
    }
    final ext = trimmed.substring(dotIdx + 1).toLowerCase();
    if (!allowedImageExtensions.contains(ext)) {
      return 'Unsupported file type (.$ext): $name. Use PNG, JPG, JPEG, or WebP.';
    }
    if (sizeBytes <= 0) {
      return 'Empty file cannot be uploaded: $name';
    }
    if (sizeBytes > maxUploadBytes) {
      return 'File exceeds 10 MB limit: $name';
    }
    if (bytes != null && !hasValidImageMagicBytes(bytes)) {
      return 'File content is not a valid PNG, JPEG, or WebP image: $name';
    }
    return null;
  }

  /// Verifies real image file signatures (PNG, JPEG, WebP) to block spoofed extensions.
  static bool hasValidImageMagicBytes(Uint8List bytes) {
    if (bytes.length < 12) return false;
    // PNG: 89 50 4E 47 0D 0A 1A 0A
    final isPng = bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;
    if (isPng) return true;

    // JPEG: FF D8 FF
    final isJpeg = bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    if (isJpeg) return true;

    // WebP: "RIFF" .... "WEBP"
    final isWebp = bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;
    return isWebp;
  }
}
