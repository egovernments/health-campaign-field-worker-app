import 'package:dio/dio.dart';

/// Every request the preview makes gives up instead of waiting forever on a
/// stalled connection (common on phones), so screens show an error or the
/// offline copy rather than spinning.
BaseOptions previewHttpOptions([BaseOptions? base]) {
  final o = base ?? BaseOptions();
  return o.copyWith(
    connectTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 60),
  );
}

/// A Dio with the preview's timeouts.
Dio previewDio([BaseOptions? base]) => Dio(previewHttpOptions(base));
