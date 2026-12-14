import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class PipiPlatform {
  static const _channel = MethodChannel('cc.ccwu.pipiworld/gallery');

  static Future<bool> saveImageToGallery(
    Uint8List bytes, {
    String fileName = 'pipi-wechat-pay.jpg',
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('saveImageToGallery', {
        'bytes': bytes,
        'fileName': fileName,
      });
      return res == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openWeChatScan() async {
    if (Platform.isAndroid) {
      try {
        final res = await _channel.invokeMethod<bool>('openWeChatScan');
        if (res == true) return true;
      } catch (_) {}
    }
    try {
      return await launchUrl(
        Uri.parse('weixin://scanqrcode'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  static Future<void> openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
