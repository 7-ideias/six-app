import '../core/utils/company_time.dart';
import 'package:flutter/foundation.dart';
import '../data/models/support_metrics.dart';
import '../data/models/chat_suporte_models.dart';
import 'chat_suporte_provider.dart';

class SupportDeskController extends ChangeNotifier {
  SupportDeskController(this.chat, bool conversation, this.locale)
    : item = conversation ? chat.conversaSelecionada : null,
      times = chat.minutos.map((v) => '$v').toList(),
      agent = chat.usuario ?? '' {
    display = chat.nome(agent);
    reload();
  }
  final ChatSuporteProvider chat;
  final ChatSuporteConversaModel? item;
  final String locale;
  final List<String> times;
  String display = '', agent, note = '', target = '', filter = '', notice = '';
  int days = 30;
  bool busy = false, closed = false;
  SupportMetrics? metrics;
  bool get canTransfer =>
      item?.status == ChatSuporteStatus.emAtendimento &&
      (chat.gestor || item?.idSuperResponsavel == chat.usuario);
  bool get available => chat.equipe.any(
    (e) => e['id'] == chat.usuario && e['disponivel'] == true,
  );
  Map<String, String> get agents => {
    for (final e in chat.equipe) e['id']: e['nome'],
  };
  Map<String, String> targets(String queue) => {
    '': queue,
    for (final e in chat.equipe)
      if (e['disponivel'] == true &&
          e['id'] != item?.idSuperResponsavel &&
          e['id'] != item?.idSolicitante)
        e['id']: e['nome'],
  };
  Future<bool> run(
    Future<void> Function() action, {
    bool saving = false,
  }) async {
    if (busy || closed) return false;
    busy = true;
    notice = '';
    notifyListeners();
    try {
      await action();
      if (saving) notice = 'saved';
      return true;
    } catch (_) {
      notice = 'error';
      return false;
    } finally {
      busy = false;
      if (!closed) notifyListeners();
    }
  }

  Future<bool> reload() => run(() async {
    await chat.refreshTeam();
    if (closed) return;
    times.setAll(0, chat.minutos.map((e) => '$e'));
    display = chat.nome(agent);
    if (item != null) {
      await chat.atualizarDetalhe(item!, force: true);
    } else if (chat.gestor) {
      await loadMetrics();
    }
  });
  Future<void> loadMetrics() async {
    metrics = SupportMetrics(
      await chat.painel(days, filter.isEmpty ? null : filter),
      DateTime.now(),
      days,
      locale,
    );
  }

  void select(String id) {
    agent = id;
    display = chat.nome(id);
    notifyListeners();
  }

  void changeTarget(String id) {
    target = id;
    notifyListeners();
  }

  Future<bool> transfer() => run(() async {
    if (chat.conversaSelecionada?.id != item?.id ||
        chat.conversaSelecionada?.idSuperResponsavel !=
            item?.idSuperResponsavel ||
        !await chat.transferir(target.isEmpty ? null : target, note.trim())) {
      throw StateError('changed');
    }
  });
  Future<bool> change(Map<String, dynamic> data) =>
      run(() => chat.configurar(data), saving: true);
  void save() {
    final mins = times.map((s) => int.tryParse(s) ?? 0).toList();
    if (display.trim().isEmpty ||
        mins.any((v) => v < 1 || v > 1440) ||
        [0, 1, 2].any((i) => mins[i] >= mins[i + 1])) {
      notice = 'invalid';
      notifyListeners();
      return;
    }
    run(() async {
      if (display.trim() != chat.nome(agent)) {
        await chat.configurar({'usuario': agent, 'nome': display.trim()});
      }
      if (!listEquals(mins, chat.minutos)) {
        await chat.configurar({'minutos': mins});
      }
    }, saving: true);
  }

  Map<String, String> get info {
    final x = item!.contexto;
    final offset = int.tryParse(x['fuso'] ?? '');
    return {
      for (final e
          in {
            'country': 'pais',
            'language': 'idioma',
            'platform': 'plataforma',
            'os': 'sistema',
            'version': 'versao',
            'profile': 'perfil',
            'plan': 'plano',
            'registered': 'cadastro',
          }.entries)
        if (x[e.value] != null) e.key: x[e.value]!,
      if (x['zona'] != null)
        'local':
            '${CompanyTime.fromInstant(DateTime.now(), x["zona"]!).toString().substring(11, 16)} · ${x["zona"]}'
      else if (offset != null)
        'local':
            '${DateTime.now().toUtc().add(Duration(minutes: offset)).toString().substring(11, 16)} UTC${offset < 0 ? "-" : "+"}${offset.abs() ~/ 60}:${(offset.abs() % 60).toString().padLeft(2, "0")}',
      if (chat.detalhe['cadastro'] != null)
        'registered': chat.detalhe['cadastro'],
      if (chat.detalhe['plano'] != null) 'plan': chat.detalhe['plano'],
      'previous': '${chat.detalhe["anteriores"] ?? 0}',
    };
  }

  List<String> get history =>
      ((chat.detalhe['transferencias'] as List?) ?? []).reversed
          .map(
            (e) =>
                '${DateTime.tryParse(e["em"] ?? "")?.toLocal().toString().substring(0, 16) ?? ""} · ${chat.nome(e["autor"])}\n${chat.nome(e["origem"])} → ${chat.nome(e["destino"])}${e["nota"] == null ? "" : "\n${e["nota"]}"}',
          )
          .toList();
  @override
  void dispose() {
    closed = true;
    super.dispose();
  }
}
