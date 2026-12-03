// The app's back/help header, shared by the app-like screens.

import 'package:auto_route/auto_route.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/ComponentTheme/back_button_theme.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/digit_back_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/embed/embed.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/core/platform/browser.dart' show isOnline;
import 'package:flow_preview/src/shell/router.dart';

/// Header like the app's BackNavigationHelpHeaderWidget: back on the left,
/// logout on the right.
class PreviewAppHeader extends StatelessWidget {
  final bool showBack;
  final bool showLogout;

  const PreviewAppHeader({this.showBack = false, this.showLogout = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(spacer4, spacer4, spacer4, 0),
      child: Row(children: [
        if (showBack && context.router.canPop())
          DigitBackButton(
            digitBackButtonThemeData: const DigitBackButtonThemeData().copyWith(
              context: context,
              backDigitButtonIcon: Icon(
                Icons.arrow_left,
                size: MediaQuery.of(context).size.width < 500
                    ? Theme.of(context).spacerTheme.spacer5
                    : Theme.of(context).spacerTheme.spacer6,
                color: Theme.of(context).colorTheme.primary.primary2,
              ),
            ),
            handleBack: () => context.router.maybePop(),
            label: tr(context, 'CORE_COMMON_BACK'),
          ),
        const Spacer(),
        // In the console the session is the console's; no logout here.
        if (showLogout && !isEmbedded)
          DigitButton(
            label: tr(context, 'CORE_COMMON_LOGOUT'),
            prefixIcon: Icons.logout_outlined,
            onPressed: () {
              // As the app: no logout offline, so the user is not locked
              // out of the device's data until a connection comes back.
              if (!isOnline()) {
                showPreviewToast(context, tr(context, 'ERR_NOT_CONNECTED_TO_INTERNET'));
                return;
              }
              context.read<DigitAccount>().signOut();
              context.router.replaceAll([const AppLanguageRoute()]);
            },
            type: DigitButtonType.tertiary,
            size: DigitButtonSize.medium,
            capitalizeLetters: false,
          ),
      ]),
    );
  }
}
