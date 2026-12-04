import '../../../data/models/caixa_models.dart';
import '../../../data/models/consulta_vendas_models.dart';
import '../../../data/services/vendas/consulta_vendas_api_client.dart';
import '../../../data/models/devolucao_produto_models.dart';
import '../../../data/models/produto_model.dart';
import '../../../data/services/devolucao_produto/devolucao_produto_api_client.dart';

class DevolucaoProdutoService {
  DevolucaoProdutoService({DevolucaoProdutoApiClient? apiClient, ConsultaVendasApiClient? vendas})
      : _apiClient = apiClient ?? HttpDevolucaoProdutoApiClient(),
        _vendas = vendas ?? HttpConsultaVendasApiClient();

  final ConsultaVendasApiClient _vendas;

  final DevolucaoProdutoApiClient _apiClient;

  Future<VendaElegivelDevolucao> buscarVendaElegivel(String identificador) {
    final String valor = identificador.trim();
    if (valor.isEmpty) {
      throw const DevolucaoProdutoValidacaoException(
        'Informe o código ou identificador da venda.',
      );
    }
    return _apiClient.buscarVendaElegivel(valor);
  }

  Future<VendaElegivelDevolucao> localizarVenda(String numero) async {
    try {
      return await buscarVendaElegivel(numero);
    } on DevolucaoProdutoApiException catch (error) {
      if (error.statusCode != 409 || error.codigo != 'DEV_011') rethrow;
      VendaDetalheResponse? detalhe;
      try {
        detalhe = await _vendas.detalhar(numero);
      } on Exception {
        // A consulta complementar pode estar indisponível para este usuário.
      }
      throw VendaComRecebimentoPendente(numero, detalhe);
    }
  }

  Future<DevolucaoProdutoResponse> registrar(
    RegistrarDevolucaoProdutoRequest request,
  ) {
    if (request.itensDevolvidos.isEmpty) {
      throw const DevolucaoProdutoValidacaoException(
        'Selecione pelo menos um produto para devolver.',
      );
    }
    if (request.tipo == TipoDevolucaoProduto.troca &&
        request.itensTroca.isEmpty) {
      throw const DevolucaoProdutoValidacaoException(
        'Adicione pelo menos um produto que o cliente receberá na troca.',
      );
    }
    return _apiClient.registrar(request);
  }

  Future<List<DevolucaoProdutoResponse>> listarRecentes() {
    return _apiClient.listarRecentes();
  }

  Future<List<ProdutoModel>> listarProdutosParaTroca() {
    return _apiClient.listarProdutosParaTroca();
  }

  Future<List<TiposRecebimento>> listarTiposDeAcertoImediato() {
    return _apiClient.listarTiposDeAcertoImediato();
  }
}

class DevolucaoProdutoValidacaoException implements Exception {
  const DevolucaoProdutoValidacaoException(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

class VendaComRecebimentoPendente implements Exception {
  const VendaComRecebimentoPendente(this.numero, this.detalhe);

  final String numero;
  final VendaDetalheResponse? detalhe;
}
