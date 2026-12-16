import 'dart:io';

import 'package:android_id/android_id.dart';
import 'package:flutter/foundation.dart';

/// The app's only way to get the device's unique ID. App code depends on
/// this interface, never on a device-ID package; to change the package or
/// add a platform, change only the implementation below.
abstract class DeviceIdService {
  /// Unique per device, or null when it cannot be read. Never throws.
  Future<String?> getDeviceId();
}

/// [DeviceIdService] backed by ANDROID_ID (Settings.Secure): unique per
/// device and kept across reinstalls; it changes on a factory reset. Other
/// platforms get null.
///
/// No Build.ID fallback: that is the firmware build, shared by every phone
/// of a model.
class AndroidDeviceIdService implements DeviceIdService {
  AndroidDeviceIdService({
    @visibleForTesting Future<String?> Function()? readAndroidId,
    @visibleForTesting bool? isAndroid,
  })  : _readAndroidId = readAndroidId ?? const AndroidId().getId,
        _isAndroid = isAndroid ?? Platform.isAndroid;

  final Future<String?> Function() _readAndroidId;
  final bool _isAndroid;
  String? _cached;

  @override
  Future<String?> getDeviceId() async {
    if (_cached != null) return _cached;
    if (!_isAndroid) return null;
    try {
      final id = await _readAndroidId();
      if (id != null && id.isNotEmpty) _cached = id;
    } catch (_) {
      // Unreadable: callers go on without a device ID.
    }
    return _cached;
  }
}
