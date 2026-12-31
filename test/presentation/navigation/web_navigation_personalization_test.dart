import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/onboarding_feature_catalog.dart';
import 'package:sixpos/presentation/navigation/web_navigation_item.dart';
import 'package:sixpos/presentation/navigation/web_navigation_personalization.dart';

WebNavigationItem item(
  String id,
  WebNavigationDestination? destination, {
  List<WebNavigationItem> children = const [],
  VoidCallback? action,
}) => WebNavigationItem(
  id: id,
  labelKey: id,
  labelFallback: id,
  icon: Icons.circle,
  visibility: const WebNavigationVisibilityRule.authenticated(),
  destination: destination,
  children: children,
  onActivate: action,
);

void main() {
  test(
    'filtro de apresentação mantém configuração, home, SUPER e autorizações',
    () {
      final original = [
        item('home', WebNavigationDestination.home),
        item('settings', WebNavigationDestination.settings),
        item('super', WebNavigationDestination.superPanel),
        item(
          'atendimento',
          null,
          children: [
            item('vendas', WebNavigationDestination.operationsSales),
            item('aprovacoes', null, action: () {}),
          ],
        ),
        item(
          'catalogo',
          null,
          children: [item('estoque', WebNavigationDestination.catalogStock)],
        ),
      ];
      final visible = personalizedWebNavigation(
        original,
        OnboardingFeatureCatalog.codes,
      );
      expect(visible.expand((e) => e.flatten()).map((e) => e.id), [
        'home',
        'settings',
        'super',
        'atendimento',
        'aprovacoes',
      ]);
      // Restoration uses the unchanged permission-filtered tree.
      expect(
        personalizedWebNavigation(
          original,
          {},
        ).expand((e) => e.flatten()).map((e) => e.id),
        containsAll(['vendas', 'estoque']),
      );
    },
  );

  test('preferência não concede destinos que não estavam autorizados', () {
    final authorized = [item('home', WebNavigationDestination.home)];
    expect(personalizedWebNavigation(authorized, {}).single.id, 'home');
    expect(personalizedWebNavigation(authorized, {'VENDA'}).single.id, 'home');
  });

  test('todos os módulos configuráveis possuem rótulos e mapeamento real', () {
    expect(OnboardingFeatureCatalog.codes.length, 17);
    expect(
      OnboardingFeatureCatalog.labelKeys.keys.toSet(),
      OnboardingFeatureCatalog.codes,
    );
    expect(
      OnboardingFeatureCatalog.webDestinations.values.toSet(),
      OnboardingFeatureCatalog.codes,
    );
    expect(
      OnboardingFeatureCatalog.mobileActions.values.every(
        OnboardingFeatureCatalog.codes.contains,
      ),
      isTrue,
    );
    expect(
      OnboardingFeatureCatalog.mobileManagement.values.every(
        OnboardingFeatureCatalog.codes.contains,
      ),
      isTrue,
    );
  });
}
