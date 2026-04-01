import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceHeadersService {
  DeviceHeadersService._();

  static final DeviceHeadersService instance = DeviceHeadersService._();

  static const _keyDeviceId = 'device_id';
  static const _keyAppVersion = 'app_version';

  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_keyDeviceId);
    if (cached != null && cached.isNotEmpty) return cached;

    final deviceInfo = DeviceInfoPlugin();
    String id = 'unknown';

    try {
      if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        id = android.id.isNotEmpty
            ? android.id
            : (android.serialNumber.isNotEmpty ? android.serialNumber : 'android');
      } else if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        id = ios.identifierForVendor ?? 'ios';
      } else if (Platform.isWindows) {
        final windows = await deviceInfo.windowsInfo;
        id = windows.deviceId;
      } else if (Platform.isMacOS) {
        final mac = await deviceInfo.macOsInfo;
        id = mac.systemGUID ?? 'macos';
      } else if (Platform.isLinux) {
        final linux = await deviceInfo.linuxInfo;
        id = linux.machineId ?? 'linux';
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to read device id: $e');
      }
    }

    if (id.isEmpty) id = 'unknown';
    await prefs.setString(_keyDeviceId, id);
    return id;
  }

  Future<String> getAppVersion() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_keyAppVersion);
    if (cached != null && cached.isNotEmpty) return cached;

    try {
      final info = await PackageInfo.fromPlatform();
      final version = info.version.trim();
      final build = info.buildNumber.trim();
      final appVersion = build.isEmpty ? version : '$version+$build';
      await prefs.setString(_keyAppVersion, appVersion);
      return appVersion;
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to read app version: $e');
      }
      return 'unknown';
    }
  }

  String getPlatformHeaderValue() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }
}

