import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

class PermissoesPdvTeste extends ColaboradorAutorizacoesProvider {
  PermissoesPdvTeste({this.receber = true, this.consultar = false});
  final bool receber;
  final bool consultar;

  @override
  bool get podeVerQuantoVendeu => consultar;

  @override
  bool get podeFazerVenda => true;

  @override
  bool get podeReceberNoCaixa => receber;
}
