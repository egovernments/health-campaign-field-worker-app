// The user's QR code, as the app shows it in the drawer profile
// (pages/authenticated.dart) and full size on tap (pages/qr_details_page.dart).
// The payload is the app's: the user's id and leaf boundary, which the
// warehouse manager's dispatch scan reads into the receiver fields.
import 'dart:convert';

import 'package:digit_ui_components/digit_components.dart';
import 'package:digit_ui_components/theme/digit_extended_theme.dart';
import 'package:digit_ui_components/widgets/molecules/digit_card.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:flow_preview/src/account/digit_account.dart';
import 'package:flow_preview/src/core/ui.dart';

/// The app's QR payload for the signed-in user.
String userQrData(DigitAccount account) => jsonEncode({
      'userId': account.userUuid,
      'boundaryCode': account.boundary?.code ?? '',
    });

/// The drawer's small QR (the profile's leading widget).
class UserQrThumbnail extends StatelessWidget {
  final DigitAccount account;
  final VoidCallback onTap;

  const UserQrThumbnail(
      {super.key, required this.account, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Semantics(
          button: true,
          label: 'QR',
          child: QrImageView(
            data: userQrData(account),
            version: QrVersions.auto,
            size: 150.0,
          ),
        ),
      );
}

/// The app's UserQRDetailsPage: the QR full size with the user's name, and
/// Close. (The app's Attendance tab for distributors needs attendance
/// registers, which the preview does not have; the Inventory QR is shown.)
class UserQrPage extends StatelessWidget {
  final DigitAccount account;

  const UserQrPage({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = MediaQuery.of(context).size.width;
    final size = width / 1.25;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  const SizedBox(height: spacer10),
                  Center(
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Padding(
                        padding: const EdgeInsets.all(spacer2),
                        child: Container(
                          padding: const EdgeInsets.all(spacer2),
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.all(
                                Radius.circular(spacer1)),
                            border: Border.all(
                              color: theme.colorTheme.primary.primary1,
                              width: 2,
                            ),
                          ),
                          child: QrImageView(
                            data: userQrData(account),
                            version: QrVersions.auto,
                            size: size,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: spacer4),
                  Center(
                    child: Text(
                      account.user?.name ?? account.userName,
                      style: theme.digitTextTheme(context).headingM.copyWith(
                            color: theme.colorTheme.text.primary,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            DigitCard(
              margin: const EdgeInsets.only(top: spacer2),
              children: [
                DigitButton(
                  label: tr(context, 'CORE_COMMON_CLOSE'),
                  size: DigitButtonSize.large,
                  type: DigitButtonType.primary,
                  mainAxisSize: MainAxisSize.max,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
