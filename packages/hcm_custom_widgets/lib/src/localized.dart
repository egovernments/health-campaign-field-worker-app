import 'package:flutter/widgets.dart';

import 'host.dart';

/// Translations for the widgets, through [HcmCustomWidgets.translate].
class WidgetLocalizations {
  final BuildContext _context;

  const WidgetLocalizations(this._context);

  String translate(String key) => HcmCustomWidgets.translate(_context, key);
}

abstract class LocalizedStatefulWidget extends StatefulWidget {
  const LocalizedStatefulWidget({super.key});
}

abstract class LocalizedState<T extends LocalizedStatefulWidget>
    extends State<T> {
  WidgetLocalizations get localizations => WidgetLocalizations(context);
}
