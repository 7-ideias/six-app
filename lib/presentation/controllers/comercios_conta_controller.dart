import 'package:flutter/foundation.dart';
import '../../data/models/colaborador_convite_model.dart';
import '../../domain/services/usuario/comercios_da_conta.dart';
import '../../domain/services/usuario/usuario_service.dart';

class ComerciosContaController extends ChangeNotifier {
  late Future<List<EmpresaVinculoWebModel>> comercios = UsuarioService().listarEmpresasVinculadas();
  String nome = '';
  bool enviando = false;
  String? mensagem;
  String? comercioCriado;
  bool _disposed = false;

  void atualizarNome(String value) {
    nome = value.trim();
    mensagem = null;
    notifyListeners();
  }

  void recarregar() {
    comercios = UsuarioService().listarEmpresasVinculadas();
    notifyListeners();
  }

  Future<void> criar() async {
    if (enviando || nome.isEmpty || comercioCriado != null) return;
    final nomeEnviado = nome;
    enviando = true;
    mensagem = null;
    notifyListeners();
    try {
      await ComerciosDaConta().criar(nomeEnviado);
      if (_disposed) return;
      nome = '';
      comercioCriado = nomeEnviado;
    } catch (_) {
      mensagem = 'failed';
    } finally {
      enviando = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
