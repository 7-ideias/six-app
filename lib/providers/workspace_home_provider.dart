import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/connection_monitor.dart';
import 'package:flutter/foundation.dart';
import 'package:sixpos/data/models/operational_procedure_persistence_models.dart';
import 'package:sixpos/domain/services/operational_procedures/operational_procedure_service.dart';
import 'package:sixpos/data/services/workspace_home/workspace_home_api_client.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/domain/services/workspace_home/workspace_home_service.dart';

@immutable
class WorkspaceHomeBlock {
  const WorkspaceHomeBlock({
    this.data,
    this.loading = false,
    this.failed = false,
    this.updatedAt,
  });
  final WorkspaceHomeModel? data;
  final bool loading;
  final bool failed;
  final DateTime? updatedAt;
  bool available(WorkspaceHomeSection section) =>
      data?.toJson()[section.jsonKey]?['available'] == true;
}

class WorkspaceHomeProvider extends ChangeNotifier {
  WorkspaceHomeProvider({
    WorkspaceHomeService? service,
    this.segmented = true,
    this.cashOnly = false,
    this.canLoad,
  }) : _service = service ?? DefaultWorkspaceHomeService() {
    ConnectionMonitor.instance.recovered.addListener(_recover);
  }

  Future<void> _recover() async {
    final generation = _generation;
    await _pending;
    if (_disposed || generation != _generation || !_allowed) return;
    _procedureSummary = null;
    await reload();
  }

  final WorkspaceHomeService _service;
  final bool segmented;
  final bool cashOnly;
  bool sessionMode = false;
  bool hidden = false;
  bool get retired => _disposed;
  String? get scope => _scope;
  String get _privacyKey => 'six.today.private.${_scope?.split('|').first}';
  void period(bool session) {
    sessionMode = session;
    _notify();
  }

  Future<void> privacy() async {
    hidden = !hidden;
    _notify();
    if (_scope == null) return;
    final key = _privacyKey;
    final value = hidden;
    try {
      await (await SharedPreferences.getInstance()).setBool(key, value);
    } catch (_) {
      /* Keep the session preference. */
    }
  }

  Future<void> refreshCash({bool staleOnly = false}) async {
    final generation = _generation;
    await _pending;
    if (generation != _generation ||
        _disposed ||
        !_allowed ||
        ConnectionMonitor.instance.paused) {
      return;
    }
    final last = block(WorkspaceHomeSection.cash).updatedAt;
    if (staleOnly &&
        last != null &&
        DateTime.now().difference(last).inSeconds < 60) {
      return;
    }
    await reloadSection(WorkspaceHomeSection.cash);
  }

  final bool Function()? canLoad;
  bool get _allowed => canLoad?.call() ?? true;
  final Map<WorkspaceHomeSection, WorkspaceHomeBlock> _blocks = {};
  WorkspaceHomeModel? _home;
  bool _loading = false;
  bool _disposed = false;
  String? _errorCode;
  String? _scope;
  Future<OperationalProcedureAnalytics>? _procedureSummary;
  String? _procedureLocale;

  Future<OperationalProcedureAnalytics>? procedureSummary(String locale) {
    final scope = _scope;
    if (scope == null || cashOnly) return null;
    if (_procedureLocale != locale) _procedureSummary = null;
    _procedureLocale = locale;
    return _procedureSummary ??= _fetchProcedureSummary(scope, locale);
  }

  void reloadProcedureSummary() {
    _procedureSummary = null;
    _notify();
  }

  Future<OperationalProcedureAnalytics> _fetchProcedureSummary(
    String scope,
    String locale,
  ) async {
    final service = _service as WorkspaceHomeSectionsService;
    final generation = _generation;
    Future<void> checkScope() async {
      if (await service.currentScope() != scope ||
          _scope != scope ||
          generation != _generation ||
          _disposed) {
        throw StateError('Home context changed');
      }
    }

    await checkScope();
    final result = await OperationalProcedureService(
      localeTag: locale,
    ).fetchHomeSummary().timeout(const Duration(seconds: 20));
    await checkScope();
    return result;
  }

  int _loadRevision = 0;
  int _generation = 0;
  Future<void>? _pending;

  WorkspaceHomeModel? get home => _home;
  bool get loading => _loading;
  String? get errorCode => _errorCode;
  bool get hasError => _errorCode != null;
  int get loadRevision => _loadRevision;
  WorkspaceHomeBlock block(WorkspaceHomeSection section) =>
      _blocks[section] ??
      WorkspaceHomeBlock(data: _home, loading: _loading, failed: hasError);

  Future<void> load({Set<WorkspaceHomeSection>? sections}) {
    if (_disposed || !_allowed) return Future.value();
    return _pending ??= _load(
      cashOnly
          ? {WorkspaceHomeSection.cash}
          : sections ?? WorkspaceHomeSection.values.toSet(),
    );
  }

