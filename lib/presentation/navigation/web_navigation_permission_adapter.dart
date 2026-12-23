import 'package:sixpos/presentation/navigation/web_navigation_item.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

abstract final class WebNavigationPermissionAdapter {
  static Set<WebNavigationPermission> permissionsFor(
    ColaboradorAutorizacoesProvider provider,
  ) {
    if (!_canUseProviderPermissions(provider)) {
      return const <WebNavigationPermission>{};
    }
    if (provider.ehAdministrador) {
      final Set<WebNavigationPermission> permissions = WebNavigationPermission
          .values
          .toSet();
      if (!provider.ehSuperUsuario) {
        permissions.remove(WebNavigationPermission.podeGerenciarPlanos);
        permissions.remove(WebNavigationPermission.podeEnviarCampanhasPush);
        permissions.remove(WebNavigationPermission.podeAcessarPainelSuper);
        permissions.remove(WebNavigationPermission.podeAcessarUsuariosSixo);
        permissions.remove(
          WebNavigationPermission.podeAcessarImagensContextuais,
        );
      }
      return permissions;
    }
    return <WebNavigationPermission>{
      if (provider.podeAcessarFrenteCaixa) WebNavigationPermission.podeAcessarFrenteCaixa,
      if (provider.podeFazerVenda) WebNavigationPermission.podeFazerVenda,
      if (provider.podeConsultarVendas)
        WebNavigationPermission.podeConsultarVendas,
      if (provider.podeFazerDevolucao)
        WebNavigationPermission.podeFazerDevolucao,
      if (provider.podeAcompanharAssistenciaTecnica)
        WebNavigationPermission.podeLancarAssistenciaTecnica,
      if (provider.podeAcessarClientes) WebNavigationPermission.podeEditarCliente,
      if (provider.podeConsultarFornecedores)
        WebNavigationPermission.podeConsultarFornecedores,
      if (provider.podeConsultarCompras)
        WebNavigationPermission.podeConsultarCompras,
      if (provider.podeCadastrarProduto)
        WebNavigationPermission.podeCadastrarProduto,
      if (provider.podeEditarProduto) WebNavigationPermission.podeEditarProduto,
      if (provider.podeVerEstoqueDeProduto)
        WebNavigationPermission.podeVerEstoqueDeProduto,
      if (provider.podeAcessarCatalogo)
        WebNavigationPermission.podeAcessarCatalogo,
      if (provider.podeAcessarEtiquetas)
        WebNavigationPermission.podeAcessarEtiquetas,
      if (provider.podeGerarRelatorio)
        WebNavigationPermission.podeGerarRelatorio,
      if (!provider.ehColaborador && provider.ehSuperUsuario)
        WebNavigationPermission.podeGerenciarDesempenho,
      if (provider.ehSuperUsuario) ...<WebNavigationPermission>[
        WebNavigationPermission.podeGerenciarPlanos,
        WebNavigationPermission.podeEnviarCampanhasPush,
        WebNavigationPermission.podeAcessarPainelSuper,
        WebNavigationPermission.podeAcessarUsuariosSixo,
        WebNavigationPermission.podeAcessarImagensContextuais,
      ],
      if (provider.podeAcessarAgendaPessoal) WebNavigationPermission.podeAcessarAgendaPessoal,
      if (provider.podeAcessarFinanceiro)
        WebNavigationPermission.podeAcessarFinanceiro,
      if (provider.podeEstornarRecebimentos) WebNavigationPermission.podeEstornarRecebimentos,
      if (provider.podeReceberNoCaixa)
        WebNavigationPermission.podeReceberNoCaixa,
    };
  }

  static bool includeUnresolvedFor(ColaboradorAutorizacoesProvider provider) {
    return _canUseProviderPermissions(provider) && provider.ehAdministrador;
  }

  static bool canApplySidebarFiltering(
    ColaboradorAutorizacoesProvider provider,
  ) => _canUseProviderPermissions(provider);

  static bool _canUseProviderPermissions(
    ColaboradorAutorizacoesProvider provider,
  ) => provider.ehAdministrador || provider.autorizacoesCarregadasComSucesso;
}
