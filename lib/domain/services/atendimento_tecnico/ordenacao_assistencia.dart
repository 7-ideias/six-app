import '../../../data/models/atendimento_tecnico_models.dart';

enum CampoAssistencia {
  cliente('assist.clientDevice'),
  numero('assist.number'),
  status('assist.status'),
  tecnico('assist.technician'),
  criacao('assist.created'),
  entrega('assist.delivery'),
  financeiro('assist.finance'),
  pagamento('atendimentoTecnico.filters.paymentStatus.label'),
  data('atendimentoTecnico.web.dateFilterDialog.filterLabel');

  const CampoAssistencia(this.chave);
  final String chave;
}

class OrdenacaoAssistencia {
  CampoAssistencia campo = CampoAssistencia.criacao;
  bool crescente = false;

  void alternar(CampoAssistencia novo) {
    crescente = campo != novo || !crescente;
    campo = novo;
  }

  void ordenar(
    List<AtendimentoTecnicoModel> itens, {
    required String Function(AtendimentoTecnicoModel) status,
    required DateTime? Function(AtendimentoTecnicoModel) data,
  }) {
    final sentido = crescente ? 1 : -1;
    int comparar<T extends Comparable<dynamic>>(T? a, T? b) {
      if (a == null) return b == null ? 0 : 1;
      if (b == null) return -1;
      return sentido * a.compareTo(b);
    }

    String? texto(String? valor) {
      final normal = valor?.trim().toLowerCase();
      return normal == null || normal.isEmpty ? null : normal;
    }

    int cliente(AtendimentoTecnicoModel a, AtendimentoTecnicoModel b) {
      final nome = comparar(
        texto(a.nomeClienteSnapshot),
        texto(b.nomeClienteSnapshot),
      );
      if (nome != 0) return nome;
      String? equipamento(AtendimentoTecnicoModel item) {
        final e = item.equipamento;
        return texto([e?.marca, e?.modelo].whereType<String>().join(' ')) ??
            texto(e?.tipo);
      }

      return comparar(equipamento(a), equipamento(b));
    }

    int pagamento(AtendimentoTecnicoModel item) =>
        item.operacaoLiquidada || item.valorEmAberto <= 0 ? 1 : 0;
    itens.sort((a, b) {
      final resultado = switch (campo) {
        CampoAssistencia.cliente => cliente(a, b),
        CampoAssistencia.numero => comparar(
          int.tryParse(a.numeroCurto),
          int.tryParse(b.numeroCurto),
        ),
        CampoAssistencia.status => comparar(texto(status(a)), texto(status(b))),
        CampoAssistencia.tecnico => comparar(
          texto(a.nomeTecnicoResponsavelSnapshot),
          texto(b.nomeTecnicoResponsavelSnapshot),
        ),
        CampoAssistencia.criacao => comparar(a.dataCadastro, b.dataCadastro),
        CampoAssistencia.entrega => comparar(
          a.dataEntregaPrevista,
          b.dataEntregaPrevista,
        ),
        CampoAssistencia.financeiro => comparar(
          a.valorEmAberto,
          b.valorEmAberto,
        ),
        CampoAssistencia.pagamento => comparar(pagamento(a), pagamento(b)),
        CampoAssistencia.data => comparar(data(a), data(b)),
      };
      if (resultado != 0) return resultado;
      final numero = comparar(
        int.tryParse(a.numeroCurto),
        int.tryParse(b.numeroCurto),
      );
      return numero != 0 ? numero : a.id.compareTo(b.id);
    });
  }
}
