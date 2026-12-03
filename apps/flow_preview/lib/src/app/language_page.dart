// The app's first screen: choose a language (apps/health_campaign_field_
// worker_app/lib/pages/language_selection.dart). The languages come from the
// same MDMS master the app reads, common-masters.StateInfo, and choosing one
// loads the app's messages in that language before login.
import 'package:auto_route/auto_route.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/theme/spacers.dart';
import 'package:digit_ui_components/widgets/molecules/language_selection_card.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flow_preview/src/core/localization.dart';
import 'package:flow_preview/src/messages/messages_loader.dart';
import 'package:flow_preview/src/shell/router.dart';
import 'package:flow_preview/src/core/http.dart';

class StateLanguage {
  final String label;
  final String value;

  const StateLanguage(this.label, this.value);
}

/// Languages in MDMS common-masters.StateInfo for the current tenant, as the
/// app gets them (AppConfiguration.languages). With several StateInfo
/// records, the one whose code is the tenant, else the first.
Future<List<StateLanguage>> fetchStateLanguages() async {
  final s = await MessageServerSettings.load();
  final base = s.host.endsWith('/') ? s.host : '${s.host}/';
  const path = 'egov-mdms-service/v2/_search';
  final body = {
    'RequestInfo': <String, dynamic>{},
    'MdmsCriteria': {
      'tenantId': s.tenant,
      'schemaCode': 'common-masters.StateInfo',
      'limit': 100,
    },
  };
  final res = useDevProxy
      ? await previewDio().post<dynamic>('/digit-proxy/$path',
          data: body, options: Options(headers: {'X-Digit-Upstream': base}))
      : await previewDio().post<dynamic>('$base$path', data: body);
  final records = [
    for (final m in (res.data?['mdms'] as List? ?? const []))
      if (m is Map && m['data'] is Map && m['isActive'] != false)
        m['data'] as Map,
  ];
  if (records.isEmpty) return const [];
  final state = records.firstWhere((r) => r['code'] == s.tenant,
      orElse: () => records.first);
  return [
    for (final l in (state['languages'] as List? ?? const []))
      if (l is Map && l['value'] != null)
        StateLanguage('${l['label'] ?? l['value']}', '${l['value']}'),
  ];
}

class AppLanguagePage extends StatefulWidget {
  const AppLanguagePage({super.key});

  @override
  State<AppLanguagePage> createState() => _AppLanguagePageState();
}

class _AppLanguagePageState extends State<AppLanguagePage> {
  List<StateLanguage>? _languages;
  String? _selected;
  String? _error;
  bool _loadingMessages = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final current = (await MessageServerSettings.load()).locale;
    try {
      final languages = await fetchStateLanguages();
      if (!mounted) return;
      setState(() {
        _languages = languages;
        // As the app: the saved language, else none until the user picks.
        _selected = languages.any((l) => l.value == current) ? current : null;
        _error = languages.isEmpty ? 'No languages in MDMS StateInfo' : null;
      });
      if (_selected != null) _loadMessages(_selected!);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load languages: $e');
    }
  }

  /// Like the app's LocalizationBloc on a language change: load the
  /// pre-login modules in [locale] and remember the choice.
  Future<void> _loadMessages(String locale) async {
    setState(() => _loadingMessages = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('preview.locale', locale);
    } catch (_) {}
    if (!mounted) return;
    final store = context.read<PreviewMessages>();
    try {
      final s = await MessageServerSettings.load();
      final list = await fetchMessages(
          host: s.host,
          tenantId: s.tenant,
          locale: locale,
          modules: appShellModules);
      store.replaceWith(list);
    } catch (e) {
      debugPrint('Preview: could not load $locale messages: $e');
    } finally {
      if (mounted) setState(() => _loadingMessages = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final messages = context.read<PreviewMessages>();
    final languages = _languages;
    // Rebuild when the chosen language's messages arrive.
    return ValueListenableBuilder<List<PreviewMessage>>(
      valueListenable: messages,
      builder: (context, _, __) => Scaffold(
        body: Container(
          width: double.infinity,
          color: theme.colorTheme.primary.primary2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(spacer4),
                  child: Text(_error!,
                      style: TextStyle(color: theme.colorTheme.paper.primary)),
                ),
              if (languages == null && _error == null)
                Padding(
                  padding: const EdgeInsets.all(spacer6),
                  child: CircularProgressIndicator(
                      color: theme.colorTheme.paper.primary),
                ),
              if (languages != null && languages.isNotEmpty)
                DigitLanguageCard(
                  appLogo: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      messages.translate('CORE_COMMON_CHOOSE_LANGUAGE'),
                      style: theme.digitTextTheme(context).headingL.copyWith(
                            color: theme.colorTheme.primary.primary2,
                          ),
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: spacer2),
                  rowItemWidth: MediaQuery.of(context).size.width * .272,
                  digitRowCardItems: [
                    for (final l in languages)
                      DigitRowCardModel(
                        label: l.label,
                        value: l.value,
                        isSelected: l.value == _selected,
                      ),
                  ],
                  onLanguageChange: (item) {
                    setState(() => _selected = item.value);
                    _loadMessages(item.value);
                  },
                  onLanguageSubmit: () {
                    if (_loadingMessages) return;
                    context.router.push(const AppLoginRoute());
                  },
                  languageSubmitLabel:
                      messages.translate('CORE_COMMON_CONTINUE'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
