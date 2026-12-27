class CategoriaCatalogoModel {
  const CategoriaCatalogoModel({
    required this.id,
    required this.idUnicoDaEmpresa,
    required this.nome,
    required this.descricao,
    required this.tipo,
    required this.ativo,
    required this.itensVinculados,
    this.categoriaPaiId,
    this.camposTecnicos = const [],
    this.criadoEm,
    this.atualizadoEm,
  });
  final String id;
  final String idUnicoDaEmpresa;
  final String nome;
  final String descricao;
  final String tipo;
  final bool ativo;
  final int itensVinculados;
  final String? categoriaPaiId;
  final List<String> camposTecnicos;

  List<CategoriaCatalogoModel> hierarquia(
    Iterable<CategoriaCatalogoModel> lista,
  ) {
    final indice = {
      for (final c in lista)
        if (c.idUnicoDaEmpresa == idUnicoDaEmpresa) c.id: c,
    };
    final visitadas = <String>{};
    final caminho = <CategoriaCatalogoModel>[];
    CategoriaCatalogoModel? atual = this;
    while (atual != null && visitadas.add(atual.id)) {
      caminho.add(atual);
      atual = indice[atual.categoriaPaiId];
    }
    return caminho.reversed.toList();
  }

  String caminho(Iterable<CategoriaCatalogoModel> lista) =>
      hierarquia(lista).map((c) => c.nome).join(' › ');

  List<String> ficha(Iterable<CategoriaCatalogoModel> lista) =>
      hierarquia(lista).expand((c) => c.camposTecnicos).toSet().toList();

  final DateTime? criadoEm;
  final DateTime? atualizadoEm;
  factory CategoriaCatalogoModel.fromJson(Map<String, dynamic> json) {
    return CategoriaCatalogoModel(
      categoriaPaiId: json['categoriaPaiId']?.toString(),
      camposTecnicos:
          (json['camposTecnicos'] as List?)?.whereType<String>().toList() ??
          const [],
      id: json['id']?.toString() ?? json['idCategoria']?.toString() ?? '',
      idUnicoDaEmpresa: json['idUnicoDaEmpresa']?.toString() ?? '',
      nome: json['nome']?.toString() ?? '',
      descricao: json['descricao']?.toString() ?? '',
      tipo: _normalizarTipo(json['tipo']?.toString() ?? 'PRODUTO'),
      ativo: json['ativo'] != false,
      itensVinculados: (json['itensVinculados'] as num?)?.toInt() ?? 0,
      criadoEm: _dateFromJson(json['criadoEm']),
      atualizadoEm: _dateFromJson(json['atualizadoEm']),
    );
  }
  Map<String, dynamic> toRequestJson() {
    return <String, dynamic>{
      'nome': nome,
      'descricao': descricao,
      'tipo': tipo,
      'ativo': ativo,
    };
  }

  static DateTime? _dateFromJson(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static String _normalizarTipo(String value) {
    final String normalizado = value.trim().toUpperCase();
    if (normalizado == 'SERVIÇO' ||
        normalizado == 'SERVIÇOS' ||
        normalizado == 'SERVICOS') {
      return 'SERVICO';
    }
    if (normalizado == 'PRODUTOS') return 'PRODUTO';
    if (normalizado == 'AMBOS') return 'AMBOS';
    if (normalizado == 'SERVICO') return 'SERVICO';
    return 'PRODUTO';
  }
}

class CategoriaCatalogoListResponse {
  const CategoriaCatalogoListResponse({
    required this.idUnicoDaEmpresa,
    required this.total,
    required this.categorias,
  });
  final String idUnicoDaEmpresa;
  final int total;
  final List<CategoriaCatalogoModel> categorias;
  factory CategoriaCatalogoListResponse.fromJson(Map<String, dynamic> json) {
    final dynamic categoriasJson = json['categorias'];
    return CategoriaCatalogoListResponse(
      idUnicoDaEmpresa: json['idUnicoDaEmpresa']?.toString() ?? '',
      total: (json['total'] as num?)?.toInt() ?? 0,
      categorias:
          categoriasJson is List
              ? categoriasJson
                  .whereType<Map>()
                  .map(
                    (item) => CategoriaCatalogoModel.fromJson(
                      Map<String, dynamic>.from(item),
                    ),
                  )
                  .toList(growable: false)
              : const <CategoriaCatalogoModel>[],
    );
  }
}

class CategoriaCatalogoRequest {
  const CategoriaCatalogoRequest({
    required this.nome,
    required this.descricao,
    required this.tipo,
    required this.ativo,
    this.categoriaPaiId,
    this.camposTecnicos,
  });
  final String nome;
  final String descricao;
  final String tipo;
  final bool ativo;
  final String? categoriaPaiId;
  final List<String>? camposTecnicos;
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (categoriaPaiId != null) 'categoriaPaiId': categoriaPaiId,
      if (camposTecnicos != null) 'camposTecnicos': camposTecnicos,
      'nome': nome,
      'descricao': descricao,
      'tipo': tipo,
      'ativo': ativo,
    };
  }
}
