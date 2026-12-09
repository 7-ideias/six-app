import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

class PermissoesPdvTeste extends ColaboradorAutorizacoesProvider {
  PermissoesPdvTeste({this.receber = true, this.assistencia = false, this.consultar = false, this.consultarCompras = false});
  final bool consultarCompras;

  @override
  bool get podeConsultarCompras => consultarCompras;

  @override
  bool get podeReceberOs => receber && assistencia;

  final bool assistencia;

  @override
  bool get podeLancarAssistenciaTecnica => assistencia;

  final bool receber;
  final bool consultar;

  @override
  bool get podeVerQuantoVendeu => consultar;

  @override
  bool get podeFazerVenda => true;

  @override
  bool get podeReceberNoCaixa => receber;
}
