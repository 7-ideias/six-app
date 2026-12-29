import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/commerce_images_service.dart';
import '../../core/services/visual_asset_sync_service.dart';
import '../../providers/empresa_provider.dart';

class ImageWorkspace extends ChangeNotifier {
  ImageWorkspace(this.language, {this.superUser = false, this.area = ''}) {
    EmpresaProvider().addListener(_invalidate);
  }
  final bool superUser;
  bool get canPublishGlobal => superUser || data['canPublishGlobal'] == true;
  final String language;
  String area, search = '', platform = '';
  bool companyOnly = false;
  bool single = false,
      custom = false,
      busy = false,
      closed = false,
      invalid = false;
  ImageFailure? failure;
  RowData data = {};
  CommerceImagesService? api;
  RowData get state => data['state'] ?? {};
  RowData get drafts => state['drafts'] ?? {};
  RowData get active => state['active'] ?? {};
  List<RowData> rows(String name) =>
      (data[name] as List? ?? []).cast<RowData>();
  List<RowData> get slots => rows('slots');
  List<String> get areas =>
      slots.map((s) => s['area'] as String).toSet().toList();
  RowData? slot(String id) => slots.where((s) => s['id'] == id).firstOrNull;
  RowData? pair(RowData s) {
    final id = s['id'] as String;
    final other =
        id.contains('_WEB_')
            ? id.replaceFirst('_WEB_', '_MOBILE_')
            : id.replaceFirst('_MOBILE_', '_WEB_');
    return other == id ? null : slot(other);
  }

  List<RowData> get resets =>
      slots
          .where(
            (s) =>
                (area.isEmpty || s['area'] == area) &&
                (active.containsKey(s['id']) || drafts.containsKey(s['id'])),
          )
          .toList();
  String? url(String id) {
    if (superUser) {
      return data['defaults']?[id];
    }
    final entry = drafts[id] ?? active[id];
    if (entry?['image'] == null) return data['defaults']?[id];
    return '${CommerceImagesService.prefix}${entry['image']}';
  }

  void _invalidate() {
    if (superUser) return;
    invalid = true;
    data = {};
    failure = const ImageFailure(401);
    notifyListeners();
  }

  @override
  void dispose() {
    closed = true;
    EmpresaProvider().removeListener(_invalidate);
    super.dispose();
  }

  Future<bool> run([
    Future<void> Function(CommerceImagesService api)? operation,
  ]) async {
    if (busy || invalid || closed) return false;
    busy = true;
    failure = null;
    notifyListeners();
    try {
      api ??= CommerceImagesService(
        await AuthService().getEmpresaId() ?? '',
        language,
        superUser: superUser,
      );
      if (invalid || closed) return false;
      if (operation != null) await operation(api!);
      final next = await api!.load();
      if (invalid || closed) return false;
      data = next;
      return true;
    } on ImageFailure catch (e) {
      failure = e;
      if (e.status == 401 || e.status == 402 || e.status == 403) {
        data = {};
      }
    } catch (_) {
      failure = const ImageFailure(500);
    } finally {
      busy = false;
      if (!closed) notifyListeners();
    }
    return false;
  }

  Future<bool> change(
    String action,
    Iterable<String> ids, {
    String? source,
    Uint8List? bytes,
  }) => run((service) async {
    await service.request(
      'POST',
      fields: {
        'revision': '${state['revision'] ?? -1}',
        'action': action,
        'slots': ids.join(','),
        if (source != null) 'source': source,
      },
      bytes: bytes,
    );
    if (action == 'publish') {
      await VisualAssetSyncService.instance.synchronize(notifyWhenSame: true);
    }
  });
}
