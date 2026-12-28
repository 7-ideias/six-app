import 'package:flutter/foundation.dart';
import '../../data/models/vendas_mobile_assets_model.dart';
import 'visual_assets_context_controller.dart';

class VendasMobileAssetsContextController
    extends VisualAssetsContextController<VendasMobileAssetsModel> {
  VendasMobileAssetsContextController({
    super.perfilNegocioService,
    super.empresaProvider,
    super.visualAssetSyncService,
    super.manifestCacheService,
  }) : super(kind: 'vendas_mobile', enabled: !kIsWeb);

  @override
  Future<VendasMobileAssetsModel> resolve(String company) =>
      service.vendasMobileAssets(company);

  @override
  VendasMobileAssetsModel decode(Map<String, dynamic> payload) =>
      VendasMobileAssetsModel.fromJson(payload);

  @override
  Map<String, dynamic> encode(VendasMobileAssetsModel value) => value.toJson();

  @override
  Iterable<String> urls(VendasMobileAssetsModel value) =>
      value.assets.map((item) => item.imagemUrl);
}
