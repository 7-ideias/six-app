import 'package:flutter/foundation.dart';
import '../../data/models/gestao_mobile_assets_model.dart';
import 'visual_assets_context_controller.dart';

class GestaoMobileAssetsContextController
    extends VisualAssetsContextController<GestaoMobileAssetsModel> {
  GestaoMobileAssetsContextController({
    super.perfilNegocioService,
    super.empresaProvider,
    super.visualAssetSyncService,
    super.manifestCacheService,
  }) : super(kind: 'gestao_mobile_cards', enabled: !kIsWeb);

  @override
  Future<GestaoMobileAssetsModel> resolve(String company) =>
      service.gestaoMobileAssets(company);

  @override
  GestaoMobileAssetsModel decode(Map<String, dynamic> payload) =>
      GestaoMobileAssetsModel.fromJson(payload);

  @override
  Map<String, dynamic> encode(GestaoMobileAssetsModel value) => value.toJson();

  @override
  Iterable<String> urls(GestaoMobileAssetsModel value) =>
      value.assets.map((item) => item.imagemUrl);
}
