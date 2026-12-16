import 'package:auto_route/auto_route.dart';
import 'package:digit_forms_engine/blocs/forms/forms.dart';
import 'package:digit_forms_engine/json_forms.dart';
import 'package:digit_forms_engine/router/forms_router.gm.dart';
import 'package:digit_forms_engine/widgets/back_header/back_navigation_help_header.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/enum/app_enums.dart';
import 'package:digit_ui_components/theme/ComponentTheme/checkbox_theme.dart';
import 'package:digit_ui_components/widgets/atoms/digit_info_card.dart';
import 'package:digit_ui_components/widgets/atoms/digit_tag.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/atoms/label_value_list.dart';
import 'package:digit_ui_components/widgets/atoms/pop_up_card.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:digit_ui_components/widgets/molecules/label_value_summary.dart';
import 'package:digit_ui_components/widgets/molecules/show_pop_up.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../widgets/localized.dart';
import '../helper/form_builder_helper.dart';
import '../helper/validator_helper.dart';
import '../models/property_schema/property_schema.dart';
import '../models/schema_object/schema_object.dart';
import '../telemetry/forms_engine_events.dart';
import '../utils/gps_warmup.dart';
import '../utils/screen_protection_manager.dart';
import '../utils/utils.dart';
import '../widgets/multi_entity_tab_view.dart';

@RoutePage()
class FormsRenderPage extends LocalizedStatefulWidget {
  final String pageName;
  final Map<String, dynamic>? defaultValues;
  final String currentSchemaKey;
  final List<Map<String, Widget>>? customComponents;
  final bool isSummary;
  final bool isEdit;
  final Map<String, dynamic>? navigationParams;
  final void Function({Map<String, dynamic>? popupData})? onSecondaryAction;

  const FormsRenderPage({
    super.key,
    super.appLocalizations,
    @QueryParam() this.currentSchemaKey = '',
    @PathParam() required this.pageName,
    @QueryParam() this.isEdit = false,
    this.customComponents,
    this.defaultValues,
    this.navigationParams,
    @QueryParam() this.isSummary = false,
    this.onSecondaryAction,
  });

  @override
  State<FormsRenderPage> createState() => _FormsRenderPageState();
}

class _FormsRenderPageState extends LocalizedState<FormsRenderPage> {
  bool _hasInitializedProtection = false;
  bool _isSubmitting = false;
  bool _gpsWarmupChecked = false;
  bool _holdsGpsWarmup = false;

  /// GlobalKey to access MultiEntityTabViewState for programmatic tab navigation
  final GlobalKey<MultiEntityTabViewState> _multiEntityTabKey =
      GlobalKey<MultiEntityTabViewState>();

  /// Unique identifier for this form page instance in the protection manager
  String get _protectionPageId =>
      'form_${widget.currentSchemaKey}_${widget.pageName}';

  @override
  void initState() {
    super.initState();
    // Register with protection manager with initial false state
    // Will be updated once we know the actual preventScreenCapture value from schema
    ScreenProtectionManager().registerPage(_protectionPageId, false);
  }

  @override
  void dispose() {
    // Unregister from protection manager
    ScreenProtectionManager().unregisterPage(_protectionPageId);
    if (_holdsGpsWarmup) GpsWarmup.instance.release();
    super.dispose();
  }

  /// Starts high-accuracy GPS as soon as a form with a location field opens,
  /// so the fix has converged by the time that field is reached. Every page
  /// route holds it, so it stays on until the whole form is closed.
  void _warmGpsIfNeeded(SchemaObject schemaObject) {
    if (_gpsWarmupChecked) return;
    _gpsWarmupChecked = true;
    if (GpsWarmup.schemaHasLocationField(schemaObject)) {
      _holdsGpsWarmup = true;
      GpsWarmup.instance.acquire();
    }
  }

  /// Reports a tap on one of [page]'s buttons when its `analytics` block
  /// tracks it (see [FormsEngineEvents]). [pageName] defaults to this page.
  void _pageButtonTapped(PropertySchema? page, String button,
      {String? pageName}) {
    FormsEngineEvents.pageButtonTapped(
      analytics: page?.analytics,
      page: pageName ?? widget.pageName,
      button: button,
    );
  }

  /// Update screen protection based on the current page's preventScreenCapture flag
  void _updateScreenProtection(bool? preventScreenCapture) {
    // Update the protection manager with the actual protection requirement
    ScreenProtectionManager()
        .updatePageProtection(_protectionPageId, preventScreenCapture == true);
    _hasInitializedProtection = true;
  }

  /// Resolves a page-level label: translates, then applies named placeholders.
  String _resolvePageLabel(PropertySchema schema) {
    final translated = localizations.translate(schema.label!);
    final phs = schema.labelPlaceHolders;
    if (phs == null || phs.isEmpty) return translated;
    return _applyPlaceHolders(translated, phs);
  }

  /// Resolves a page-level description: translates, then applies named placeholders.
  String _resolvePageDescription(PropertySchema schema) {
    final translated = localizations.translate(schema.description!);
    final phs = schema.descriptionPlaceHolders;
    if (phs == null || phs.isEmpty) return translated;
    return _applyPlaceHolders(translated, phs);
  }

  /// Pin tag under the page description naming where the form applies, e.g.
  /// the boundary a missed place is added under. Set by
  /// `conditions.headerTag` on the page; `{{navigation.<key>}}` is resolved
  /// and the value translated, so a boundary code shows its name. Nothing is
  /// shown when it resolves to empty or stays unresolved.
  List<Widget> _buildHeaderTag(PropertySchema schema) {
    final template = schema.conditions?['headerTag'];
    if (template is! String || template.trim().isEmpty) return const [];
    final value = _resolvePlaceholderValue(template).trim();
    if (value.isEmpty || value.contains('{{')) return const [];
    final colors = Theme.of(context).colorTheme;
    return [
      const SizedBox(height: spacer2),
      Tag(
        label: localizations.translate(value),
        type: TagType.monochrome,
        isIcon: true,
        isStroke: true,
        borderColor: colors.primary.primary2,
        customIcon: Icon(
          Icons.location_on_outlined,
          size: spacer4,
          color: colors.primary.primary2,
        ),
        customTextStyle: Theme.of(context)
            .digitTextTheme(context)
            .bodyS
            .copyWith(color: colors.primary.primary2),
      ),
    ];
  }

  /// Replaces `{KEY}` tokens with resolved placeholder values.
  String _applyPlaceHolders(String text, List<LabelPlaceHolder> placeholders) {
    String result = text;
    for (final ph in placeholders) {
      final resolved = _resolvePlaceholderValue(ph.value);
      result = result.replaceAll('{${ph.key}}', resolved);
    }
    return result;
  }

