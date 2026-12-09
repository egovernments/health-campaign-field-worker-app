// A sync or download error, short enough for a dialog on a phone.
//
// digit_data_model's repositories rethrow a DioException whose message holds
// the endpoint, the whole request body and the whole response: shown as is,
// one household's request ran off the screen and hid the actual cause.
import 'package:dio/dio.dart';

/// What went wrong, in a few lines: the kind of failure, the service, and the
/// server's own error message when it sent one. The full error stays in the
/// console (debugPrint at the call site).
String syncErrorText(Object error) {
  if (error is! DioException) return _clip(error.toString());
  final path = error.requestOptions.uri.path;
  final status = error.response?.statusCode;
  switch (error.type) {
    case DioExceptionType.connectionError:
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'Could not reach the server ($path). Check the internet '
          'connection and sync again; the records are kept on this device.';
    case DioExceptionType.badResponse:
      final detail = _serverMessage(error.response?.data);
      return 'The server refused the records: HTTP $status on $path'
          '${detail == null ? '' : '\n$detail'}';
    default:
      return _clip('${error.type.name} on $path');
  }
}

/// The first DIGIT error ({Errors: [{code, message}]}) in a response.
String? _serverMessage(dynamic data) {
  if (data is! Map) return null;
  final errors = data['Errors'] ?? data['errors'];
  if (errors is List && errors.isNotEmpty && errors.first is Map) {
    final e = errors.first as Map;
    final text = [e['code'], e['message']]
        .where((v) => v != null && '$v'.isNotEmpty)
        .join(': ');
    final more = errors.length > 1 ? ' (+${errors.length - 1} more)' : '';
    return text.isEmpty ? null : _clip('$text$more');
  }
  return null;
}

String _clip(String s, [int max = 300]) =>
    s.length <= max ? s : '${s.substring(0, max)}…';
