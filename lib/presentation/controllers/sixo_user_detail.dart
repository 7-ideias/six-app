import 'package:flutter/foundation.dart';

import '../../core/services/admin_portal_service.dart';
import 'sixo_directory.dart';

/// A listagem é a fonte dos vínculos ADMIN e da última entrada. O detalhe
/// traz os contatos atuais e também empresas em que o usuário é colaborador.
class SixoUserDetail extends ChangeNotifier {
  SixoUserDetail(this.user, this._service);

  final AdminPortalService _service;
  DirectoryUser user;
  AdminUsuarioDetalhe? detail;
  bool loading = true;
  bool failed = false;
  int _generation = 0;
  bool _disposed = false;

  String _contact(String key, String fallback) {
    final value = detail?.dadosPessoais[key]?.toString().trim() ?? '';
    return value.isEmpty ? fallback.trim() : value;
  }

  String get email => _contact('email', user.email);
  String get phone => _contact('celular', user.celular);

  // Sem a seção de contas, o indicador individual de plano pago é
  // insuficiente para deduzir quantos comércios têm ou não têm assinatura.
  Map<String, int> get counts =>
      user.hasAccounts
          ? {
            'admins': user.admins.length,
            'staff': user.staff,
            'paid': user.paidCount,
            'unpaid': user.unpaidCount,
          }
          : const {};

  Future<DirectoryUser> _directoryEntry() async {
    final users = await _service.listarUsuariosSixo();
    return users.firstWhere((u) => u.identificador == user.identificador);
  }

  Future<void> load({bool refresh = true}) async {
    if (_disposed) return;
    final generation = ++_generation;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final id = user.identificador;
      if (id.isEmpty) throw StateError('Missing user identifier');
      final row = refresh ? await _directoryEntry() : user;
      if (generation != _generation) return;
      final result = await _service.buscarUsuarioSixo(id);
      if (generation != _generation) return;
      if (result.identificador != id) throw StateError('User changed');
      user = row;
      detail = result;
    } catch (_) {
      if (generation != _generation) return;
      failed = true;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refreshAccounts() async {
    if (_disposed || loading) return;
    final generation = ++_generation;
    try {
      final row = await _directoryEntry();
      if (generation != _generation) return;
      user = row;
      failed = false;
    } catch (_) {
      if (generation != _generation) return;
      failed = true;
    }
    notifyListeners();
  }

  Future<void> changeOnboarding(bool complete) async {
    final current = detail;
    if (_disposed || current == null) throw StateError('Unavailable user');
    final result = await _service
        .atualizarOnboardingInicial(
          idUsuario: current.identificador,
          fezOnboardingInicial: complete,
        )
        .timeout(const Duration(seconds: 30));
    if (_disposed) return;
    if (result.identificador != current.identificador ||
        result.fezOnboardingInicial != complete) {
      throw StateError('Onboarding not confirmed');
    }
    detail = result;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
