import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../theme/web_theme_tokens.dart';
import 'web/six_web_animated_dialog.dart';
import 'web/six_web_catalog_dialog.dart';

Future<T?> showCatalogDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  if (!kIsWeb) {
    return showDialog<T>(context: context, builder: builder, barrierDismissible: barrierDismissible);
  }
  return showSixWebAnimatedDialog<T>(
    context: context,
    builder: builder,
    barrierLabel: context.t('common.close'),
    barrierDismissible: barrierDismissible,
    padding: const EdgeInsets.all(14),
  );
}

Widget catalogDialog({
  required Widget title,
  Widget? icon,
  Widget? content,
  List<Widget> actions = const [],
  bool scrollable = true,
  double width = 560,
  bool destructive = false,
}) {
  if (kIsWeb) {
    return Builder(builder: (context) => SixWebCatalogDialog(
      accent: destructive ? WebThemeTokens.of(context).danger : null,
      title: title, icon: icon, content: content, actions: actions,
      scrollable: scrollable, width: width,
    ));
  }
  return Builder(builder: (context) {
    final colors = context.sixMobileColors;
    return AlertDialog(
      backgroundColor: colors.surfaceElevated,
      iconColor: destructive ? colors.error : colors.primary,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: title, icon: icon, content: content, actions: actions,
      scrollable: scrollable,
    );
  });
}
