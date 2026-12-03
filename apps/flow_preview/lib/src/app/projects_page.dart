// The app's project selection (lib/pages/project_selection.dart).

import 'package:auto_route/auto_route.dart';
import 'package:digit_data_model/data_model.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/ui.dart';
import 'package:flow_preview/src/shell/router.dart';
import 'package:flow_preview/src/app/app.dart';

/// Same layout as the app's ProjectSelectionPage.
class AppProjectsPage extends StatefulWidget {
  const AppProjectsPage({super.key});

  @override
  State<AppProjectsPage> createState() => _AppProjectsPageState();
}

class _AppProjectsPageState extends State<AppProjectsPage> {
  bool _busy = false;

  Future<void> _select(ProjectModel p) async {
    setState(() => _busy = true);
    try {
      await context.read<DigitAccount>().selectProject(p);
      if (mounted) context.router.replace(const AppBoundaryRoute());
    } catch (e) {
      if (mounted) showPreviewToast(context, 'Could not open ${p.name}: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.digitTextTheme(context);
    final projects = context.read<DigitAccount>().projects;
    return Scaffold(
      body: ScrollableContent(
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PreviewAppHeader(),
            Padding(
              padding: const EdgeInsets.all(spacer4),
              child: Text(
                tr(context, 'PROJECT_DETAILS_LABEL'),
                style: textTheme.headingXl
                    .copyWith(color: theme.colorTheme.primary.primary2),
              ),
            ),
          ],
        ),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (projects.isEmpty)
            Padding(
              padding: const EdgeInsets.all(spacer4),
              child: Text(tr(context, 'NO_PROJECTS_ASSIGNED'),
                  style: textTheme.bodyL),
            ),
          for (final p in projects)
            Padding(
              padding: const EdgeInsets.all(spacer2),
              child: _ProjectMenuCard(
                heading: p.name,
                onTap: _busy ? null : () => _select(p),
              ),
            ),
        ],
      ),
    );
  }
}

/// Same as the app's _ProjectMenuCard.
class _ProjectMenuCard extends StatelessWidget {
  final String heading;
  final VoidCallback? onTap;

  const _ProjectMenuCard({required this.heading, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final headingStyle = theme
        .digitTextTheme(context)
        .headingM
        .copyWith(color: theme.colorTheme.primary.primary2);
    final iconSize = (headingStyle.fontSize ?? spacer5) + spacer1;
    return InkWell(
      onTap: onTap,
      child: DigitCard(
        spacing: spacer3,
        children: [
          Row(children: [
            Icon(Icons.article,
                size: iconSize, color: theme.colorTheme.primary.primary1),
            const SizedBox(width: spacer3),
            Expanded(child: Text(heading, style: headingStyle)),
          ]),
        ],
      ),
    );
  }
}
