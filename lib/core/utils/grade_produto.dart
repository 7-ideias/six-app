import '../../data/models/produto_imagem_model.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../../data/models/produto_model.dart';
import 'catalogo_comercial.dart';
import 'produto_cadastro_form_utils.dart';

class LinhaGrade {
  LinhaGrade(this.atributos);
  final Map<String, String> atributos;
  final fotos = <String>{};
  static String chaveFoto(ProdutoImagemModel foto) =>
      foto.id ?? 'pexels/${foto.sugestaoId ?? foto.url}';
  final campos = <String, String>{};
  bool selecionada = true;
  String? produtoId;
  String get titulo => atributos.values.join(' · ');
  String get chave => jsonEncode(atributos);
  Map<String, dynamic> toJson() => {
    'atributos': atributos,
    'campos': campos,
    'fotos': fotos.toList(),
    'produtoId': produtoId,
    'selecionada': selecionada,
  };
}

class GradeProduto {
  String id = const Uuid().v4();
  String texto = '', gerado = '';
  List<LinhaGrade> linhas = [];
  bool get iniciada => linhas.any((l) => l.produtoId != null);
  int get salvas => linhas.where((l) => l.produtoId != null).length;
  bool get temCusto => linhas.any((l) => (l.campos['cost'] ?? '').isNotEmpty);
  Map<String, dynamic> toJson() => {
    'id': id,
    'texto': texto,
    'gerado': gerado,
    'linhas': linhas.map((l) => l.toJson()).toList(),
  };

  void recuperar(Map<String, dynamic>? dados) {
    linhas = [];
    texto = dados?['texto'] ?? '';
    gerado = dados?['gerado'] ?? '';
    id = dados?['id'] ?? const Uuid().v4();
    for (final l in dados?['linhas'] ?? []) {
      linhas.add(
        LinhaGrade(Map<String, String>.from(l['atributos']))
          ..fotos.addAll((l['fotos'] as List? ?? const []).whereType<String>())
          ..campos.addAll(Map<String, String>.from(l['campos']))
          ..selecionada = l['selecionada'] == true
          ..produtoId = l['produtoId'],
      );
    }
  }

  void gerar() {
    if (iniciada) throw const FormatException('gradeLocked');
    final eixos = <String, List<String>>{};
    int total = 1;
    for (final linha in const LineSplitter().convert(texto.trim())) {
      if (linha.trim().isEmpty) continue;
      final partes = linha.split('=');
      final nome = partes.first.trim();
      if (partes.length != 2 ||
          nome.isEmpty ||
          nome.length > 40 ||
          eixos.keys.any((k) => k.toLowerCase() == nome.toLowerCase())) {
        throw const FormatException('gradeFormat');
      }
      final valores = partes.last.split('|').map((v) => v.trim()).toList();
      if (valores.any((v) => v.isEmpty || v.length > 40) ||
          valores.map((v) => v.toLowerCase()).toSet().length !=
              valores.length) {
        throw const FormatException('gradeFormat');
      }
      total *= valores.length;
      if (total > 50 || eixos.length >= 5) {
        throw const FormatException('gradeLimit');
      }
      eixos[nome] = valores;
    }
    if (total < 2) throw const FormatException('gradeFormat');
    var opcoes = <Map<String, String>>[{}];
    for (final eixo in eixos.entries) {
      opcoes = [
        for (final anterior in opcoes)
          for (final valor in eixo.value) {...anterior, eixo.key: valor},
      ];
    }
    final antigas = {for (final l in linhas) l.chave: l};
    linhas = [
      for (final pares in opcoes)
        antigas[jsonEncode(pares)] ?? LinhaGrade(pares),
    ];
    gerado = texto;
  }

  void aplicar(Map<String, String> valores) {
    for (final l in linhas.where((l) => l.selecionada && l.produtoId == null)) {
      l.campos.addAll(valores);
    }
  }

