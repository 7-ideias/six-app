import 'package:flutter/material.dart';

import '../../../l10n/login_company_texts.dart';
import 'six_web_animated_dialog.dart';

Future<bool> confirmWebCommerceSwitch(
  BuildContext context,
  String destination, {
  bool hasSale = false,
}) async {
  final texts = LoginCompanyTexts(context);
  return (await showSixWebAnimatedDialog<bool>(
        context: context,
        barrierLabel: MaterialLocalizations.of(context).cancelButtonLabel,
        builder:
            (context) => AlertDialog(
              title: Text(texts.confirmBusiness(destination)),
              content: hasSale ? Text(texts.leaveSale) : null,
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(texts.switchBusiness),
                ),
              ],
            ),
      )) ==
      true;
}
