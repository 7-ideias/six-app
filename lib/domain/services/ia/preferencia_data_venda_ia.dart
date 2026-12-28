import '../../../core/services/auth_service.dart';
import '../../../data/models/ai_assistant_models.dart';
import '../../../data/services/vendas/data_venda_api.dart';

/// O texto do chat nunca é executado como rota ou comando arbitrário.
abstract final class PreferenciaDataVendaIa {
  static const tipo = 'PREFERENCIA_DATA_VENDA';

  static Future<String> confirmar(
    AiAssistantActionModel acao,
    DataVendaApi api,
    int sessao,
  ) async {
    if (acao.tipo != tipo || !const {'EXIBIR', 'OCULTAR'}.contains(acao.rota)) {
      return 'saleCard.canceled';
    }
    if (sessao != AuthService.sessionRevision) return 'saleCard.expired';
    final estado = await api.estado();
    if (sessao != AuthService.sessionRevision) return 'saleCard.expired';
    if (estado['habilitada'] != true) return 'saleCard.disabled';
    if (estado['podeAlterar'] != true) return 'saleCard.denied';
    final exibir = acao.rota == 'EXIBIR';
    await api.exibirCard(exibir);
    return exibir ? 'saleCard.shown' : 'saleCard.hidden';
  }
}
