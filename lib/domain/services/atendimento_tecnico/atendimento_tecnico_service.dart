import '../../../data/models/atendimento_tecnico_models.dart';
import '../../../data/models/dominio_models.dart';
import '../../../data/services/atendimento_tecnico/atendimento_tecnico_api_client.dart';

class AtendimentoTecnicoService {
  AtendimentoTecnicoService({AtendimentoTecnicoApiClient? apiClient})
    : _apiClient = apiClient ?? AtendimentoTecnicoApiClient();

  final AtendimentoTecnicoApiClient _apiClient;

  Future<bool> regraCliente({bool? exigirCliente}) =>
      _apiClient.regraCliente(exigirCliente: exigirCliente);

  Future<AtendimentoTecnicoDominiosBaseModel> buscarDominiosBase() {
    return _apiClient.buscarDominiosBase();
  }

  Future<List<DominioStatusAtendimentoCustomizacaoModel>>
  listarCustomizacoesStatusAtendimento() {
    return _apiClient.listarCustomizacoesStatusAtendimento();
  }

  Future<List<DominioStatusAtendimentoCustomizacaoModel>>
  salvarCustomizacoesStatusAtendimento(
    List<Map<String, dynamic>> customizacoes,
  ) {
    return _apiClient.salvarCustomizacoesStatusAtendimento(customizacoes);
  }

  Future<List<AtendimentoTecnicoModel>> listarDoDia(String indicador) =>
      _apiClient.listarDoDia(indicador);

  Future<List<AtendimentoTecnicoModel>> listar({String? status}) {
    return _apiClient.listar(status: status);
  }

  Future<AtendimentoTecnicoModel> buscarPorId(String id) {
    return _apiClient.buscarPorId(id);
  }

  Future<AtendimentoTecnicoModel> criar(
    AtendimentoTecnicoCreateInput input, {
    DateTime? dataVencimentoEm,
  }) {
    return _apiClient.criar(input, dataVencimentoEm: dataVencimentoEm);
  }

  Future<AtendimentoTecnicoModel> atualizar({
    required String id,
    required AtendimentoTecnicoUpdateInput input,
    DateTime? dataVencimentoEm,
  }) {
    return _apiClient.atualizar(
      id: id,
      input: input,
      dataVencimentoEm: dataVencimentoEm,
    );
  }

  Future<AtendimentoTecnicoModel> receber({
    required String id,
    required AtendimentoTecnicoRecebimentoInput input,
  }) {
    return _apiClient.receber(id: id, input: input);
  }

  Future<void> atribuirResponsavel(String ordem, String tecnico, String nome) =>
      _apiClient.atribuirResponsavel(ordem, tecnico, nome);

  Future<AtendimentoTecnicoModel> alterarStatus({
    required String id,
    required DominioOpcaoModel status,
    String? observacao,
    bool bypassAssinatura = false,
  }) {
    if (_statusDeCancelamento(status.codigo)) {
      return cancelar(id: id, observacao: observacao);
    }

    return _apiClient.alterarStatus(
      id: id,
      statusId: status.id,
      statusCodigo: status.codigo,
      statusI18nKey: status.i18nKey,
      observacao: observacao,
      bypassAssinatura: bypassAssinatura,
    );
  }

  Future<AtendimentoTecnicoModel> assinarNoDispositivo({
    required String id,
    required DominioOpcaoModel status,
    String? observacaoStatus,
    required String nomeAssinante,
    String? documentoAssinante,
    required String assinaturaDataUrl,
    String? observacaoAssinatura,
  }) {
    return _apiClient.assinarNoDispositivo(
      id: id,
      statusId: status.id,
      statusCodigo: status.codigo,
      statusI18nKey: status.i18nKey,
      observacaoStatus: observacaoStatus,
      nomeAssinante: nomeAssinante,
      documentoAssinante: documentoAssinante,
      assinaturaDataUrl: assinaturaDataUrl,
      observacaoAssinatura: observacaoAssinatura,
    );
  }

  Future<AtendimentoTecnicoModel> cancelar({
    required String id,
    String? observacao,
  }) {
    return _apiClient.cancelar(id: id, observacao: observacao);
  }

  Future<AtendimentoTecnicoPdfResponseModel> gerarPdf({required String id}) {
    return _apiClient.gerarPdf(id: id);
  }

  Future<Map<String, dynamic>> gerarLinkAssinatura({
    required String id,
    required String baseUrl,
  }) {
    return _apiClient.gerarLinkAssinatura(id: id, baseUrl: baseUrl);
  }

  Future<AtendimentoTecnicoStatusPublicoLinkModel> gerarLinkStatusPublico({
    required String id,
    required String baseUrl,
  }) {
    return _apiClient.gerarLinkStatusPublico(id: id, baseUrl: baseUrl);
  }

  Future<AtendimentoTecnicoStatusPublicoModel> consultarStatusPublico({
    required String idUnicoDaEmpresa,
    required String token,
  }) {
    return _apiClient.consultarStatusPublico(
      idUnicoDaEmpresa: idUnicoDaEmpresa,
      token: token,
    );
  }

  Future<AtendimentoTecnicoStatusPublicoLinkModel>
  gerarLinkAssinaturaPeloStatusPublico({
    required String idUnicoDaEmpresa,
    required String token,
    required String baseUrl,
  }) {
    return _apiClient.gerarLinkAssinaturaPeloStatusPublico(
      idUnicoDaEmpresa: idUnicoDaEmpresa,
      token: token,
      baseUrl: baseUrl,
    );
  }

  Future<Map<String, dynamic>> consultarAssinaturaPublica({
    required String idUnicoDaEmpresa,
    required String token,
  }) {
    return _apiClient.consultarAssinaturaPublica(
      idUnicoDaEmpresa: idUnicoDaEmpresa,
      token: token,
    );
  }

  Future<Map<String, dynamic>> aprovarAssinaturaPublica({
    required String idUnicoDaEmpresa,
    required String token,
    required String nomeAssinante,
    required String? documentoAssinante,
    required String assinaturaDataUrl,
    required String? observacao,
  }) {
    return _apiClient.aprovarAssinaturaPublica(
      idUnicoDaEmpresa: idUnicoDaEmpresa,
      token: token,
      nomeAssinante: nomeAssinante,
      documentoAssinante: documentoAssinante,
      assinaturaDataUrl: assinaturaDataUrl,
      observacao: observacao,
    );
  }

  bool _statusDeCancelamento(String statusCodigo) {
    final String codigo = statusCodigo.trim().toUpperCase();
    return <String>{'CANCELED', 'CANCELADO', 'CANCELADA'}.contains(codigo);
  }
}

extension RestauracaoAtendimento on AtendimentoTecnicoService {
  Future<bool> permiteCancelar(String id) => _apiClient.permiteCancelar(id);

  Future<void> restaurar(String id, {String? tecnico, String? nome}) =>
      _apiClient.restaurar(id, tecnico: tecnico, nome: nome);
}
