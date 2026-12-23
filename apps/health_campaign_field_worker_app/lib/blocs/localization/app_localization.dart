import 'package:digit_data_model/data/local_store/sql_store/sql_store.dart';
import 'package:flutter/material.dart';

import '../../data/local_store/no_sql/schema/app_configuration.dart';
import '../../data/local_store/no_sql/schema/localization.dart';
import '../../data/repositories/local/localization.dart';
import 'app_localizations_delegate.dart';

class AppLocalizations {
  final Locale locale;
  final LocalSqlDataStore sql;

  AppLocalizations(this.locale, this.sql);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static final List<Localization> _localizedStrings = <Localization>[];

  // O(1) code → message lookup rebuilt on every load(). translate() used
  // to indexWhere across _localizedStrings which is O(N) per call — for a
  // screen rendering hundreds of translated widgets and a table of ~3k+
  // localization rows that's the dominant mount cost on heavy flows like
  // searchBeneficiary. Keep _localizedStrings around for existing external
  // reads (e.g. debugging), but the fast path routes through this map.
  static final Map<String, String> _messagesByCode = <String, String>{};

  // English fallbacks for the pre-login flow (language selection + login).
  // The DB fetch that populates _messagesByCode only runs after a locale is
  // picked, so without these the first paint shows raw i18 codes like
  // "CORE_COMMON_CONTINUE". Real localization always wins — this map is only
  // consulted when the code isn't in _messagesByCode.
  static const Map<String, String> _preLoginEnglishFallbacks = <String, String>{
    'CORE_COMMON_CHOOSE_LANGUAGE': 'Choose a language',
    'CORE_COMMON_CONTINUE': 'Continue',
    'CORE_COMMON_RETRY': 'Retry',
    'CORE_COMMON_CLOSE': 'Close',
    'CORE_COMMON_GO_BACK': 'Go Back',
    'CORE_COMMON_FAILED_TO_FETCH': 'Failed to fetch',
    'CORE_COMMON_LOW_RAM_WARNING_TITLE': 'Low Device Memory',
    'CORE_COMMON_LOW_RAM_WARNING_DESC':
        'Your device has less than the recommended RAM. The app may run slowly. Do you want to continue?',
    'LOGIN_LABEL_TEXT': 'Login',
    'LOGIN_ACTION_LABEL': 'Login',
    'USER_ID_PLACEHOLDER': 'User ID',
    'PASSWORD_PLACEHOLDER': 'Password',
    'USER_ID_PLACEHOLDER_IS_REQUIRED': 'User ID is required',
    'PASSWORD_PLACEHOLDER_IS_REQUIRED': 'Password is required',
    'UNABLE_TO_LOGIN': 'Unable to login. Please try again.',
    'FORGOT_PASSWORD_LABEL_TEXT': 'Forgot Password',
    'FORGOT_PASSWORD_CONTENT_TEXT':
        'Please contact your administrator to reset your password.',
    'FORGOT_PASSWORD_ACTION_LABEL': 'Forgot Password?',
    'PRIMARY_ACTION_LABEL': 'OK',
    'PRIVACY_POLICY_TEXT': 'I have read and agree to the ',
    'PRIVACY_POLICY_LINK_TEXT': 'Privacy Policy',
    'PRIVACY_POLICY_VALIDATION_TEXT':
        'Please accept the privacy policy to continue',
    'SWITCH_MOBILE_DIALOG_TITLE': 'Switch Device?',
    'SWITCH_MOBILE_DIALOG_CONTENT':
        'This account is already logged in on another device. Continuing will log out the other device.',
    'SWITCH_MOBILE_DIALOG_CONTINUE': 'Continue',
    'SWITCH_MOBILE_DIALOG_BACK': 'Back',
    // Messages of a server that does not have these codes yet.
    'HOME_OLD_LIST_TITLE': 'Download the list again',
    'HOME_OLD_LIST_DESCRIPTION':
        'The list on this phone is from before this cycle. Some children can be missing, or can show two times. Download the list when you have network. You can also work without it.',
    'HOME_OLD_LIST_BUTTON': 'Download',
    'HOME_REFUSED_EDIT_TITLE': 'Some changes were not saved',
    'HOME_REFUSED_EDIT_DESCRIPTION':
        'Another person changed the same record first. Changes not saved: {}.',
    'HOME_REFUSED_EDIT_ACTION':
        'Open the record, look at the new values, and make the change again if you still need it.',
    'HOME_REFUSED_EDIT_BUTTON': 'OK',
    'SIMILAR_CHILD_TITLE': 'Is it one of these children?',
    'SIMILAR_CHILD_DESCRIPTION':
        'This village already has a child with a similar name and age. Ask the family before you continue.',
    'SIMILAR_CHILD_BIRTH_DATE': 'Birth date',
    'SIMILAR_CHILD_HEAD': 'Head of household',
    'SIMILAR_CHILD_OPEN': 'Yes, open this child',
    'SIMILAR_CHILD_NEW': 'No, save as a new child',
  };

  static LocalizationsDelegate<AppLocalizations> getDelegate(
          AppConfiguration config, LocalSqlDataStore sql) =>
      AppLocalizationsDelegate(config, sql);

  Future<bool> load() async {
    final listOfLocalizations =
        await LocalizationLocalRepository().returnLocalizationFromSQL(sql);

    // This query is filtered by the mutable LocalizationParams singleton, so a
    // stale or narrowed filter can legitimately match nothing. Clearing on that
    // result would leave every translate() falling through to the raw code for
    // the whole app, so keep the strings already in memory instead.
    if (listOfLocalizations.isEmpty && _messagesByCode.isNotEmpty) {
      return true;
    }

    _localizedStrings
      ..clear()
      ..addAll(listOfLocalizations);

    _messagesByCode
      ..clear()
      ..addEntries(
        listOfLocalizations.map((l) => MapEntry(l.code, l.message)),
      );

    return _localizedStrings.isNotEmpty;
  }

  /// Translates `<code>_<SUFFIX>` (e.g. `HOME_BENEFICIARY_LABEL_POLIO`), so a
  /// label can differ by project type. There is deliberately no fallback to
  /// [code]: a missing message shows the suffixed code itself, so a string
  /// that wasn't uploaded is visible. Only an empty [suffix] uses [code].
  ///
  /// The suffix is upper-cased and every run of characters outside
  /// `[A-Z0-9]` becomes `_`, so `MR-DN` looks up `<code>_MR_DN`: localization
  /// codes are upserted as plain `[A-Z0-9_]` identifiers.
  String translateWithSuffix(String code, String? suffix) {
    final normalized = suffix
        ?.trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (normalized == null || normalized.isEmpty) return translate(code);
    return translate('${code}_$normalized');
  }

  String translate(String localizedValues) {
    final loaded = _messagesByCode[localizedValues];
    if (loaded != null) return loaded;
    final fallback = _preLoginEnglishFallbacks[localizedValues];
    if (fallback != null) return fallback;
    return localizedValues;
  }
}
