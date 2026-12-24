import '../../../data/models/cash_history.dart';
import '../../../data/models/caixa_completo_movimentos_models.dart';
import '../../../data/models/caixa_models.dart';
import '../../../data/services/caixa/caixa_api_client.dart';

class CaixaService {
  CaixaService({required CaixaApiClient apiClient}) : _apiClient = apiClient;

  final CaixaApiClient _apiClient;

  Future<InformacoesBasicasCaixaResponse> buscarInformacoesBasicasDoCaixa() {
    return _apiClient.getInformacoesBasicasDoCaixa();
  }

  Future<List<TiposRecebimento>> listarTiposRecebimentoConfiguraveis() {
    return _apiClient.listarTiposRecebimentoConfiguraveis();
  }

  Future<TiposRecebimento> atualizarTipoRecebimentoConfiguravel({
    required String codigoTipo,
    required TiposRecebimento tipo,
  }) {
    return _apiClient.atualizarTipoRecebimentoConfiguravel(
      codigoTipo: codigoTipo,
      request: tipo,
    );
  }

  Future<TiposRecebimento> atualizarNomeTipoRecebimento({
    required String codigoTipo,
    required String nome,
  }) async {
    final tipos = await _apiClient.listarTiposRecebimentoConfiguraveis();
    final atual = tipos.firstWhere((tipo) => tipo.codigoTipo == codigoTipo);
    return _apiClient.atualizarTipoRecebimentoConfiguravel(
      codigoTipo: codigoTipo,
      request: atual.copyWith(descricaoExibicao: nome.trim()),
    );
  }

  Future<void> restaurarTiposRecebimentoPadrao() {
    return _apiClient.restaurarTiposRecebimentoPadrao();
  }

  Future<InformacoesCaixaComSomatorioResponse>
  buscarResumoDeMovimentosComSomatorio(String idSessaoCaixa) {
    return _apiClient.getResumoDeMovimentosComSomatorio(idSessaoCaixa);
  }

  Future<CaixaSessao?> buscarSessaoAtual() {
    return _apiClient.getSessaoAtual();
  }

  Future<List<CaixaSessao>> listarSessoesAbertas() {
    return _apiClient.getSessoesAbertas();
  }

  Future<CaixaOuGuiche> criarCaixaOuGuiche(String nome) {
    return _apiClient.criarCaixaOuGuiche(nome);
  }

  Future<CaixaOuGuiche> editarCaixaOuGuiche({
    required String id,
    required String nome,
  }) {
    return _apiClient.editarCaixaOuGuiche(id: id, nome: nome);
  }

  Future<void> abrirCaixa(AbrirCaixaRequest request) {
    return _apiClient.abrirCaixa(request);
  }

  Future<void> registrarMovimentacao(RegistrarMovimentoRequest request) {
    return _apiClient.registrarMovimento(request);
  }

  Future<List<MovimentoCaixa>> listarMovimentacoes(String idSessaoCaixa) {
    return _apiClient.getMovimentos(idSessaoCaixa);
  }

  Future<ResumoCaixa> buscarResumo(String idSessaoCaixa) {
    return _apiClient.getResumo(idSessaoCaixa);
  }

  Future<void> cancelarMovimentacao(String id) {
    return _apiClient.cancelarMovimento(id);
  }

  Future<void> fecharCaixa(FecharCaixaRequest request) {
    return _apiClient.fecharCaixa(request);
  }
}

class PagedCaixaService extends CaixaService {
  PagedCaixaService(this.client) : super(apiClient: client);
  final HttpCaixaApiClient client;
  Future<CashHistoryPage> history(CashHistoryQuery query) =>
      client.history(query);
}
