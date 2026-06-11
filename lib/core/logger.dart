import 'dart:convert';
import 'package:flutter/foundation.dart';

class AppLogger {
  static void log(Map<String, dynamic> data) {
    debugPrint(jsonEncode({
      'ts': DateTime.now().toUtc().toIso8601String(),
      ...data,
    }));
  }
}
