// The app's current boundary page (lib/pages/current_boundary.dart).

import 'package:auto_route/auto_route.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/flows/config_loader.dart';
import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/flows/launcher.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/shell/router.dart';
import 'package:flow_preview/src/app/app.dart';

/// The module a home tile asked to open, waiting for the boundary to be
/// confirmed.
PreviewModule? pendingModule;

/// Same as the app's CurrentBoundaryPage: "Select current boundary" with the
/// chosen boundary as a card (tap to continue into the module) and "Choose
/// another boundary".
class AppCurrentBoundaryPage extends StatelessWidget {
  const AppCurrentBoundaryPage({super.key});

  Future<void> _continue(BuildContext context) async {
    final module = pendingModule;
    if (module == null) {
      context.router.maybePop();
      return;
    }
    await launchModule(context, module,
        loadMessages: true, onNote: (m) => showPreviewToast(context, m));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final account = context.read<DigitAccount>();
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        final boundary = account.boundary;
        // Layout copied from the app's pages/current_boundary.dart.
        return Scaffold(
          body: ScrollableContent(
            header: const PreviewAppHeader(showBack: true, showLogout: false),
            children: [
              Padding(
                padding: const EdgeInsets.only(
                    left: spacer4,
                    right: spacer4,
                    top: spacer2,
                    bottom: spacer4),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    tr(context, 'CORE_COMMON_SELECT_CURRENT_BOUNDARY'),
                    style: textTheme.headingXl
                        .copyWith(color: theme.colorTheme.primary.primary2),
                    textAlign: TextAlign.left,
                  ),
                ),
              ),
              if (boundary != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: spacer4),
                  child: InkWell(
                    onTap: () => _continue(context),
                    child: DigitCard(children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                                tr(context, boundary.code ?? 'No Value'),
                                style: textTheme.headingM.copyWith(
                                    color: theme.colorTheme.text.primary)),
                          ),
                          Container(
                            decoration: BoxDecoration(
                                color: theme.colorTheme.primary.primary1,
                                borderRadius: BorderRadius.circular(50)),
                            child: Icon(Icons.arrow_forward,
                                color: theme.colorTheme.paper.primary),
                          ),
                        ],
                      ),
                    ]),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(spacer4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: spacer2),
                    Text(
                      tr(context,
                          'CORE_COMMON_WANT_TO_CHOOSE_ANOTHER_BOUNDARY'),
                      style: textTheme.headingS
                          .copyWith(color: theme.colorTheme.primary.primary2),
                    ),
                    const SizedBox(height: spacer2),
                    DigitButton(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      type: DigitButtonType.secondary,
                      size: DigitButtonSize.medium,
                      prefixIcon: Icons.location_on_outlined,
                      label: tr(context, 'CORE_COMMON_CHOOSE_ANOTHER_BOUNDARY'),
                      onPressed: () =>
                          context.router.push(const AppBoundaryRoute()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
