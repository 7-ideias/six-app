import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/design_system/helpers/six_color_contrast.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/presentation/screens/storage_usage_mobile_screen.dart';
import 'package:sixpos/presentation/screens/storage_usage_web_page.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _Locale extends ChangeNotifier implements LocaleSettingsProvider {
  @override
  String formatDecimal(num value) => value.toString();

  @override
  String formatPercent(num value, {int decimalPlaces = 0}) =>
      '${value.toStringAsFixed(decimalPlaces)}%';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final mobile in [false, true]) {
    for (final dark in [false, true]) {
      final platform = mobile ? 'mobile' : 'web';
      final theme = dark ? ThemeData.dark() : ThemeData.light();
      testWidgets(
        '$platform ${theme.brightness.name} distinguishes quota alerts',
        (tester) async {
          SharedPreferences.setMockInitialValues({'accessToken': 'test'});
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(mobile ? 375 : 960, 1100);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final locale = _Locale();
          addTearDown(locale.dispose);
          var used = 79;
          await http.runWithClient(
            () async {
              await tester.pumpWidget(
                ChangeNotifierProvider<LocaleSettingsProvider>.value(
                  value: locale,
                  child: MaterialApp(
                    theme: theme,
                    home:
                        mobile
                            ? const StorageUsageMobileScreen(
                              adminCompanyId: 'shop',
                            )
                            : const StorageUsageWebPage(adminCompanyId: 'shop'),
                  ),
                ),
              );
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 500));
              expect(find.text('Within allowance'), findsOneWidget);
              expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
              expect(find.textContaining('Allowance reached.'), findsOneWidget);
              expect(find.byIcon(Icons.error_outline), findsOneWidget);

              used = 80;
              await tester.tap(find.byIcon(Icons.refresh));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 500));
              expect(tester.takeException(), isNull);
              final web = WebThemeTokens.resolve(theme);
              final colors =
                  dark ? SixMobileColorScheme.dark : SixMobileColorScheme.light;
              final warning =
                  mobile
                      ? dark
                          ? SixMobilePalette.warningDark
                          : SixMobilePalette.warningLight
                      : SixColorContrast.ensureForeground(
                        web.warning,
                        web.workspaceBackground,
                      );
              final error =
                  mobile
                      ? colors.error
                      : SixColorContrast.ensureForeground(
                        web.danger,
                        web.workspaceBackground,
                      );
              expect(
                tester
                    .widget<Icon>(find.byIcon(Icons.warning_amber_rounded))
                    .color,
                warning,
              );
              expect(
                tester.widget<Icon>(find.byIcon(Icons.error_outline)).color,
                error,
              );
              final indicators = find.byType(LinearProgressIndicator);
              final bars = tester.widgetList<LinearProgressIndicator>(
                indicators,
              );
              expect(bars.map((bar) => bar.color), [warning, error]);
              expect(tester.getSemantics(indicators.first).value, '80');
              expect(tester.getSemantics(indicators.last).value, '100');
              expect(find.text('101%'), findsOneWidget);
              expect(find.bySemanticsLabel('101%'), findsOneWidget);
              expect(
                find.bySemanticsLabel(
                  'Business data. You are approaching your allowance.',
                ),
                findsOneWidget,
              );
              expect(
                find.bySemanticsLabel(
                  RegExp('Photos and documents. Allowance exceeded'),
                ),
                findsOneWidget,
              );
            },
            () => MockClient(
              (_) async => http.Response(
                jsonEncode({
                  'companyId': 'shop',
                  'status': 'ATUALIZADO',
                  'databaseBytes': used,
                  'fileBytes': used + 21,
                  'plan': {
                    'limits': {
                      'databaseLimitBytes': 100,
                      'fileLimitBytes': 100,
                    },
                  },
                }),
                200,
              ),
            ),
          );
        },
      );
    }
  }
}
