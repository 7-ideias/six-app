import 'package:flutter/foundation.dart';
import '../../data/models/atendimento_mobile_assets_model.dart';
import 'visual_assets_context_controller.dart';

class AtendimentoMobileAssetsContextController
    extends VisualAssetsContextController<AtendimentoMobileAssetsModel> {
  AtendimentoMobileAssetsContextController({
    super.perfilNegocioService,
    super.empresaProvider,
    super.visualAssetSyncService,
    super.manifestCacheService,
  }) : super(kind: 'atendimento_mobile', enabled: !kIsWeb);

  @override
  Future<AtendimentoMobileAssetsModel> resolve(String company) =>
      service.atendimentoMobileAssets(company);

  @override
  AtendimentoMobileAssetsModel decode(Map<String, dynamic> payload) =>
      AtendimentoMobileAssetsModel.fromJson(payload);

  @override
  Map<String, dynamic> encode(AtendimentoMobileAssetsModel value) =>
      value.toJson();

  @override
  Iterable<String> urls(AtendimentoMobileAssetsModel value) =>
      value.assets.map((item) => item.imagemUrl);
}
