import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/l10n/app_localizations.dart';
import 'package:sixpos/l10n/app_localizations_en.dart';
import 'package:sixpos/l10n/app_localizations_es.dart';
import 'package:sixpos/l10n/app_localizations_pt.dart';
import 'package:sixpos/presentation/components/ai_assistant/cida_guide_title.dart';

void main() {
  for (final t in <AppLocalizations>[
    AppLocalizationsPt(),
    AppLocalizationsPtBr(),
    AppLocalizationsEn(),
    AppLocalizationsEnUs(),
    AppLocalizationsEs(),
  ]) {
    test('CIDA localizes verified sources in ${t.localeName}', () {
      final titles = [
        t.procedimentosOperationSale,
        t.helpGuideService,
        t.helpGuideProducts,
        t.helpGuideClients,
        t.helpGuideSuppliers,
        t.helpGuideCollaborators,
        t.helpGuidePurchases,
        t.helpGuideSettings,
        t.helpGuideAccount,
        t.helpGuideSupport,
        t.helpGuideFinance,
        t.helpGuidePermissions,
        t.helpGuidePdf,
      ];
      for (final files in [
        [
          'pt-BR/vendas.md',
          'pt-BR/atendimento-tecnico.md',
          'pt-BR/produtos-servicos.md',
          'pt-BR/clientes.md',
          'pt-BR/fornecedores.md',
          'pt-BR/colaboradores.md',
          'pt-BR/compras.md',
          'pt-BR/configuracoes.md',
          'pt-BR/conta.md',
          'pt-BR/suporte.md',
          'pt-BR/financeiro.md',
          'pt-BR/permissoes.md',
          'pt-BR/pdf-compartilhamento.md',
        ],
        [
          'en-US/sales.md',
          'en-US/technical-service.md',
          'en-US/products-services.md',
          'en-US/customers.md',
          'en-US/suppliers.md',
          'en-US/collaborators.md',
          'en-US/purchases.md',
          'en-US/settings.md',
          'en-US/account.md',
          'en-US/support.md',
          'en-US/finance.md',
          'en-US/permissions.md',
          'en-US/pdf-sharing.md',
        ],
        [
          'es-ES/ventas.md',
          'es-ES/asistencia-tecnica.md',
          'es-ES/productos-servicios.md',
          'es-ES/clientes.md',
          'es-ES/proveedores.md',
          'es-ES/colaboradores.md',
          'es-ES/compras.md',
          'es-ES/configuracion.md',
          'es-ES/cuenta.md',
          'es-ES/soporte.md',
          'es-ES/financiero.md',
          'es-ES/permisos.md',
          'es-ES/pdf-compartir.md',
        ],
      ]) {
        expect(files.map((path) => guideTitle(t, path)), titles);
      }
      expect(guideTitle(t, ''), t.helpGuide);
      expect(guideTitle(t, 'extra-topic.md'), contains('extra topic'));
    });
  }

  test('CIDA extended titles do not fall back to raw filenames', () {
    expect(guideTitle(AppLocalizationsPtBr(), 'en-US/purchases.md'), 'Compras');
    expect(
      guideTitle(AppLocalizationsEnUs(), 'pt-BR/configuracoes.md'),
      'Settings',
    );
    expect(
      guideTitle(AppLocalizationsEs(), 'en-US/account.md'),
      'Cuenta y acceso',
    );
    expect(guideTitle(AppLocalizationsEs(), 'pt-BR/suporte.md'), 'Soporte');
  });
}
