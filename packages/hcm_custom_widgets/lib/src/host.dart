import 'package:digit_data_model/data_model.dart';
import 'package:digit_data_model/models/entities/user_action.dart';
import 'package:digit_flow_builder/blocs/app_localization.dart';
import 'package:flutter/widgets.dart';

/// What the host app supplies to the widgets. Everything has a default, so a
/// host only sets what it has.
class HcmCustomWidgets {
  HcmCustomWidgets._();

  /// Translates a localisation key. Defaults to the flow builder's messages;
  /// the field worker app sets its own AppLocalizations here.
  static String Function(BuildContext context, String key) translate =
      _flowBuilderTranslate;

  /// The local UserAction repository, used for stock balances. Null when the
  /// host has none (the browser preview); balances are then not shown.
  static LocalRepository<UserActionModel, UserActionSearchModel>? Function(
      BuildContext context)? userActionRepository;

  static String _flowBuilderTranslate(BuildContext context, String key) {
    final localization = Localizations.of<FlowBuilderLocalization>(
        context, FlowBuilderLocalization);
    return localization?.translate(key) ??
        FlowBuilderLocalization.translateStatic(key);
  }
}
