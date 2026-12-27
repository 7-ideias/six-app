import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/auth_service.dart';

class RascunhosAtendimento {
  String? _escopoInicial;
  final _auth = AuthService();

  Future<String?> _prefixo() async {
    final usuario = await _auth.getUserId();
    final empresa = await _auth.getEmpresaId();
    if (usuario == null || usuario.isEmpty || empresa == null || empresa.isEmpty) {
      return null;
    }
    return 'assistencia.rascunho.v1.${Uri.encodeComponent(usuario)}/${Uri.encodeComponent(empresa)}/';
  }

  Future<List<RascunhoAtendimento>> listar() async {
    final prefixo = await _prefixo();
    _escopoInicial = prefixo;
    if (prefixo == null) return [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final lista = <RascunhoAtendimento>[];
    for (final chave in prefs.getKeys().where((k) => k.startsWith(prefixo))) {
      final texto = prefs.getString(chave);
      if (texto == null) continue;
      lista.add(RascunhoAtendimento(chave, jsonDecode(texto) as Map<String, dynamic>));
    }
    lista.sort((a, b) => b.atualizadoEm.compareTo(a.atualizadoEm));
    return lista;
  }

  Future<String> salvar(String? chave, Map<String, dynamic> dados) async {
    final prefixo = await _prefixo();
    if (prefixo == null || prefixo != _escopoInicial || (chave != null && !chave.startsWith(prefixo))) {
      throw StateError('Invalid draft scope');
    }
    final destino = chave ?? '$prefixo${const Uuid().v4()}';
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(destino, jsonEncode({
      ...dados,
      'atualizadoEm': DateTime.now().toUtc().toIso8601String(),
    }));
    if (!ok) throw StateError('Draft write failed');
    return destino;
  }

  Future<void> remover(String chave) async {
    final prefixo = await _prefixo();
    if (prefixo == null || !chave.startsWith(prefixo)) throw StateError('Invalid draft scope');
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(chave)) throw StateError('Draft removal failed');
  }
}

class RascunhoAtendimento {
  const RascunhoAtendimento(this.chave, this.dados);

  final String chave;
  final Map<String, dynamic> dados;
  String? nomeClienteAtual(Map<String, String> nomes) {
    final id = dados['cliente']?.toString().trim() ?? '';
    final atual = id.isEmpty ? null : nomes[id]?.trim();
    if (atual != null && atual.isNotEmpty) return atual;
    final salvo = dados['nomeCliente']?.toString().trim();
    return salvo == null || salvo.isEmpty ? null : salvo;
  }

  String get atualizadoEm => dados['atualizadoEm'] as String;
}
