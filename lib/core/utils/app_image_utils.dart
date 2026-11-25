import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

class AppImageUtils {
  /// Safely resolves a string image source into a valid Flutter [ImageProvider].
  ///
  /// Supports:
  /// 1. Local file path (e.g., `/data/user/0/...` or `file:///...`)
  /// 2. Base64 Data URI (e.g., `data:image/jpeg;base64,/9j/4AAQ...`)
  /// 3. HTTP / HTTPS Network URL (e.g., `https://example.com/photo.jpg`)
  /// 4. Raw Base64 String
  static ImageProvider? getImageProvider(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    final cleanSource = source.trim();

    // 1. Local file path check
    if (cleanSource.startsWith('/') || cleanSource.startsWith('file://')) {
      final filePath = cleanSource.startsWith('file://') ? cleanSource.replaceFirst('file://', '') : cleanSource;
      final file = File(filePath);
      if (file.existsSync()) {
        return FileImage(file);
      }
    }

    // 2. Base64 Data URI check (e.g. data:image/jpeg;base64,...)
    if (cleanSource.startsWith('data:image/')) {
      try {
        final commaIndex = cleanSource.indexOf(',');
        if (commaIndex != -1) {
          final base64Data = cleanSource.substring(commaIndex + 1);
          final bytes = base64Decode(base64Data);
          return MemoryImage(bytes);
        }
      } catch (e) {
        debugPrint('Error decoding base64 data URI: $e');
        return null;
      }
    }

    // 3. Network URL check
    if (cleanSource.startsWith('http://') || cleanSource.startsWith('https://')) {
      return NetworkImage(cleanSource);
    }

    // 4. Raw Base64 String fallback
    try {
      final bytes = base64Decode(cleanSource);
      return MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }
}