  /// Resolves `{{navigation.fieldName}}` from widget.navigationParams
  /// and defaultValues Provider.
  String _resolvePlaceholderValue(String template) {
    final regex = RegExp(r'\{\{\s*navigation\.(.+?)\s*\}\}');
    return template.replaceAllMapped(regex, (match) {
      final fieldName = match.group(1)!;
      final navParams = widget.navigationParams;

      if (navParams != null && navParams.containsKey(fieldName)) {
        return navParams[fieldName]?.toString() ?? '';
      }

      if (navParams != null) {
        final nested = navParams['navigation'];
        if (nested is Map && nested.containsKey(fieldName)) {
          return nested[fieldName]?.toString() ?? '';
        }
      }

      try {
        final defaultValues = context.read<Map<String, dynamic>>();
        if (defaultValues.containsKey(fieldName)) {
          return defaultValues[fieldName]?.toString() ?? '';
        }
      } catch (_) {}

      return match.group(0)!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<FormsBloc, FormsState>(
        builder: (context, state) {
          final schemaObject = state.cachedSchemas[widget.currentSchemaKey];
          if (schemaObject == null) {
            return const Center(child: CircularProgressIndicator());
          }

          _warmGpsIfNeeded(schemaObject);

          if (widget.isSummary) {
            return _buildSummaryPage(context, schemaObject);
          }

          final schema = schemaObject.pages[widget.pageName];

          // Update screen protection based on current page's preventScreenCapture flag (only once)
          if (!_hasInitializedProtection) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _updateScreenProtection(schema?.preventScreenCapture);
            });
          }

          if (schema == null) {
            return const Center(child: Text('Form not found'));
          }

          final index =
              schemaObject.pages.keys.toList().indexOf(widget.pageName);
          final showcaseKeys = <GlobalKey>[];

          // Register pages for cross-page validation
          registerPagesForValidation(
              widget.currentSchemaKey, schemaObject.pages);

          // Register navigation params for dynamic validation values
          if (widget.navigationParams != null) {
            registerNavigationParams(
                widget.currentSchemaKey, widget.navigationParams!);
          }

          // Check if this page should render as multi-entity tabs
          if (schema.multiEntityConfig != null) {
            return _buildMultiEntityTabPage(context, schema, schemaObject);
          }

          return Provider<Map<String, dynamic>>.value(
            value: widget.defaultValues ?? {},
            child: ReactiveFormBuilder(
                form: () => fb.group(
                      JsonForms.getFormControls(
                        schema,
                        defaultValues: widget.defaultValues ?? {},
                        schemaKey: widget.currentSchemaKey,
                        navigationParams: widget.navigationParams,
                      ),
                    ),
                builder: (context, formGroup, child) {
                  return ScrollableContent(
                    enableFixedDigitButton: true,
                    header: const Column(
                      children: [
                        // No top inset: the header widget already carries
                        // spacer4 top/bottom, so this matches the back button
                        // placement on the template (flow-builder) screens,
                        // which sit at 16dp from both the app bar and the left
                        // edge. The left/right spacer2 plus the widget's own
                        // spacer2 gives the same 16dp gutter.
                        Padding(
                          padding: EdgeInsets.only(
                            left: spacer2,
                            right: spacer2,
                          ),
                          child: BackNavigationHelpHeaderWidget(
                            showBackNavigation: true,
                          ),
                        ),
                        SizedBox.shrink()
                      ],
                    ),
                    footer: DigitCard(
                      margin: const EdgeInsets.only(top: spacer2),
                      children: [
                        ReactiveFormConsumer(
                          builder: (context, formGroup, child) => DigitButton(
                            label: (index) < schemaObject.pages.length - 1
                                ? localizations
                                    .translate(schema.actionLabel ?? 'Next')
                                : localizations
                                    .translate(schema.actionLabel ?? 'Submit'),
                            onPressed: () async {
                              // Prevent multiple simultaneous submissions
                              if (_isSubmitting) return;

                              // Set flag synchronously FIRST to block rapid taps
                              _isSubmitting = true;

                              _pageButtonTapped(
                                schema,
                                index < schemaObject.pages.length - 1
                                    ? FormsEngineEvents.next
                                    : FormsEngineEvents.submit,
                              );

                              // Then update UI
                              setState(() {});

                              // Add small delay to allow custom component to update schema data
                              await Future.delayed(
                                  const Duration(milliseconds: 200));

                              // 1. Get visible keys only for validation (skip hidden fields and fields with visibility conditions)
                              // Note: hidden+includeInForm fields are excluded from validation here
                              // but are still captured by JsonForms.getFormValues() for data submission
                              final currentKeys = schema.properties?.entries
                                      .where((entry) {
                                        final isStaticHidden =
                                            isHidden(entry.value);

                                        // Check if field is hidden by visibility condition
                                        final hasDynamicVisibility =
                                            entry.value.visibilityCondition !=
                                                null;
                                        bool isDynamicallyHidden = false;

                                        if (hasDynamicVisibility) {
                                          final formState =
                                              context.read<FormsBloc>().state;
                                          final currentPageKey =
                                              widget.pageName;
                                          final currentSchemaKey =
                                              widget.currentSchemaKey;

                                          final values =
                                              buildVisibilityEvaluationContext(
                                            currentPageKey: currentPageKey,
                                            currentForm: formGroup,
                                            pages: formState
                                                .cachedSchemas[
                                                    currentSchemaKey]!
                                                .pages,
                                            navigationParams:
                                                widget.navigationParams,
                                          );

                                          isDynamicallyHidden =
                                              !evaluateVisibilityExpression(
                                            entry.value.visibilityCondition!
                                                .expression,
                                            values,
                                          );
                                        }

                                        final isVisible = !isStaticHidden &&
                                            !isDynamicallyHidden;
                                        return isVisible;
                                      })
                                      .map((entry) => entry.key)
                                      // Filter out keys that don't have a corresponding form control
                                      .where((key) => formGroup.contains(key))
                                      .toList() ??
                                  [];

                              // 2. Mark all visible controls as touched and revalidate
                              for (final key in currentKeys) {
                                final control = formGroup.control(key);
                                control.markAsTouched();
                                // control.updateValueAndValidity();
                              }

                              // Build a display list of currently-invalid
                              // fields so the toast can name them instead of
                              // the generic "please fill required fields"
                              // — a delivery-team scan on the wrong page
                              // would otherwise leave the user guessing
                              // which field is blocking submit.
                              List<String> collectInvalidLabels() {
                                final labels = <String>[];
                                for (final key in currentKeys) {
                                  final control = formGroup.control(key);
                                  if (control.errors.isEmpty && control.valid) {
                                    continue;
                                  }
                                  final prop = schema.properties?[key];
                                  final raw = prop?.label ??
                                      prop?.innerLabel ??
                                      key;
                                  final translated =
                                      localizations.translate(raw);
                                  labels.add(translated == raw &&
                                          raw != key
                                      ? raw
                                      : translated);
                                }
                                return labels;
                              }

                              String buildValidationToast() {
                                final labels = collectInvalidLabels();
                                final base = localizations.translate(
                                    'CORE_COMMON_VALIDATION_ERROR');
                                final prefix =
                                    base == 'CORE_COMMON_VALIDATION_ERROR'
                                        ? 'Please fill required fields'
                                        : base;
                                if (labels.isEmpty) return prefix;
                                return '$prefix: ${labels.join(", ")}';
                              }

                              final hasErrors = currentKeys.any((key) {
                                final control = formGroup.control(key);
                                return control.errors.isNotEmpty;
                              });

                              if (hasErrors) {
                                // Surface the failure — without this, the
                                // button silently rejects and the user is
                                // left wondering why nothing happened. The
                                // per-field error text still renders on
                                // each invalid widget (all controls were
                                // just markAsTouched'd above); the toast
                                // is the app-wide "we heard you, but the
                                // form isn't ready" signal.
                                Toast.showToast(
                                  context,
                                  message: buildValidationToast(),
                                  type: ToastType.error,
                                );
                                _isSubmitting = false;
                                setState(() {});
                                return;
                              }

                              // 3. Check validity of just the visible controls
                              final isCurrentPageValid = currentKeys
                                  .every((key) => formGroup.control(key).valid);

                              if (!isCurrentPageValid) {
                                Toast.showToast(
                                  context,
                                  message: buildValidationToast(),
                                  type: ToastType.error,
                                );
                                _isSubmitting = false;
                                setState(() {});
                                return;
                              }

                              // 4. Proceed with value extraction and state update
                              final values = JsonForms.getFormValues(
                                formGroup,
                                schema,
                              );

                              // Update existing properties and add entity-specific fields
                              final updatedProperties =
                                  Map<String, PropertySchema>.from(
                                schema.properties?.map(
                                      (key, prop) => values.containsKey(key)
                                          ? MapEntry(
                                              key,
                                              prop.copyWith(
                                                value: values[key],
                                              ),
                                            )
                                          : MapEntry(key, prop),
                                    ) ??
                                    {},
                              );

                              // Add entity-specific fields (e.g., fieldName_item_0) that aren't in the schema
                              for (final entry in values.entries) {
                                if (entry.key.contains('_item_') &&
                                    !updatedProperties.containsKey(entry.key)) {
                                  // Create a minimal property schema for the entity-specific field
                                  updatedProperties[entry.key] = PropertySchema(
                                    type: PropertySchemaType.string,
                                    value: entry.value,
                                    hidden: true,
                                    // Hide from UI rendering
                                    includeInForm: true, // Include in form data
                                  );
                                }
                              }

                              final updatedPropertySchema = schema.copyWith(
                                properties: updatedProperties,
                              );

                              context.read<FormsBloc>().add(
                                    FormsUpdateEvent(
                                      schemaKey: widget.currentSchemaKey,
                                      schema: schemaObject.copyWith(
                                        pages: Map.fromEntries(
                                          schemaObject.pages.entries.map(
                                            (entry) => MapEntry(
                                              entry.key,
                                              entry.key == widget.pageName
                                                  ? updatedPropertySchema
                                                  : entry.value,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );

                              final currentPage =
                                  schemaObject.pages.entries.elementAt(index);

                              // Check submitCondition - if true, submit form directly
                              final submitCondition =
                                  currentPage.value.submitCondition;
                              if (submitCondition != null) {
                                final submitEvalContext =
                                    buildVisibilityEvaluationContext(
                                  currentPageKey: widget.pageName,
                                  currentForm: formGroup,
                                  pages: schemaObject.pages,
                                  navigationParams: widget.navigationParams,
                                );
                                // Add isEdit to context
                                submitEvalContext['isEdit'] = widget.isEdit;

                                final shouldSubmit =
                                    evaluateVisibilityExpression(
                                  submitCondition.expression,
                                  submitEvalContext,
                                );

                                if (shouldSubmit) {
                                  context.read<FormsBloc>().add(
                                      FormsSubmitEvent(
                                          isEdit: widget.isEdit,
                                          schemaKey: widget.currentSchemaKey));
                                  // Pop all form pages
                                  context.router.popUntil((route) {
                                    return route.settings.name !=
                                        FormsRenderRoute.name;
                                  });
                                  return;
                                }
                              }

                              final conditionalNavigateList =
                                  currentPage.value.conditionalNavigateTo;

                              // Evaluate conditionalNavigateTo (if present)
                              if (conditionalNavigateList != null) {
                                for (final conditionItem
                                    in conditionalNavigateList) {
                                  final condition = conditionItem.condition;
                                  final navigateTo = conditionItem.navigateTo;

                                  final formState =
                                      context.read<FormsBloc>().state;
                                  final currentPageKey = widget.pageName;

                                  final currentSchemaKey =
                                      widget.currentSchemaKey;

                                  final values =
                                      buildVisibilityEvaluationContext(
                                    currentPageKey: currentPageKey,
                                    currentForm: formGroup,
                                    pages: formState
                                        .cachedSchemas[currentSchemaKey]!.pages,
                                    navigationParams: widget.navigationParams,
                                  );

                                  // Evaluate condition - use direct isEdit check for isEdit conditions
                                  // since FormulaParser doesn't handle dot notation well
                                  bool isConditionTrue;
                                  if (condition == 'isEdit == true' ||
                                      condition ==
                                          'navigation.isEdit == true') {
                                    isConditionTrue = widget.isEdit == true;
                                  } else if (condition == 'isEdit == false' ||
                                      condition ==
                                          'navigation.isEdit == false') {
                                    isConditionTrue = widget.isEdit == false;
                                  } else {
                                    isConditionTrue = evaluateSingleCondition(
                                        condition, values);
                                  }

                                  if (isConditionTrue) {
                                    final targetPageName =
                                        navigateTo.name as String?;
                                    final targetPageType =
                                        navigateTo.type as String?;

                                    // Handle form navigation
                                    if (targetPageName != null &&
                                        targetPageType == 'form') {
                                      context.router.push(FormsRenderRoute(
                                        isEdit: widget.isEdit,
                                        customComponents:
                                            widget.customComponents,
                                        currentSchemaKey:
                                            widget.currentSchemaKey,
                                        pageName: targetPageName,
                                        defaultValues: widget.defaultValues,
                                        navigationParams:
                                            widget.navigationParams,
                                      ));
                                      _isSubmitting = false;
                                      return; // Skip default logic
                                    }

                                    // Handle direct form submission (skip remaining pages)
                                    if (targetPageType == 'submit') {
                                      final contextValue =
                                          buildVisibilityEvaluationContext(
                                        currentPageKey: currentPageKey,
                                        currentForm: formGroup,
                                        pages: schemaObject.pages,

                                        /// TODO: fix hardcode not null condition
                                      );
                                      if (schema.showAlertPopUp != null) {
                                        showCustomPopup(
                                          context: context,
                                          builder: (BuildContext ctx) => Popup(
                                              title: localizations.translate(
                                                  _resolveAlertTemplate(
                                                template: schema
                                                    .showAlertPopUp!.title,
                                                conditions: schema
                                                    .showAlertPopUp?.conditions,
                                                contextValues: contextValue,
                                                conditionTemplate: (condition) =>
                                                    condition.title,
                                              )!),
                                              description: localizations
                                                  .translate(
                                                      _resolveAlertTemplate(
                                                            template:
                                                                translateIfPresent(
                                                              schema
                                                                  .showAlertPopUp
                                                                  ?.description,
                                                              localizations,
                                                            ),
                                                            conditions: schema
                                                                .showAlertPopUp
                                                                ?.conditions,
                                                            contextValues:
                                                                contextValue,
                                                            conditionTemplate:
                                                                (condition) =>
                                                                    condition
                                                                        .description,
                                                          ) ??
                                                          ""),

                                              /// FIXME: need to send null as empty string will take space
                                              actions: [
                                                DigitButton(
                                                    label: localizations
                                                        .translate(schema
                                                            .showAlertPopUp!
                                                            .primaryActionLabel),
                                                    onPressed: () {
                                                      _pageButtonTapped(
                                                          schema, FormsEngineEvents.alertPrimary);
                                                      context
                                                          .read<FormsBloc>()
                                                          .add(FormsSubmitEvent(
                                                              isEdit:
                                                                  widget.isEdit,
                                                              schemaKey: widget
                                                                  .currentSchemaKey));
                                                      // Pop all form pages (FormsRenderRoute)
                                                      Navigator.of(
                                                        ctx,
                                                        rootNavigator: true,
                                                      ).pop();
                                                      context.router
                                                          .popUntil((route) {
                                                        return route.settings
                                                                .name !=
                                                            FormsRenderRoute
                                                                .name;
                                                      });
                                                    },
                                                    type:
                                                        DigitButtonType.primary,
                                                    size:
                                                        DigitButtonSize.large),
                                                DigitButton(
                                                    label: localizations
                                                        .translate(schema
                                                            .showAlertPopUp!
                                                            .secondaryActionLabel),
                                                    onPressed: () {
                                                      _pageButtonTapped(
                                                          schema, FormsEngineEvents.alertSecondary);
                                                      Navigator.of(
                                                        ctx,
                                                        rootNavigator: true,
                                                      ).pop();
                                                      _isSubmitting = false;
                                                      setState(() {});
                                                    },
                                                    type: DigitButtonType
                                                        .secondary,
                                                    size: DigitButtonSize.large)
                                              ]),
                                        ).then((_) {
                                          // Reset flag if popup dismissed without submitting
                                          // (e.g. tapping outside the popup)
                                          if (_isSubmitting) {
                                            _isSubmitting = false;
                                            setState(() {});
                                          }
                                        });
                                        return; // Skip default logic
                                      } else {
                                        context.read<FormsBloc>().add(
                                            FormsSubmitEvent(
                                                isEdit: widget.isEdit,
                                                schemaKey:
                                                    widget.currentSchemaKey));
                                        // Pop all form pages (FormsRenderRoute)

                                        /// FIXME: NOT BACKWARD COMPATIBLE
                                        context.router.popUntil((route) {
                                          return route.settings.name !=
                                              FormsRenderRoute.name;
                                        });
                                        return; // Skip default logic
                                      }
                                      // context.read<FormsBloc>().add(
                                      //     FormsSubmitEvent(
                                      //         isEdit: widget.isEdit,
                                      //         schemaKey:
                                      //             widget.currentSchemaKey));
                                      // // Pop all form pages
                                      // context.router.popUntil((route) {
                                      //   return route.settings.name !=
                                      //       FormsRenderRoute.name;
                                      // });
                                      // return; // Skip default logic
                                    }
                                  }
                                }
                              }

                              final pages = schemaObject.pages;
                              final currentPageKey =
                                  pages.entries.elementAt(index).key;
                              final currentOrder =
                                  pages[currentPageKey]?.order ?? 0;

// Find the next page with an integer order > currentOrder.floor()
// Skip all-hidden pages — those exist only for the summary/submission
// payload and shouldn't be navigated to in the form flow.
                              final nextPageEntry = pages.entries.where((e) {
                                final order = e.value.order;
                                if (order == null ||
                                    order <= currentOrder ||
                                    order % 1 != 0) return false;
                                final props = e.value.properties?.values;
                                if (props == null || props.isEmpty) return false;
                                return props.any((p) => p.hidden != true);
                              }).toList()
                                ..sort((a, b) =>
                                    a.value.order!.compareTo(b.value.order!));

                              if (nextPageEntry.isNotEmpty) {
                                context.router.push(FormsRenderRoute(
                                    isEdit: widget.isEdit,
                                    customComponents: widget.customComponents,
                                    currentSchemaKey: widget.currentSchemaKey,
                                    pageName: nextPageEntry.first.key,
                                    defaultValues: widget.defaultValues,
                                    navigationParams: widget.navigationParams));
                                _isSubmitting = false;
                              } else {
                                if (schemaObject.summary) {
                                  context.router.push(FormsRenderRoute(
                                      customComponents: widget.customComponents,
                                      currentSchemaKey: widget.currentSchemaKey,
                                      pageName: '',
                                      isEdit: widget.isEdit,
                                      isSummary: true,
                                      defaultValues: widget.defaultValues,
                                      navigationParams:
                                          widget.navigationParams));
                                  _isSubmitting = false;
                                } else {
                                  final contextValue =
                                      buildVisibilityEvaluationContext(
                                    currentPageKey: currentPageKey,
                                    currentForm: formGroup,
                                    pages: schemaObject.pages,

                                    /// TODO: fix hardcode not null condition
                                  );
                                  if (schema.showAlertPopUp != null) {
                                    showCustomPopup(
                                      context: context,
                                      builder: (BuildContext ctx) => Popup(
                                          title: localizations.translate(
                                              _resolveAlertTemplate(
                                            template:
                                                schema.showAlertPopUp!.title,
                                            conditions: schema
                                                .showAlertPopUp?.conditions,
                                            contextValues: contextValue,
                                            conditionTemplate: (condition) =>
                                                condition.title,
                                          )!),
                                          description: localizations.translate(
                                              _resolveAlertTemplate(
                                                    template: translateIfPresent(
                                                      schema.showAlertPopUp
                                                          ?.description,
                                                      localizations,
                                                    ),
                                                    conditions: schema
                                                        .showAlertPopUp
                                                        ?.conditions,
                                                    contextValues: contextValue,
                                                    conditionTemplate:
                                                        (condition) => condition
                                                            .description,
                                                  ) ??
                                                  ""),

                                          /// FIXME: need to send null as empty string will take space
                                          actions: [
                                            DigitButton(
                                                label: localizations.translate(
                                                    schema.showAlertPopUp!
                                                        .primaryActionLabel),
                                                onPressed: () {
                                                  _pageButtonTapped(
                                                      schema, FormsEngineEvents.alertPrimary);
                                                  context.read<FormsBloc>().add(
                                                      FormsSubmitEvent(
                                                          isEdit: widget.isEdit,
                                                          schemaKey: widget
                                                              .currentSchemaKey));
                                                  // Pop all form pages (FormsRenderRoute)
                                                  Navigator.of(
                                                    ctx,
                                                    rootNavigator: true,
                                                  ).pop();
                                                  context.router
                                                      .popUntil((route) {
                                                    return route
                                                            .settings.name !=
                                                        FormsRenderRoute.name;
                                                  });
                                                },
                                                type: DigitButtonType.primary,
                                                size: DigitButtonSize.large),
                                            DigitButton(
                                                label: localizations.translate(
                                                    schema.showAlertPopUp!
                                                        .secondaryActionLabel),
                                                onPressed: () {
                                                  _pageButtonTapped(
                                                      schema, FormsEngineEvents.alertSecondary);
                                                  Navigator.of(
                                                    ctx,
                                                    rootNavigator: true,
                                                  ).pop();
                                                  _isSubmitting = false;
                                                  setState(() {});
                                                },
                                                type: DigitButtonType.secondary,
                                                size: DigitButtonSize.large)
                                          ]),
                                    ).then((_) {
                                      // Reset flag if popup dismissed without submitting
                                      // (e.g. tapping outside the popup)
                                      if (_isSubmitting) {
                                        _isSubmitting = false;
                                        setState(() {});
                                      }
                                    });
                                  } else {
                                    context.read<FormsBloc>().add(
                                        FormsSubmitEvent(
                                            isEdit: widget.isEdit,
                                            schemaKey:
                                                widget.currentSchemaKey));
                                    // Pop all form pages (FormsRenderRoute)

                                    /// FIXME: NOT BACKWARD COMPATIBLE
                                    context.router.popUntil((route) {
                                      return route.settings.name !=
                                          FormsRenderRoute.name;
                                    });
                                  }
                                }
                              }
                            },
                            type: DigitButtonType.primary,
                            size: DigitButtonSize.large,
                            mainAxisSize: MainAxisSize.max,
                          ),
                        ),
                        if (schema.secondaryActionLabel != null &&
                            widget.onSecondaryAction != null)
                          Padding(
                            padding: const EdgeInsets.only(top: spacer1),
                            child: DigitButton(
                              label: localizations
                                  .translate(schema.secondaryActionLabel!),
                              onPressed: () {
                                _pageButtonTapped(schema, FormsEngineEvents.secondary);
                                if (schema.showSecondaryAlertPopUp != null) {
                                  _showSecondaryAlertPopUp(
                                    context,
                                    schema,
                                    localizations,
                                    widget.onSecondaryAction!,
                                  );
                                } else {
                                  widget.onSecondaryAction!();
                                }
                              },
                              type: DigitButtonType.tertiary,
                              size: DigitButtonSize.large,
                              mainAxisSize: MainAxisSize.max,
                            ),
                          ),
                      ],
                    ),
                    children: [
                      if (_hasDisplayOnlyProperties(schema)) ...[
                        _buildDisplayOnlyCard(context, schema),
                        const SizedBox(
                          height: spacer4,
                        )
                      ],
                      if (schema.showLabelOutsideCard == true &&
                          schema.label != null) ...[
                        Padding(
                          // 16dp below the heading so the card sits at the
                          // same distance as on screens that render their
                          // heading inside the card, and as on the template
                          // screens. This was spacer1, leaving the title
                          // almost touching the card.
                          padding: const EdgeInsets.only(
                              left: spacer4, right: spacer4, bottom: spacer4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _resolvePageLabel(schema),
                                style: Theme.of(context)
                                    .digitTextTheme(context)
                                    .headingXl
                                    .copyWith(
                                        color: Theme.of(context)
                                            .colorTheme
                                            .primary
                                            .primary2),
                              ),
                              if (schema.description != null &&
                                  translateIfPresent(schema.description,
                                          localizations) !=
                                      null &&
                                  _resolvePageDescription(schema)
                                      .trim()
                                      .isNotEmpty) ...[
                                const SizedBox(height: spacer2),
                                Text(
                                  _resolvePageDescription(schema),
                                  style: Theme.of(context)
                                      .digitTextTheme(context)
                                      .bodyS
                                      .copyWith(
                                          color: Theme.of(context)
                                              .colorTheme
                                              .text
                                              .secondary),
                                ),
                              ],
                              ..._buildHeaderTag(schema),
                            ],
                          ),
                        ),
                      ],
                      if (schema.showLabelOutsideCard != true ||
                          _hasMainCardFields(
                              _excludeSeparateCardFields(schema))) ...[
                        DigitCard(
                          margin: const EdgeInsets.symmetric(
                            horizontal: spacer4,
                          ),
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: MediaQuery.of(context).size.width,
                                  height: 0,
                                ),
                                if (schema.showLabelOutsideCard != true &&
                                    schema.label != null) ...[
                                  Text(
                                    _resolvePageLabel(schema),
                                    style: Theme.of(context)
                                        .digitTextTheme(context)
                                        .headingXl
                                        .copyWith(
                                            color: Theme.of(context)
                                                .colorTheme
                                                .primary
                                                .primary2),
                                  ),
                                  if (schema.description != null &&
                                      translateIfPresent(schema.description,
                                              localizations) !=
                                          null &&
                                      _resolvePageDescription(schema)
                                          .trim()
                                          .isNotEmpty) ...[
                                    const SizedBox(
                                      height: spacer1,
                                    ),
                                    Text(
                                      _resolvePageDescription(schema),
                                      style: Theme.of(context)
                                          .digitTextTheme(context)
                                          .bodyS
                                          .copyWith(
                                              color: Theme.of(context)
                                                  .colorTheme
                                                  .text
                                                  .secondary),
                                    ),
                                  ],
                                  ..._buildHeaderTag(schema),
                                  if (schema.conditions?['infoCardText'] !=
                                      null) ...[
                                    const SizedBox(height: spacer2),
                                    InfoCard(
                                      type: InfoType.info,
                                      title: localizations
                                          .translate('CORE_COMMON_INFO'),
                                      description: localizations.translate(
                                        schema.conditions!['infoCardText']
                                            .toString(),
                                      ),
                                      // The copy is already sentence-cased
                                      // server-side and spans two sentences;
                                      // InfoCard's default transform lowercases
                                      // every word after the first, turning
                                      // "... village. Your GPS location" into
                                      // "... village. your gps location".
                                      capitalizedLetter: false,
                                    ),
                                  ],
                                ],
                              ],
                            ),
                            JsonForms(
                              propertySchema: _excludeCardGroupFields(
                                  _excludeSeparateCardFields(schema)),
                              pageName: widget.pageName,
                              currentSchemaKey: widget.currentSchemaKey,
                              childrens: widget.customComponents,
                              navigationParams: widget.navigationParams,
                              defaultValues: const {
                                // 'locality': context.boundary.code,
                              },
                            )
                          ],
                        ),
                      ],
                      if (_cardGroupSchemas(schema) != null)
                        for (final groupSchema
                            in _cardGroupSchemas(schema)!) ...[
                          const SizedBox(height: spacer4),
                          DigitCard(
                            width: double.infinity,
                            margin: const EdgeInsets.symmetric(
                              horizontal: spacer4,
                            ),
                            children: [
                              JsonForms(
                                propertySchema: groupSchema,
                                pageName: widget.pageName,
                                currentSchemaKey: widget.currentSchemaKey,
                                childrens: widget.customComponents,
                                navigationParams: widget.navigationParams,
                                defaultValues: const {},
                              )
                            ],
                          ),
                        ],
                      if (_separateCardFields(schema) != null) ...[
                        const SizedBox(
                          height: spacer4,
                        ),
                        DigitCard(
                          width: double.infinity,
                          margin: const EdgeInsets.symmetric(
                            horizontal: spacer4,
                          ),
                          children: [
                            JsonForms(
                              propertySchema: _separateCardFields(schema)!,
                              pageName: widget.pageName,
                              currentSchemaKey: widget.currentSchemaKey,
                              childrens: widget.customComponents,
                              navigationParams: widget.navigationParams,
                              defaultValues: const {},
                            )
                          ],
                        ),
                      ],
                      const SizedBox(
                        height: spacer2,
                      ),
                      Center(
                        child: Text(
                          'version ${schemaObject.version}',
                          style: Theme.of(context)
                              .digitTextTheme(context)
                              .bodyXS
                              .copyWith(
                                  color: Theme.of(context)
                                      .colorTheme
                                      .text
                                      .disabled),
                        ),
                      )
                    ],
                  );
                }),
          );
        },
      ),
    );
  }

  String? _resolveAlertTemplate({
    required String? template,
    required List<AlertCondition>? conditions,
    required Map<String, dynamic> contextValues,
    required String? Function(AlertCondition condition) conditionTemplate,
  }) {
    if (conditions == null || conditions.isEmpty) {
      return template;
    }

    for (final condition in conditions) {
      final isConditionTrue =
          evaluateSingleCondition(condition.expression, contextValues);

      if (isConditionTrue || condition.expression == "DEFAULT") {
        final selectedTemplate = conditionTemplate(condition);
        return (selectedTemplate?.isNotEmpty == true
                ? selectedTemplate
                : template)
            ?.replaceAll("{value}", localizations.translate(condition.value));
      }
    }

    return template;
  }

  /// Builds a multi-entity tab page for capturing same fields for multiple entities.
  Widget _buildMultiEntityTabPage(
    BuildContext context,
    PropertySchema schema,
    SchemaObject schemaObject,
  ) {
    final config = schema.multiEntityConfig!;

    // Get entities from the source page
    final sourcePage = schemaObject.pages[config.sourcePageKey];
    final sourceFieldValue =
        sourcePage?.properties?[config.sourceFieldKey]?.value;

    // Parse entities (could be List, dot-separated string, etc.)
    final List<dynamic> entities = _parseEntities(sourceFieldValue);

    if (entities.isEmpty) {
      return Scaffold(
        body: Center(
          child: Text(
            localizations.translate('No entities selected'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }

    final index = schemaObject.pages.keys.toList().indexOf(widget.pageName);

    return Scaffold(
      body: Provider<Map<String, dynamic>>.value(
        value: widget.defaultValues ?? {},
        child: ReactiveFormBuilder(
          form: () => fb.group(
            _buildMultiEntityFormControls(schema, entities),
          ),
          builder: (context, formGroup, child) {
            return ScrollableContent(
              enableFixedDigitButton: true,
              header: const Column(
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      left: spacer2,
                      right: spacer2,
                    ),
                    child: BackNavigationHelpHeaderWidget(
                      showBackNavigation: true,
                    ),
                  ),
                  SizedBox.shrink()
                ],
              ),
              footer: DigitCard(
                margin: const EdgeInsets.only(top: spacer2),
                children: [
                  ReactiveFormConsumer(
                    builder: (context, formGroup, child) => DigitButton(
                      label: (index) < schemaObject.pages.length - 1
                          ? localizations
                              .translate(schema.actionLabel ?? 'Next')
                          : localizations
                              .translate(schema.actionLabel ?? 'Submit'),
                      onPressed: () async {
                        // Prevent multiple simultaneous submissions
                        if (_isSubmitting) return;

                        // Set flag synchronously FIRST to block rapid taps
                        _isSubmitting = true;

                        _pageButtonTapped(
                          schema,
                          index < schemaObject.pages.length - 1
                              ? FormsEngineEvents.next
                              : FormsEngineEvents.submit,
                        );

                        // Then update UI
                        setState(() {});

                        // Add small delay to allow custom component to update schema data
                        await Future.delayed(const Duration(milliseconds: 200));

                        // Mark all controls as touched
                        formGroup.markAllAsTouched();

                        if (!formGroup.valid) {
                          // Find the first tab with errors
                          int? firstErrorTabIndex;
                          for (int i = 0; i < entities.length; i++) {
                            final entitySuffix = '_item_$i';
                            final hasErrorInTab =
                                formGroup.controls.entries.any(
                              (entry) =>
                                  entry.key.endsWith(entitySuffix) &&
                                  entry.value.errors.isNotEmpty,
                            );
                            if (hasErrorInTab) {
                              firstErrorTabIndex = i;
                              break;
                            }
                          }

                          // Navigate to the tab with errors
                          if (firstErrorTabIndex != null) {
                            _multiEntityTabKey.currentState
                                ?.goToTab(firstErrorTabIndex);
                          }

                          // Show error toast
                          final errorMessage = localizations
                              .translate('CORE_COMMON_VALIDATION_ERROR');
                          Toast.showToast(
                            context,
                            message:
                                errorMessage == 'CORE_COMMON_VALIDATION_ERROR'
                                    ? 'CORE_COMMON_VALIDATION_ERROR'
                                    : errorMessage,
                            type: ToastType.error,
                          );

                          _isSubmitting = false;
                          setState(() {});
                          return;
                        }

                        // Extract values and update schema
                        final values =
                            JsonForms.getFormValues(formGroup, schema);

                        // Update existing properties and add entity-specific fields
                        final updatedProperties =
                            Map<String, PropertySchema>.from(
                          schema.properties?.map(
                                (key, prop) => values.containsKey(key)
                                    ? MapEntry(
                                        key,
                                        prop.copyWith(
                                          value: values[key],
                                        ),
                                      )
                                    : MapEntry(key, prop),
                              ) ??
                              {},
                        );

                        // Add entity-specific fields (e.g., fieldName_item_0) that aren't in the schema
                        for (final entry in values.entries) {
                          if (entry.key.contains('_item_') &&
                              !updatedProperties.containsKey(entry.key)) {
                            // Create a minimal property schema for the entity-specific field
                            updatedProperties[entry.key] = PropertySchema(
                              type: PropertySchemaType.string,
                              value: entry.value,
                              hidden: true, // Hide from UI rendering
                              includeInForm: true, // Include in form data
                            );
                          }
                        }

                        final updatedPropertySchema = schema.copyWith(
                          properties: updatedProperties,
                        );

                        context.read<FormsBloc>().add(
                              FormsUpdateEvent(
                                schemaKey: widget.currentSchemaKey,
                                schema: schemaObject.copyWith(
                                  pages: Map.fromEntries(
                                    schemaObject.pages.entries.map(
                                      (entry) => MapEntry(
                                        entry.key,
                                        entry.key == widget.pageName
                                            ? updatedPropertySchema
                                            : entry.value,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );

                        // Navigate to next page or submit
                        final pages = schemaObject.pages;
                        final currentPageKey =
                            pages.entries.elementAt(index).key;
                        final currentOrder = pages[currentPageKey]?.order ?? 0;

                        final nextPageEntry = pages.entries.where((e) {
                          final order = e.value.order;
                          return order != null &&
                              order > currentOrder &&
                              order % 1 == 0;
                        }).toList()
                          ..sort((a, b) =>
                              a.value.order!.compareTo(b.value.order!));

                        if (nextPageEntry.isNotEmpty) {
                          context.router.push(FormsRenderRoute(
                            isEdit: widget.isEdit,
                            customComponents: widget.customComponents,
                            currentSchemaKey: widget.currentSchemaKey,
                            pageName: nextPageEntry.first.key,
                            defaultValues: widget.defaultValues,
                            navigationParams: widget.navigationParams,
                          ));
                          _isSubmitting = false;
                        } else {
                          context.read<FormsBloc>().add(
                                FormsSubmitEvent(
                                  isEdit: widget.isEdit,
                                  schemaKey: widget.currentSchemaKey,
                                ),
                              );
                          context.router.popUntil((route) {
                            return route.settings.name != FormsRenderRoute.name;
                          });
                        }
                      },
                      type: DigitButtonType.primary,
                      size: DigitButtonSize.large,
                      mainAxisSize: MainAxisSize.max,
                    ),
                  ),
                  if (schema.secondaryActionLabel != null &&
                      widget.onSecondaryAction != null)
                    Padding(
                      padding: const EdgeInsets.only(top: spacer1),
                      child: DigitButton(
                        label: localizations
                            .translate(schema.secondaryActionLabel!),
                        onPressed: () {
                          _pageButtonTapped(schema, FormsEngineEvents.secondary);
                          if (schema.showSecondaryAlertPopUp != null) {
                            _showSecondaryAlertPopUp(
                              context,
                              schema,
                              localizations,
                              widget.onSecondaryAction!,
                            );
                          } else {
                            widget.onSecondaryAction!();
                          }
                        },
                        type: DigitButtonType.tertiary,
                        size: DigitButtonSize.large,
                        mainAxisSize: MainAxisSize.max,
                      ),
                    ),
                ],
              ),
              children: [
                DigitCard(
                  margin: const EdgeInsets.symmetric(horizontal: spacer2),
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (schema.label != null) ...[
                          Text(
                            _resolvePageLabel(schema),
                            style: Theme.of(context)
                                .digitTextTheme(context)
                                .headingXl
                                .copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          if (schema.description != null) ...[
                            const SizedBox(height: spacer1),
                            Text(
                              _resolvePageDescription(schema),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                          const SizedBox(height: spacer2),
                        ],
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: entities.length == 1
                              ? _buildSingleEntityForm(schema, entities[0])
                              : MultiEntityTabView(
                                  key: _multiEntityTabKey,
                                  schema: schema,
                                  pageName: widget.pageName,
                                  currentSchemaKey: widget.currentSchemaKey,
                                  entities: entities,
                                  customComponents: widget.customComponents,
                                  navigationParams: widget.navigationParams,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Builds a form for a single entity without tabs.
  Widget _buildSingleEntityForm(PropertySchema schema, dynamic entity) {
    // Create a schema with renamed fields for the single entity (index 0)
    final entitySchema = _createSchemaForEntity(schema, 0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(spacer2),
      child: JsonForms(
        propertySchema: entitySchema,
        pageName: widget.pageName,
        currentSchemaKey: widget.currentSchemaKey,
        childrens: widget.customComponents,
        navigationParams: {
          ...?widget.navigationParams,
          'currentEntityIndex': 0,
          'currentEntity': entity,
        },
        defaultValues: widget.defaultValues ?? {},
      ),
    );
  }

  /// Creates a modified schema where field names include the entity index suffix.
  PropertySchema _createSchemaForEntity(
      PropertySchema schema, int entityIndex) {
    final originalProperties = schema.properties ?? {};
    final modifiedProperties = <String, PropertySchema>{};
    final entitySuffix = '_item_$entityIndex';

    for (final entry in originalProperties.entries) {
      final fieldName = entry.key;
      final fieldSchema = entry.value;

      // Skip fields that have any entity suffix (e.g., _item_0, _item_1)
      // These are pre-created entity-specific fields handled separately
      if (RegExp(r'_item_\d+$').hasMatch(fieldName)) {
        // Only include if it matches THIS entity's suffix
        if (fieldName.endsWith(entitySuffix)) {
          modifiedProperties[fieldName] = fieldSchema;
        }
        continue;
      }

      // Skip readonly/hidden fields from renaming
      final shouldRename = fieldSchema.readOnly != true &&
          fieldSchema.hidden != true &&
          !fieldName.startsWith('_') &&
          fieldName != 'id';

      if (shouldRename) {
        // Check if a pre-created field with custom validation exists for this entity
        final targetFieldName = '$fieldName$entitySuffix';
        if (originalProperties.containsKey(targetFieldName)) {
          // Skip - the pre-created field will be added when we iterate to it
          continue;
        } else {
          // Rename field for this entity
          modifiedProperties[targetFieldName] = fieldSchema;
        }
      } else {
        // Keep as-is
        modifiedProperties[fieldName] = fieldSchema;
      }
    }

    return schema.copyWith(properties: modifiedProperties);
  }

  /// Parses entities from various value formats.
  List<dynamic> _parseEntities(dynamic value) {
    if (value == null) return [];

    if (value is List) return value;

    if (value is String && value.contains('.')) {
      return value.split('.').where((s) => s.trim().isNotEmpty).toList();
    }

    if (value is String && value.isNotEmpty) {
      return [value];
    }

    return [];
  }

  /// Builds form controls for all entities (all tabs).
  Map<String, AbstractControl<dynamic>> _buildMultiEntityFormControls(
    PropertySchema schema,
    List<dynamic> entities,
  ) {
    final Map<String, AbstractControl<dynamic>> controls = {};
    final originalProperties = schema.properties ?? {};

    debugPrint(
        'FormsRender: Building form controls for ${entities.length} entities');
    debugPrint(
        'FormsRender: Original properties: ${originalProperties.keys.toList()}');

    // Create controls for each entity
    for (int i = 0; i < entities.length; i++) {
      final entitySuffix = '_item_$i';

      for (final entry in originalProperties.entries) {
        final fieldName = entry.key;
        final fieldSchema = entry.value;

        // Skip fields that have any entity suffix (e.g., _item_0, _item_1)
        // These are pre-created entity-specific fields handled separately
        if (RegExp(r'_item_\d+$').hasMatch(fieldName)) {
          // Only create control if it matches THIS entity's suffix
          if (fieldName.endsWith(entitySuffix) &&
              !controls.containsKey(fieldName) &&  (!isHidden(entry.value) || entry.value.includeInForm == true)) {
            controls[fieldName] = buildFormControl(
              fieldName,
              fieldSchema,
              schema,
              defaultValues: widget.defaultValues,
              schemaKey: widget.currentSchemaKey,
              navigationParams: widget.navigationParams,
            );
            debugPrint(
                'FormsRender: Created control for pre-created field: $fieldName');
          }
          continue;
        }

        // Skip readonly/hidden fields from renaming
        final shouldRename = fieldSchema.readOnly != true &&
            fieldSchema.hidden != true &&
            !fieldName.startsWith('_') &&
            fieldName != 'id';

        if (shouldRename) {
          final suffixedFieldName = '$fieldName$entitySuffix';
          // Check if a pre-created field exists for this entity
          if (originalProperties.containsKey(suffixedFieldName) &&  (!isHidden(entry.value) || entry.value.includeInForm == true)) {
            // Skip - the pre-created field control will be added when we iterate to it
            continue;
          }
          controls[suffixedFieldName] = buildFormControl(
            suffixedFieldName,
            fieldSchema,
            schema,
            defaultValues: widget.defaultValues,
            schemaKey: widget.currentSchemaKey,
            navigationParams: widget.navigationParams,
          );
        } else {
          // Only add once (not per entity)
          if (!controls.containsKey(fieldName) ||  (!isHidden(entry.value) || entry.value.includeInForm == true)) {
            controls[fieldName] = buildFormControl(
              fieldName,
              fieldSchema,
              schema,
              defaultValues: widget.defaultValues,
              schemaKey: widget.currentSchemaKey,
              navigationParams: widget.navigationParams,
            );
          }
        }
      }
    }

    debugPrint('FormsRender: Final controls: ${controls.keys.toList()}');
    return controls;
  }

  Widget _buildSummaryPage(BuildContext context, SchemaObject schemaObject) {
    final shownPages = schemaObject.pages.entries.where((entry) {
      final pageSchema = entry.value;

      final props = pageSchema.properties?.values;
      if (props == null || props.isEmpty) return false;

      // Skip pages where no property can appear on the summary. Mirrors the
      // field-level rule: `includeInSummary: true` explicitly overrides
      // `hidden: true`, so a page whose fields are all hidden but explicitly
      // opted into summary (e.g. a checklist card) still renders.
      final hasSummarizableProp = props.any((p) =>
          p.includeInSummary == true ||
          (p.includeInSummary != false && p.hidden != true));
      if (!hasSummarizableProp) return false;

      return props.any(
          (p) => p.value != null && p.value.toString().trim().isNotEmpty);
    }).toList();

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        // Back-nav from summary: reset the form so the next entry starts
        // fresh (not pre-filled with the just-abandoned values), and pop
        // all form pages off the router so the user lands on the screen
        // that launched the form.
        context
            .read<FormsBloc>()
            .add(FormsClearFormEvent(schemaKey: widget.currentSchemaKey));
        context.router.popUntil((route) {
          return route.settings.name != FormsRenderRoute.name;
        });
      },
      child: ScrollableContent(
        enableFixedDigitButton: true,
        // Same inset as the form pages' back header (no bottom padding), so
        // the gap between Back and the first card matches the previous page.
        header: const Padding(
          padding: EdgeInsets.only(
                      left: spacer2,
                      right: spacer2,
                    ),
          child: BackNavigationHelpHeaderWidget(showBackNavigation: true),
        ),
        footer: DigitCard(
          margin: const EdgeInsets.only(top: spacer2),
          children: [
            DigitButton(
              mainAxisSize: MainAxisSize.max,
              label: localizations.translate('CORE_COMMON_SUBMIT'),
              onPressed: () async {
                // Prevent multiple simultaneous submissions
                if (_isSubmitting) return;

                // Set flag synchronously FIRST to block rapid taps
                _isSubmitting = true;

                // The summary has no page config of its own: use this page's, else
                // the last page's (the summary follows it).
                final summaryPageName =
                    schemaObject.pages.containsKey(widget.pageName)
                        ? widget.pageName
                        : schemaObject.pages.keys.lastOrNull;
                _pageButtonTapped(
                  schemaObject.pages[summaryPageName],
                  FormsEngineEvents.submit,
                  pageName: summaryPageName,
                );

                // Then update UI
                setState(() {});

                // Add small delay to allow custom component to update schema data
                await Future.delayed(const Duration(milliseconds: 200));

                context.read<FormsBloc>().add(FormsSubmitEvent(
                    schemaKey: widget.currentSchemaKey, isEdit: widget.isEdit));

                // Pop all form pages (FormsRenderRoute)
                /// FIXME: NOT BACKWARD COMPATIBLE
                context.router.popUntil((route) {
                  return route.settings.name != FormsRenderRoute.name;
                });
              },
              type: DigitButtonType.primary,
              size: DigitButtonSize.large,
            ),
          ],
        ),
        children: [
          // "Summary" page heading, styled like a form page title shown
          // outside its card (headingXl, 16px left/right/bottom).
          Padding(
            padding: const EdgeInsets.only(
                left: spacer4, right: spacer4, bottom: spacer4),
            child: Text(
              () {
                const key = 'CORE_COMMON_SUMMARY';
                final text = localizations.translate(key);
                // No translation uploaded yet: show the English word, not the key.
                return text == key ? 'Summary' : text;
              }(),
              style: Theme.of(context).digitTextTheme(context).headingXl.copyWith(
                    color: Theme.of(context).colorTheme.primary.primary2,
                    // headingXl asks for 'Roboto Condensed', which the app
                    // doesn't register under that name, so the device font
                    // was used and its "S" got cropped in cached frames
                    // (page slide-in, scrolling). 'Roboto' is registered, as
                    // the card headings below use.
                    fontFamily: 'Roboto',
                  ),
            ),
          ),
          for (final entry in shownPages)
            DigitCard(
              // 16px side gutters like the form pages. Vertical spacing is
              // bottom-only so the first card sits flush under the back header
              // (as on the form pages) while consecutive summary cards still
              // get the same 16px separation.
              margin: const EdgeInsets.only(
                left: spacer4,
                right: spacer4,
                bottom: spacer4,
              ),
              // Children carry their own vertical rhythm — LabelValueSummary
              // already pads 16px under its heading and LabelValueItem /
              // the bool rows pad 4px top and bottom. DigitCard's default
              // (16px on mobile) stacked on top of those, leaving 36px under
              // a checklist heading against 20px under the Child Details
              // heading in the same summary. At 0 both land on 20px, and a
              // page mixing label/value rows with checkboxes keeps the 8px
              // row rhythm across the join.
              spacing: 0,
              children: [
                LabelValueSummary(
                  padding: EdgeInsets.zero,
                  heading:
                      localizations.translate(entry.value.label ?? entry.key),
                  headingStyle: Theme.of(context)
                      .digitTextTheme(context)
                      .headingL
                      .copyWith(
                        color: Theme.of(context).colorTheme.primary.primary2,
                      ),
                  items: _renderSummaryLabelValueItems(entry.value),
                ),
                // Grouped into a single card child on purpose. DigitCard puts
                // its inter-child spacing (16px on mobile) between every
                // child, so passing the rows in as siblings spaced
                // consecutive checkboxes 24px apart — 16px plus each row's
                // own 4px top/bottom padding — three times the 8px that
                // LabelValueItem rows get in the same card. One child means
                // the 16px applies once, above the group.
                ...(() {
                  final boolRows = _renderSummaryBoolRows(entry.value);
                  if (boolRows.isEmpty) return const <Widget>[];
                  return [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: boolRows,
                    ),
                  ];
                })(),
              ],
            ),
          const SizedBox(height: spacer2),
          Center(
            child: Text(
              'version ${schemaObject.version}',
              style: Theme.of(context).digitTextTheme(context).bodyXS.copyWith(
                    color: Theme.of(context).colorTheme.text.disabled,
                  ),
            ),
          ),
        ]),
    );
  }

  List<LabelValueItem> _renderSummaryLabelValueItems(PropertySchema schema) {
    final properties = schema.properties ?? {};
    final currentLocale = Localizations.localeOf(context).toString();
    final dateFormatter = DateFormat('dd MMM yyyy', currentLocale);

    return properties.entries
        .where((entry) {
      // Show if either:
      // - explicitly opted in (`includeInSummary: true`) — this overrides `hidden`
      //   so a field can live on the form as hidden (with `includeInForm: true`
      //   to preserve its value) and surface only on the summary page.
      // - not opted out AND not hidden.
      if (entry.value.includeInSummary == true) return true;
      return entry.value.includeInSummary != false &&
          entry.value.hidden != true;
    }).where((entry) {
      // Skip fields with no captured value — they render as "--" noise and
      // are usually conditionally-visible fields the user never saw.
      final v = entry.value.value;
      if (v == null) return false;
      if (v is String && v.trim().isEmpty) return false;
      if (v is List && v.isEmpty) return false;
      return true;
    }).where((entry) {
      // Boolean-checkbox rows are rendered separately by
      // `_renderSummaryBoolRows` as standalone Padding+Row widgets so the
      // check-icon sits flush with the card's left edge — bypassing
      // LabelValueItem's fixed 24px inter-column spacer.
      final v = entry.value.value;
      return !(v is bool && entry.value.format == PropertySchemaFormat.checkbox);
    }).map((entry) {
      final label = localizations.translate(entry.value.label ?? entry.key);
      final rawValue = entry.value.value;

      String displayValue;

      if (entry.value.format == PropertySchemaFormat.latLng &&
          rawValue is String &&
          rawValue.trim().isNotEmpty) {
        // latLng form values are stored as "lat, lng[,accuracy]". On the
        // summary page the field is labeled "GPS Accuracy" — show only the
        // accuracy portion in meters. Fall back to the raw string when no
        // accuracy segment is present.
        final parts = rawValue.split(',').map((p) => p.trim()).toList();
        if (parts.length >= 3 && double.tryParse(parts[2]) != null) {
          final accuracy = double.parse(parts[2]).toStringAsFixed(2);
          displayValue =
              '$accuracy ${localizations.translate('CORE_COMMON_METERS')}';
        } else {
          displayValue = rawValue;
        }
      } else if (rawValue is List) {
        displayValue = rawValue
            .map((e) => localizations.translate(e.toString()))
            .join(', ');
      } else if (rawValue is String &&
          (entry.value.isMultiSelect == true ||
              entry.value.format ==
                  PropertySchemaFormat.multiSelectDropdown)) {
        displayValue = rawValue
            .split('.')
            .where((e) => e.trim().isNotEmpty)
            .map((e) => localizations.translate(e.trim()))
            .join(', ');
      } else if (rawValue is DateTime) {
        displayValue = dateFormatter.format(rawValue);
      } else if (rawValue is String && isDateTime(rawValue)) {
        displayValue = dateFormatter.format(DateTime.parse(rawValue));
      } else if (rawValue is String && isDateLike(rawValue)) {
        try {
          final parsed = parseDate(rawValue);
          displayValue = dateFormatter.format(parsed);
        } catch (_) {
          displayValue = localizations.translate(rawValue);
        }
      } else if (rawValue == null ||
          (rawValue is String && rawValue.trim().isEmpty) ||
          (rawValue is List && rawValue.isEmpty)) {
        // ✅ Null values show "--"
        displayValue = '--';
      } else {
        displayValue = localizations.translate(rawValue.toString());
      }

      return LabelValueItem(
        label: label,
        value: displayValue,
        isInline: true,
        labelFlex: 5,
        maxLines: 5,
        padding: const EdgeInsets.symmetric(vertical: spacer1),
      );
    }).toList();
  }

  /// Renders boolean-checkbox summary rows with [DigitCheckbox] so they match
  /// the checkbox used on the form pages. Kept out of [LabelValueItem], whose
  /// fixed 24px inter-column spacer would indent the box away from the card's
  /// left edge.
  List<Widget> _renderSummaryBoolRows(PropertySchema schema) {
    final theme = Theme.of(context);
    final properties = schema.properties ?? {};

    return properties.entries.where((entry) {
      if (entry.value.includeInSummary == true) return true;
      return entry.value.includeInSummary != false &&
          entry.value.hidden != true;
    }).where((entry) {
      final v = entry.value.value;
      return v is bool && entry.value.format == PropertySchemaFormat.checkbox;
    }).map<Widget>((entry) {
      final label = localizations.translate(entry.value.label ?? entry.key);
      final rawValue = entry.value.value as bool;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: spacer1),
        child: DigitCheckbox(
          value: rawValue,
          label: label,
          // Display-only: `readOnly` nulls the tap handler so the box can't
          // be toggled out of sync with the value already captured.
          readOnly: true,
          onChanged: (_) {},
          // Labels are localized sentences already — don't re-case them.
          capitalizeFirstLetter: false,
          // `readOnly` feeds DigitCheckboxIcon's `isDisabled`, which would
          // swap in the disabled grey. Point both the selected and disabled
          // colors at the accent this summary already used, so a read-only
          // row still reads as confirmed rather than greyed out.
          checkboxThemeData:
              DigitCheckboxThemeData.defaultTheme(context).copyWith(
            context: context,
            selectedIconColor: theme.colorTheme.primary.primary2,
            disabledIconColor: theme.colorTheme.primary.primary2,
          ),
        ),
      );
    }).toList();
  }

  void _showSecondaryAlertPopUp(
    BuildContext context,
    PropertySchema schema,
    dynamic localizations,
    void Function({Map<String, dynamic>? popupData}) onConfirm,
  ) {
    final popUpConfig = schema.showSecondaryAlertPopUp!;
    final commentController = TextEditingController();
    final bodyFields = popUpConfig.body ?? [];
    final hasMandatoryFields = bodyFields.any((field) => field.mandatory);

    bool showValidationError = false;

    showCustomPopup(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (popupCtx, setPopupState) {
            return Popup(
              title: localizations.translate(popUpConfig.title),
              description: popUpConfig.description != null
                  ? localizations.translate(popUpConfig.description!)
                  : null,
              additionalWidgets: [
                ...bodyFields.map((field) {
                  final hasError = showValidationError &&
                      field.mandatory &&
                      commentController.text.trim().isEmpty;

                  return Padding(
                    padding: const EdgeInsets.only(top: spacer2),
                    child: LabeledField(
                      label: localizations.translate(field.label),
                      isRequired: field.mandatory,
                      child: DigitTextAreaFormInput(
                        initialValue: commentController.text,
                        onChange: (value) {
                          commentController.text = value;
                          setPopupState(() {
                            showValidationError = false;
                          });
                        },
                        errorMessage: hasError
                            ? '${localizations.translate(field.label)} is required'
                            : null,
                      ),
                    ),
                  );
                }),
              ],
              actions: [
                DigitButton(
                  label:
                      localizations.translate(popUpConfig.primaryActionLabel),
                  onPressed: () {
                    _pageButtonTapped(
                        schema, FormsEngineEvents.secondaryAlertPrimary);
                    final hasEmptyMandatory = bodyFields.any((field) =>
                        field.mandatory &&
                        commentController.text.trim().isEmpty);
                    if (hasEmptyMandatory) {
                      setPopupState(() {
                        showValidationError = true;
                      });
                      return;
                    }
                    final popupData = <String, dynamic>{};
                    for (final field in bodyFields) {
                      popupData[field.fieldName] =
                          commentController.text.trim();
                    }
                    Navigator.of(ctx, rootNavigator: true).pop();
                    onConfirm(popupData: popupData);
                  },
                  type: DigitButtonType.primary,
                  size: DigitButtonSize.large,
                ),
                DigitButton(
                  label:
                      localizations.translate(popUpConfig.secondaryActionLabel),
                  onPressed: () {
                    _pageButtonTapped(
                        schema, FormsEngineEvents.secondaryAlertSecondary);
                    Navigator.of(ctx, rootNavigator: true).pop();
                  },
                  type: DigitButtonType.secondary,
                  size: DigitButtonSize.large,
                ),
              ],
            );
          },
        );
      },
    );
  }

  bool _hasDisplayOnlyProperties(PropertySchema schema) {
    return schema.properties?.values.any((p) => p.displayOnly == true) ?? false;
  }

  /// Fields flagged with `conditions.separateCard` are rendered in their own
  /// card below the main form card. Returns null when no field is flagged.
  PropertySchema? _separateCardFields(PropertySchema schema) {
    final entries = schema.properties?.entries
            .where((e) => e.value.conditions?['separateCard'] == true)
            .toList() ??
        [];
    if (entries.isEmpty) return null;
    return schema.copyWith(properties: Map.fromEntries(entries));
  }

  PropertySchema _excludeSeparateCardFields(PropertySchema schema) {
    final props = schema.properties;
    if (props == null || _separateCardFields(schema) == null) return schema;
    return schema.copyWith(
      properties: Map.fromEntries(
        props.entries
            .where((e) => e.value.conditions?['separateCard'] != true),
      ),
    );
  }

  /// Groups properties by `conditions.cardGroup`. Each unique cardGroup value
  /// becomes one PropertySchema (one card) in ascending numeric order.
  /// Returns null if no field defines a cardGroup.
  List<PropertySchema>? _cardGroupSchemas(PropertySchema schema) {
    final props = schema.properties;
    if (props == null) return null;
    final grouped = <int, List<MapEntry<String, PropertySchema>>>{};
    for (final entry in props.entries) {
      final raw = entry.value.conditions?['cardGroup'];
      if (raw == null) continue;
      final groupId =
          raw is int ? raw : int.tryParse(raw.toString());
      if (groupId == null) continue;
      grouped.putIfAbsent(groupId, () => []).add(entry);
    }
    if (grouped.isEmpty) return null;
    final sortedKeys = grouped.keys.toList()..sort();
    return sortedKeys
        .map((k) => schema.copyWith(properties: Map.fromEntries(grouped[k]!)))
        .toList();
  }

  /// Returns a schema with only fields NOT assigned to a cardGroup — these go
  /// in the "main" (first) card.
  PropertySchema _excludeCardGroupFields(PropertySchema schema) {
    final props = schema.properties;
    if (props == null) return schema;
    return schema.copyWith(
      properties: Map.fromEntries(
        props.entries.where((e) => e.value.conditions?['cardGroup'] == null),
      ),
    );
  }

  bool _hasMainCardFields(PropertySchema schema) {
    final props = _excludeCardGroupFields(schema).properties;
    return props != null && props.isNotEmpty;
  }

  Widget _buildDisplayOnlyCard(BuildContext context, PropertySchema schema) {
    final displayOnlyEntries = schema.properties!.entries
        .where((entry) => entry.value.displayOnly == true)
        .toList()
      ..sort((a, b) => (a.value.order ?? 0).compareTo(b.value.order ?? 0));

    // Build resolve context from navigation params and form defaults
    final resolveContext = <String, dynamic>{
      if (widget.navigationParams != null)
        'navigation': widget.navigationParams,
      if (widget.navigationParams != null) ...widget.navigationParams!,
      if (widget.defaultValues != null) ...widget.defaultValues!,
    };

    final items = displayOnlyEntries.map((entry) {
      final label = localizations.translate(entry.value.label ?? entry.key);
      final rawValue = entry.value.value;

      // Try to resolve template expressions like {{navigation.fieldName}}
      String? resolvedValue;
      if (rawValue != null && rawValue.toString().trim().isNotEmpty) {
        final valueStr = rawValue.toString();
        if (valueStr.contains('{{') && valueStr.contains('}}')) {
          final templateMatch = RegExp(r'\{\{([^}]+)\}\}').firstMatch(valueStr);
          if (templateMatch != null) {
            final path = templateMatch.group(1)!.trim();
            final parts = path.split('.');
            dynamic current = resolveContext;
            for (final part in parts) {
              if (current is Map && current.containsKey(part)) {
                current = current[part];
              } else {
                current = null;
                break;
              }
            }
            if (current != null && current is! Map && current is! List) {
              resolvedValue = current.toString();
            }
          }
        } else {
          resolvedValue = valueStr;
        }
      }

      // Also check if fieldName matches a key in navigation params or defaults
      if ((resolvedValue == null || resolvedValue.isEmpty) &&
          resolveContext.containsKey(entry.key)) {
        final val = resolveContext[entry.key];
        if (val != null && val is! Map && val is! List) {
          resolvedValue = val.toString();
        }
      }

      final displayValue =
          resolvedValue != null && resolvedValue.trim().isNotEmpty
              ? localizations.translate(resolvedValue)
              : '--';

      return LabelValueItem(
        label: label,
        value: displayValue,
        isInline: true,
        labelFlex: 5,
        maxLines: 3,
        padding: const EdgeInsets.symmetric(vertical: spacer1),
      );
    }).toList();

    return DigitCard(
      margin: const EdgeInsets.symmetric(horizontal: spacer2),
      children: [
        LabelValueSummary(
          padding: EdgeInsets.zero,
          heading: schema.label != null
              ? _resolvePageLabel(schema)
              : null,
          headingStyle:
              Theme.of(context).digitTextTheme(context).headingXl.copyWith(
                    color: Theme.of(context).colorTheme.primary.primary2,
                  ),
          items: items,
        ),
      ],
    );
  }
}
