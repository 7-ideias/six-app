import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';

/// Limites de interface em caracteres visíveis, incluindo a pontuação da máscara.
enum CampoPessoa {
  nome(200),
  nomeSocial(120),
  nomeDeGuerra(10),
  contatoResponsavel(120),
  email(254),
  telefone(32),
  celular(32),
  documento(64),
  cpf(32),
  rg(32),
  cep(20),
  logradouro(200),
  numero(20),
  complemento(120),
  bairro(100),
  cidade(100),
  uf(80),
  estado(80),
  pais(80),
  observacoes(1000),
  condicoesPagamento(500),
  limiteCredito(18),
  prazo(4),
  numeroContrato(64),
  cargo(100),
  departamento(100),
  dataNascimento(10),
  dataInicio(10),
  dataTermino(10),
  cargaHoraria(10),
  valorBase(18),
  diaPagamento(2),
  banco(100),
  agencia(20),
  conta(34),
  chavePix(254),
  escopoServico(1000);

  const CampoPessoa(this.limite);
  final int limite;
}

bool emailCadastroValido(String email) {
  final partes = email.trim().split('@');
  if (partes.length != 2 ||
      partes.first.isEmpty ||
      partes.first.length > 64 ||
      partes.first.startsWith('.') ||
      partes.first.endsWith('.') ||
      partes.first.contains('..') ||
      RegExp(r'[\s,;<>]').hasMatch(email.trim())) {
    return false;
  }
  final dominio = partes.last.split('.');
  return dominio.length > 1 &&
      dominio.last.length >= 2 &&
      dominio.every(
        (s) =>
            s.isNotEmpty &&
            s.length <= 63 &&
            !s.startsWith('-') &&
            !s.endsWith('-') &&
            RegExp(r'^[\p{L}\p{M}\p{N}-]+$', unicode: true).hasMatch(s),
      );
}

class EntradaPessoa extends TextInputFormatter {
  EntradaPessoa(this.campo, {required this.brasil, this.pj = false});
  final CampoPessoa campo;
  final bool brasil, pj;

  static bool noBrasil(BuildContext context) =>
      (context.read<LocaleSettingsProvider?>()?.countryCode ??
              WidgetsBinding.instance.platformDispatcher.locale.countryCode ??
              '')
          .toUpperCase() ==
      'BR';

  bool get _fone =>
      campo == CampoPessoa.telefone || campo == CampoPessoa.celular;
  bool get _doc => campo == CampoPessoa.documento || campo == CampoPessoa.cpf;
  bool get _data => const {
    CampoPessoa.dataNascimento,
    CampoPessoa.dataInicio,
    CampoPessoa.dataTermino,
  }.contains(campo);

  int get limite {
    if (brasil) {
      if (campo == CampoPessoa.cep) return 9;
      if (campo == CampoPessoa.uf) return 2;
      if (_doc) return pj ? 18 : 14;
    }
    return campo.limite;
  }

