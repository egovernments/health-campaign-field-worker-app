import 'package:digit_crud_bloc/digit_crud_bloc.dart';
import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../utils/i18_key_constants.dart' as i18;
import '../localized.dart';

/// Asks before a save: is the new child one of these children?
class SimilarChildrenPopup extends LocalizedStatefulWidget {
  final List<SimilarChild> children;

  /// Gets the child to open, or null if the child is new.
  final void Function(SimilarChild? child) onChosen;

  const SimilarChildrenPopup({
    super.key,
    super.appLocalizations,
    required this.children,
    required this.onChosen,
  });

  @override
  State<SimilarChildrenPopup> createState() => _SimilarChildrenPopupState();
}

class _SimilarChildrenPopupState extends LocalizedState<SimilarChildrenPopup> {
  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    return PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: Theme.of(context).colorTheme.paper.primary,
          borderRadius: BorderRadius.circular(spacer2),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: screen.width - spacer8 < 440 ? screen.width - spacer8 : 440,
              maxHeight: screen.height * 0.85,
            ),
            child: Padding(
              padding: const EdgeInsets.all(spacer4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    localizations.translate(i18.similarChild.title),
                    style: Theme.of(context)
                        .digitTextTheme(context)
                        .headingL
                        .copyWith(
                            color: Theme.of(context).colorTheme.primary.primary2),
                  ),
                  const SizedBox(height: spacer2),
                  Text(
                    localizations.translate(i18.similarChild.description),
                    style: Theme.of(context).digitTextTheme(context).bodyS,
                  ),
                  const SizedBox(height: spacer3),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widget.children.map(_child).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: spacer1),
                  DigitButton(
                    label: localizations.translate(i18.similarChild.newChild),
                    capitalizeLetters: false,
                    mainAxisSize: MainAxisSize.max,
                    onPressed: () => widget.onChosen(null),
                    type: DigitButtonType.secondary,
                    size: DigitButtonSize.large,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _child(SimilarChild child) {
    final text = Theme.of(context).digitTextTheme(context);
    String line(String code, String value) =>
        '${localizations.translate(code)}: $value';
    return Container(
      margin: const EdgeInsets.only(bottom: spacer2),
      padding: const EdgeInsets.all(spacer3),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorTheme.generic.divider),
        borderRadius: BorderRadius.circular(spacer1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(child.name, style: text.headingS),
          const SizedBox(height: spacer1),
          Text(
            line(i18.similarChild.birthDate,
                DateFormat('dd/MM/yyyy').format(child.birthDate)),
            style: text.bodyS,
          ),
          if (child.headName != null)
            Text(line(i18.similarChild.head, child.headName!),
                style: text.bodyS),
          const SizedBox(height: spacer2),
          DigitButton(
            label: localizations.translate(i18.similarChild.open),
            capitalizeLetters: false,
            mainAxisSize: MainAxisSize.max,
            onPressed: () => widget.onChosen(child),
            type: DigitButtonType.primary,
            size: DigitButtonSize.medium,
          ),
        ],
      ),
    );
  }
}
