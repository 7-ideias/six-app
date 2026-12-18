import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/catalogo_comercial.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/data/models/produto_model.dart';

void main() {
  test('GTIN conserva zeros e valida o dígito nos quatro comprimentos', () {
    for (final s in ['96385074','036000291452','4006381333931','10012345000017']) {
      expect(gtinValido(s), isTrue);
    }
    for (final s in ['4006381333932','123','ABC','']) {
      expect(gtinValido(s), isFalse);
    }
  });

  test('máscara regional rejeita texto e sinal negativo', () {
    final f=EntradaMonetaria(const ProdutoCadastroNumberFormat(decimalSeparator:',',thousandSeparator:'.'));
    String colar(String texto)=>f.formatEditUpdate(TextEditingValue.empty,TextEditingValue(text:texto)).text;
    expect(colar('1234'),'12,34');
    expect(colar('R\$ 1.234,56'),'1234,56');
    expect(colar('X'),'');
    expect(colar('-5'),'');
  });

  test('duplicação sem saldo e código separado', () {
    final p=ProdutoModel.fromJson({'detalhes':{'codigoInterno':'PRD-000123'},'codigoDeBarras':'036000291452'});
    expect(p.correspondeCodigo('prd-000123'),isTrue);
    expect(p.correspondeCodigo('036000291452'),isTrue);
    expect(p.correspondeCodigo('36000291452'),isFalse);
    expect(p.precoPendente,isTrue);
    expect(p.toJson()['precoVenda'],isNull);
    expect(p.copyWith(precoVenda:12.5).precoPendente,isFalse);
    expect(p.toJson()['objEntradaSaidaProduto'],isNull);
  });
}