  static Widget contador(
    BuildContext context, {
    required int currentLength,
    required int? maxLength,
    required bool isFocused,
  }) {
    final max = maxLength!;
    final saldo = max - currentLength;
    final texto = context
        .t(saldo < 0 ? 'people.counter.excess' : 'people.counter.remaining')
        .replaceAll('{n}', saldo.abs().toString());
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(
        '$currentLength/$max · $texto',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color:
              saldo < 0
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  static String _agrupar(String valor, Map<int, String> separadores) {
    final buffer = StringBuffer();
    for (var i = 0; i < valor.length; i++) {
      buffer.write(separadores[i] ?? '');
      buffer.write(valor[i]);
    }
    return buffer.toString();
  }

  String formatar(String texto) {
    if (texto.isEmpty) return texto;
    if (campo == CampoPessoa.nomeDeGuerra) {
      return texto
          .replaceAll(NomeDeGuerra._espacos, ' ')
          .replaceFirst(RegExp(r'^ +'), '');
    }
    if (campo == CampoPessoa.email) return texto.replaceAll(RegExp(r'\s+'), '');
    if (campo == CampoPessoa.prazo || campo == CampoPessoa.diaPagamento) {
      return texto.replaceAll(RegExp(r'\D'), '');
    }
    if (_data) {
      return _agrupar(texto.replaceAll(RegExp(r'\D'), ''), {4: '-', 6: '-'});
    }
    if (!brasil) return texto;
    if (campo == CampoPessoa.uf) {
      return texto.replaceAll(RegExp('[^a-zA-Z]'), '').toUpperCase();
    }
    if (campo == CampoPessoa.cep) {
      return _agrupar(texto.replaceAll(RegExp(r'\D'), ''), {5: '-'});
    }
    if (_doc) {
      final valor = texto.toUpperCase().replaceAll(
        RegExp(pj ? '[^0-9A-Z]' : '[^0-9]'),
        '',
      );
      if (pj && valor.length > 12) {
        final digitos = valor.substring(12).replaceAll(RegExp(r'\D'), '');
        return _agrupar(valor.substring(0, 12) + digitos, {
          2: '.',
          5: '.',
          8: '/',
          12: '-',
        });
      }
      return _agrupar(
        valor,
        pj ? {2: '.', 5: '.', 8: '/', 12: '-'} : {3: '.', 6: '.', 9: '-'},
      );
    }
    if (_fone) {
      if (texto.startsWith('+') && !texto.startsWith('+55')) {
        return '+${texto.substring(1).replaceAll(RegExp(r'[^0-9 ()-]'), '')}';
      }
      var n = texto.replaceAll(RegExp(r'\D'), '');
      final ddi =
          texto.startsWith('+55') || (n.startsWith('55') && n.length >= 12);
      if (ddi) n = n.substring(2);
      if (n.length > 11) return texto;
      final prefixo = ddi ? '+55' : '';
      if (n.isEmpty) return prefixo;
      return '${ddi ? '+55 ' : ''}(${_agrupar(n, {2: ') ', n.length > 10 ? 7 : 6: '-'})}';
    }
    return texto;
  }

  /// Não modifica identificadores legados ou internacionais ao abrir o cadastro.
  String inicial(String texto) {
    if (!brasil || texto.isEmpty) return texto;
    if (_doc &&
        !(pj ? RegExp(r'^[A-Za-z0-9]{12}\d{2}$') : RegExp(r'^\d{11}$'))
            .hasMatch(texto)) {
      return texto;
    }
    if (campo == CampoPessoa.cep && !RegExp(r'^\d{8}$').hasMatch(texto)) {
      return texto;
    }
    if (_fone && !RegExp(r'^(?:\+55)?\d{10,11}$').hasMatch(texto)) return texto;
    return (_doc || _fone || campo == CampoPessoa.cep)
        ? formatar(texto)
        : texto;
  }

  /// A pontuação visual não altera a chave de consulta nem o contrato da API.
  String paraApi(String valor, {String? original}) {
    if (original != null && inicial(original) == valor) return original;
    if (!brasil) return valor;
    if (_doc || campo == CampoPessoa.cep) {
      return valor.replaceAll(RegExp(r'[./-]'), '');
    }
    if (_fone && valor.contains('(')) {
      return valor.replaceAll(RegExp(r'[() -]'), '');
    }
    return valor;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    final raw = newValue.text;
    final novo = formatar(raw);
    if (novo == raw) return newValue;
    // Ao apagar um separador automático, mova o cursor para antes dele.
    if (novo == oldValue.text &&
        raw.length < novo.length &&
        newValue.selection.isCollapsed) {
      return oldValue.copyWith(
        selection: TextSelection.collapsed(
          offset: newValue.selection.extentOffset.clamp(0, novo.length),
        ),
      );
    }
    // Mantém o cursor junto ao caractere editado, inclusive ao colar no meio.
    int pos(int offset) {
      if (offset < 0 || offset >= raw.length) return novo.length;
      if (offset == 0) return 0;
      if (campo == CampoPessoa.email || campo == CampoPessoa.nomeDeGuerra) {
        return formatar(raw.substring(0, offset)).length;
      }
      final util = RegExp(r'[A-Za-z0-9+]');
      var faltam = util.allMatches(raw.substring(offset)).length;
      if (faltam == 0) return novo.length;
      for (var i = novo.length - 1; i >= 0; i--) {
        if (util.hasMatch(novo[i]) && --faltam == 0) return i;
      }
      return 0;
    }

    return TextEditingValue(
      text: novo,
      selection: TextSelection(
        baseOffset: pos(newValue.selection.baseOffset),
        extentOffset: pos(newValue.selection.extentOffset),
      ),
    );
  }
}

abstract final class NomeDeGuerra {
  static final _espacos = RegExp(r'\p{Zs}+', unicode: true);
  static final _texto = RegExp(
    r"^[\p{L}\p{Nd}][\p{L}\p{M}\p{Nd} .’'_-]*$",
    unicode: true,
  );

  static String normalizar(String valor) =>
      valor.replaceAll(_espacos, ' ').replaceAll(RegExp(r'^ +| +$'), '');

  static bool valido(String? valor) {
    final nome = normalizar(valor ?? '');
    final tamanho = nome.characters.length;
    return tamanho >= 2 &&
        tamanho <= CampoPessoa.nomeDeGuerra.limite &&
        !nome.contains(RegExp('[\u20e3\ufe0f]')) &&
        _texto.hasMatch(nome);
  }
}
