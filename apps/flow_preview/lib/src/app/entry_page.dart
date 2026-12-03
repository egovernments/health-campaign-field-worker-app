// The preview's start page.

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/embed/embed.dart';
import 'package:flow_preview/src/shell/router.dart';

/// Start page: the app-like language selection then login, or the developer page for `?config=`
/// links.
class PreviewEntryPage extends StatefulWidget {
  const PreviewEntryPage({super.key});

  @override
  State<PreviewEntryPage> createState() => _PreviewEntryPageState();
}

class _PreviewEntryPageState extends State<PreviewEntryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final q = Uri.base.queryParameters;
      final account = context.read<DigitAccount>();
      if (isEmbedded) {
        context.router.replace(const EmbedRoute());
      } else if (q.containsKey('config') || q['tools'] == '1') {
        context.router.replace(const PreviewHomeRoute());
      } else if (account.signedIn) {
        // As the app after a restart: signed in, choose the project.
        context.router.replace(const AppProjectsRoute());
      } else {
        context.router.replace(const AppLanguageRoute());
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
