import 'dart:convert';
import 'package:flutter/services.dart';

class SettingsDevice {
  static const channel = MethodChannel('setcraft/settings');
  static Future<Map<String, dynamic>> info() async => Map<String, dynamic>.from(
      await channel.invokeMapMethod<String, dynamic>('appInfo') ?? {});
  static Future<void> shareExport(Map<String, dynamic> data) async {
    await channel.invokeMethod<void>('shareExport',
        {'json': const JsonEncoder.withIndent('  ').convert(data)});
  }

  /// Shows Apple's own rating prompt. iOS decides whether it appears.
  static Future<void> requestReview() async {
    try {
      await channel.invokeMethod<void>('requestReview');
    } on PlatformException {
      /* Optional prompt. */
    } on MissingPluginException {/* Older binary. */}
  }

  static Future<void> clearExports() async {
    try {
      await channel.invokeMethod<void>('clearExports');
    } on PlatformException {
      /* Retry at the next native start. */
    } on MissingPluginException {/* Older binary. */}
  }
}
