import '../../../data/models/permissao_colaborador.dart';
import 'etiqueta_service.dart';

/// O convite envia todos os códigos juntos. Na edição, o acesso a etiquetas
/// é consultado e atualizado pelo endpoint próprio do vínculo com o comércio.
class EdicaoPermissoesColaborador {
  EdicaoPermissoesColaborador(Map<String, dynamic> autorizacoes)
      : marcadas = PermissaoColaborador.ler(autorizacoes);

  final Set<PermissaoColaborador> marcadas;
  bool? _etiquetasOriginais;
  String? _estadoEtiquetas = 'colaboradores.labelsLoading';

  Map<PermissaoColaborador, String> get indisponiveis => {
    if (_estadoEtiquetas != null) PermissaoColaborador.etiquetas: _estadoEtiquetas!,
  };

  Future<void> carregarEtiquetas(EtiquetaService service, String id) async {
    try {
      final permitido = await service.buscarPermissaoColaborador(id);
      _etiquetasOriginais = permitido;
      if (permitido) marcadas.add(PermissaoColaborador.etiquetas);
      _estadoEtiquetas = null;
    } catch (_) {
      _estadoEtiquetas = 'colaboradores.labelsReadError';
    }
  }

  void confirmarEtiquetas(bool? valor) {
    if (valor != null) _etiquetasOriginais = valor;
  }

  bool? get novoAcessoEtiquetas {
    final marcado = marcadas.contains(PermissaoColaborador.etiquetas);
    return _etiquetasOriginais == null || marcado == _etiquetasOriginais
        ? null
        : marcado;
  }
}