  List<(LinhaGrade, ProdutoModel)> preparar(
    ProdutoModel base,
    ProdutoCadastroNumberFormat formato, {
    required bool custo,
    required bool estoque,
    required bool fracao,
    required bool gtin,
  }) {
    if (texto != gerado || linhas.isEmpty || base.tipoProduto != 'PRODUTO') {
      throw const FormatException('gradeFormat');
    }
    if (base.codigoDeBarras.isNotEmpty ||
        base.sku.isNotEmpty ||
        (base.detalhes?.codigos.isNotEmpty ?? false)) {
      throw const FormatException('gradeCodes');
    }
    final codigos = <String>{};
    final resultado = <(LinhaGrade, ProdutoModel)>[];
    for (final linha in linhas) {
      final sku = linha.campos['sku']?.trim() ?? '';
      final barras = linha.campos['gtin']?.trim() ?? '';
      if ((gtin || barras.isNotEmpty) && !gtinValido(barras)) {
        throw const FormatException('exigirGtin');
      }
      final extras =
          (linha.campos['variantCodes'] ?? '')
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();
      if (extras.length > 32 || extras.any((c) => c.runes.length > 64)) {
        throw const FormatException('invalid');
      }
      for (final codigo in [sku, barras, ...extras]) {
        if (codigo.isNotEmpty && !codigos.add(codigo.toLowerCase())) {
          throw const FormatException('duplicados');
        }
      }
      if (linha.produtoId != null) continue;
      double? ler(String k, double? padrao) {
        final texto = linha.campos[k]?.trim() ?? '';
        if (texto.isEmpty) return padrao;
        final v = ProdutoCadastroFormUtils.tryParseDecimal(
          texto,
          numberFormat: formato,
        );
        if (v == null ||
            !v.isFinite ||
            v < 0 ||
            (k != 'qty' && (v * 100 - (v * 100).round()).abs() > 1e-6)) {
          throw const FormatException('invalid');
        }
        return v;
      }

      final preco = ler('price', base.precoPendente ? null : base.precoVenda);
      final valorCusto = custo ? ler('cost', base.custoReferencia) : null;
      final qtd =
          estoque
              ? ler('qty', base.objEntradaSaidaProduto?.firstOrNull?.quantidade)
              : null;
      if (qtd != null && !fracao && qtd != qtd.truncate()) {
        throw const FormatException('invalid');
      }
      final nome = '${base.nomeProduto} · ${linha.titulo}';
      if (nome.runes.length > 150) throw const FormatException('gradeName');
      final detalhes = ProdutoDetalhesModel.fromJson({
        ...?base.detalhes?.toJson(),
        'codigoInterno': sku,
        'codigos': extras,
      });
      final grupo = ObjAgrupamento(
        grupoDoProduto: base.objAgrupamento?.grupoDoProduto ?? '',
        gradeId: id,
        atributos: linha.atributos,
      );
      final galeria = base.imagens ?? const <ProdutoImagemModel>[];
      final fotos =
          linha.fotos.isEmpty
              ? galeria
              : galeria
                  .where((f) => linha.fotos.contains(LinhaGrade.chaveFoto(f)))
                  .toList();
      if (linha.fotos.isNotEmpty && fotos.length != linha.fotos.length) {
        throw const FormatException('variantPhotoMissing');
      }
      resultado.add((
        linha,
        base.copyWith(
          nomeProduto: nome,
          imagens: fotos,
          codigoDeBarras: barras,
          detalhes: detalhes,
          objAgrupamento: grupo,
          precoVenda: preco,
          custoVariacao: valorCusto,
          objEntradaSaidaProduto: [
            if (qtd != null && qtd > 0)
              ObjEntradaSaidaProduto(
                quantidade: qtd,
                valorCusto: valorCusto ?? 0,
                valorDaVenda: preco ?? 0,
              ),
          ],
        ),
      ));
    }
    return resultado;
  }
}
