import 'package:digit_ui_components/digit_components.dart'
    show Toast, ToastType;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/core/localization.dart';

/// [key] in the loaded localisation messages (the key itself when missing),
/// as the app's `localizations.translate`.
String tr(BuildContext context, String key) =>
    context.read<PreviewMessages>().translate(key);

/// The app's toast: an error by default, a success with `error: false`.
void showPreviewToast(BuildContext context, String message,
    {bool error = true}) {
  Toast.showToast(context,
      message: message, type: error ? ToastType.error : ToastType.success);
}
