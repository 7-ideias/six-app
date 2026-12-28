import 'package:flutter/foundation.dart';
import '../../data/models/web_header_assets_model.dart';
import 'visual_assets_context_controller.dart';

class WebHeaderAssetsContextController
    extends VisualAssetsContextController<WebHeaderAssetsModel> {
  WebHeaderAssetsContextController({
    super.perfilNegocioService,
    super.empresaProvider,
    super.visualAssetSyncService,
    super.manifestCacheService,
  }) : super(kind: 'web_header', enabled: kIsWeb);

  bool get isLoading => loading;
  @override
  Future<WebHeaderAssetsModel> resolve(String company) =>
      service.webHeaderAssets(company);

  @override
  WebHeaderAssetsModel decode(Map<String, dynamic> payload) =>
      WebHeaderAssetsModel.fromJson({
        ...payload,
        'perfilNegocio': {'perfil': <String, dynamic>{}},
      });

  @override
  Map<String, dynamic> encode(WebHeaderAssetsModel value) =>
      value.toVisualManifest();

  @override
  Iterable<String> urls(WebHeaderAssetsModel value) =>
      value.assets.map((item) => item.imagemUrl);
}
