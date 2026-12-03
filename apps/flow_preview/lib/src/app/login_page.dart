// The app's login screen (apps/health_campaign_field_worker_app/lib/pages/login.dart).

import 'package:auto_route/auto_route.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/localization.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';
import 'package:flow_preview/src/shell/router.dart';

/// The app's pre-login messages (hcm-login, hcm-common, hcm-home).
Future<void> _loadShellMessages(BuildContext context) =>
    loadShellMessagesInto(context.read<PreviewMessages>());

/// Same layout as the app's LoginPage.
class AppLoginPage extends StatefulWidget {
  const AppLoginPage({super.key});

  @override
  State<AppLoginPage> createState() => _AppLoginPageState();
}

class _AppLoginPageState extends State<AppLoginPage> {
  String _userId = '';
  String _password = '';
  String? _userError, _passwordError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadShellMessages(context);
  }

  Future<void> _login() async {
    setState(() {
      _userError = _userId.trim().isEmpty
          ? tr(context, 'USER_ID_PLACEHOLDER_IS_REQUIRED')
          : null;
      _passwordError = _password.isEmpty
          ? tr(context, 'PASSWORD_PLACEHOLDER_IS_REQUIRED')
          : null;
    });
    if (_userError != null || _passwordError != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    final account = context.read<DigitAccount>();
    try {
      await account.signIn(
          username: _userId.trim(), password: _password.trim());
      _password = '';
      if (!mounted) return;
      final projects = await account.loadProjects();
      if (!mounted) return;
      // Opened for one campaign (?campaign=<campaign number>, e.g. from the
      // console's "Preview mobile app"): go straight to it when this user is
      // assigned to it; otherwise choose a project as in the app.
      final campaign = Uri.base.queryParameters['campaign'];
      final match = campaign == null
          ? null
          : projects.where((p) => p.referenceID == campaign).firstOrNull;
      // As the app: once signed in, the pre-login screens (language, login)
      // are gone, so back never returns to them.
      if (match != null) {
        await account.selectProject(match);
        if (mounted) context.router.replaceAll([const AppBoundaryRoute()]);
      } else {
        context.router.replaceAll([const AppProjectsRoute()]);
      }
    } catch (e) {
      if (mounted) {
        showPreviewToast(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    return Scaffold(
      appBar: AppBar(
        foregroundColor: theme.colorTheme.paper.primary,
        backgroundColor: theme.colorTheme.primary.primary2,
        actions: [
          // Not in the console's "Preview mobile app" (?campaign=...): there
          // the preview should look like the app.
          if (!Uri.base.queryParameters.containsKey('campaign'))
            IconButton(
              tooltip: 'Developer tools (paste or link a config)',
              icon: const Icon(Icons.developer_mode),
              onPressed: () => context.router.push(const PreviewHomeRoute()),
            ),
        ],
      ),
      body: ScrollableContent(
        children: [
          DigitCard(
            margin: const EdgeInsets.all(spacer2),
            children: [
              Text(
                tr(context, 'LOGIN_LABEL_TEXT'),
                style: textTheme.headingXl
                    .copyWith(color: theme.colorTheme.primary.primary2),
              ),
              LabeledField(
                label: tr(context, 'USER_ID_PLACEHOLDER'),
                capitalizedFirstLetter: false,
                isRequired: true,
                child: DigitTextFormInput(
                  keyboardType: TextInputType.text,
                  errorMessage: _userError,
                  onChange: (v) => _userId = v,
                ),
              ),
              LabeledField(
                label: tr(context, 'PASSWORD_PLACEHOLDER'),
                isRequired: true,
                child: DigitPasswordFormInput(
                  errorMessage: _passwordError,
                  keyboardType: TextInputType.text,
                  onChange: (v) => _password = v,
                ),
              ),
              DigitButton(
                label: _busy
                    ? '${tr(context, 'LOGIN_ACTION_LABEL')}…'
                    : tr(context, 'LOGIN_ACTION_LABEL'),
                type: DigitButtonType.primary,
                onPressed: _busy ? () {} : _login,
                size: DigitButtonSize.large,
                mainAxisSize: MainAxisSize.max,
              ),
              DigitButton(
                label: tr(context, 'FORGOT_PASSWORD_ACTION_LABEL'),
                capitalizeLetters: false,
                mainAxisSize: MainAxisSize.max,
                type: DigitButtonType.tertiary,
                size: DigitButtonSize.medium,
                onPressed: () => showPreviewToast(
                    context, tr(context, 'FORGOT_PASSWORD_CONTENT_TEXT'),
                    error: false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