  Future<void> _load(Set<WorkspaceHomeSection> sections) async {
    final generation = _generation;
    bool active() => !_disposed && generation == _generation;
    _loading = true;
    _errorCode = null;
    for (final section in sections) {
      final previous = block(section);
      _blocks[section] = WorkspaceHomeBlock(
        data: previous.data,
        loading: true,
        updatedAt: previous.updatedAt,
      );
    }
    _notify();
    try {
      final service = _service;
      if (!segmented ||
          service is! WorkspaceHomeSectionsService ||
          !(service as WorkspaceHomeSectionsService).supportsSections) {
        final result = await service.buscarHome();
        if (!active()) return;
        _home = result;
        for (final section in sections) {
          _blocks[section] = WorkspaceHomeBlock(
            data: result,
            updatedAt: DateTime.now(),
          );
        }
      } else {
        final sectionsService = service as WorkspaceHomeSectionsService;
        final scope = await sectionsService.currentScope();
        if (!active()) return;
        if (_scope != scope ||
            sections.length == WorkspaceHomeSection.values.length) {
          _procedureSummary = null;
        }
        if (_scope != scope) {
          _home = null;
          _blocks.clear();
          // A new account/company must load every block, including on single-block retry.
          sections =
              cashOnly
                  ? {WorkspaceHomeSection.cash}
                  : WorkspaceHomeSection.values.toSet();
          for (final section in sections) {
            _blocks[section] = const WorkspaceHomeBlock(loading: true);
          }
          _scope = scope;
          sessionMode = false;
          hidden = true;
          try {
            final prefs = await SharedPreferences.getInstance();
            if (!active()) return;
            hidden = prefs.getBool(_privacyKey) ?? false;
          } catch (_) {
            if (!active()) return;
            hidden = false;
          }
        }
        _notify();
        final queue = sections.toList();
        int next = 0;
        Future<void> worker() async {
          while (active() && next < queue.length) {
            final section = queue[next++];
            final previous = _blocks[section]!;
            try {
              final result = await sectionsService.buscarSecao(section, scope);
              final currentScope = await sectionsService.currentScope();
              if (!active()) return;
              if (scope != currentScope) {
                clear();
                return;
              }
              _blocks[section] = WorkspaceHomeBlock(
                data: result,
                updatedAt: DateTime.now(),
              );
            } catch (error) {
              if (!active()) return;
              // Never keep data from a session/company that changed mid-request.
              try {
                if (await sectionsService.currentScope() != scope) {
                  if (active()) clear();
                  return;
                }
              } catch (_) {
                if (active()) clear();
                return;
              }
              if (!active()) return;
              _blocks[section] = WorkspaceHomeBlock(
                data:
                    error is WorkspaceHomeApiException &&
                            (error.statusCode == 401 || error.statusCode == 403)
                        ? null
                        : previous.data,
                failed: true,
                updatedAt: previous.updatedAt,
              );
            }
            _notify();
          }
        }

        await Future.wait(
          List.generate(queue.length.clamp(0, 3), (_) => worker()),
        );
        if (!active()) return;
        final data = <String, dynamic>{};
        for (final section in WorkspaceHomeSection.values) {
          final result = _blocks[section]?.data?.toJson();
          if (result != null) {
            data['date'] = result['date'];
            data['timeZone'] = result['timeZone'];
            data[section.jsonKey] = result[section.jsonKey];
          }
        }
        if (data.isNotEmpty) _home = WorkspaceHomeModel.fromJson(data);
        if (_blocks.values.any((block) => block.failed)) {
          _errorCode = 'workspace.home.error.load';
        }
      }
      _loadRevision++;
    } catch (_) {
      if (active()) {
        _errorCode = 'workspace.home.error.load';
        if (_service is WorkspaceHomeSectionsService && segmented) {
          _home = null;
          _scope = null;
          _blocks.clear();
        }
        for (final section in sections) {
          final previous = _blocks[section];
          _blocks[section] = WorkspaceHomeBlock(
            data: previous?.data,
            failed: true,
            updatedAt: previous?.updatedAt,
          );
        }
      }
    } finally {
      if (active()) {
        _loading = false;
        _pending = null;
        _notify();
      }
    }
  }

  Future<void> reload() => load();
  Future<void> reloadSection(WorkspaceHomeSection section) =>
      load(sections: {section});

  void clear() {
    _generation++;
    hidden = true;
    sessionMode = false;
    _procedureSummary = null;
    _pending = null;
    _home = null;
    _scope = null;
    _blocks.clear();
    _errorCode = null;
    _loading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    ConnectionMonitor.instance.recovered.removeListener(_recover);
    _disposed = true;
    _blocks.clear();
    _home = null;
    _scope = null;
    _generation++;
    super.dispose();
  }
}
