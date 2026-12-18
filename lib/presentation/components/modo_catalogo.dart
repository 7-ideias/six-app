import 'six_cached_network_image.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/perfil_negocio_service.dart';
import 'package:sixpos/data/models/atendimento_mobile_assets_model.dart';

Future<AtendimentoMobileAssetsModel?> artesCadastro() async {
  final api=PerfilNegocioService();
  try {return await api.atendimentoMobileAssets(await api.empresaAtual());}
  catch(_){return null;}
  finally{api.dispose();}
}

class ArteCadastro extends StatelessWidget {
  const ArteCadastro({super.key,required this.artes,required this.icon,required this.color});
  final Future<AtendimentoMobileAssetsModel?> artes;
  final IconData icon;
  final Color color;
  @override Widget build(BuildContext context)=>FutureBuilder<AtendimentoMobileAssetsModel?>(
    future:artes,builder:(_,snapshot){
      final url=snapshot.data?.asset(icon==Icons.bolt_outlined?AtendimentoMobileAssetSlot.resumido:AtendimentoMobileAssetSlot.completo)?.imagemUrl;
      final padrao=Icon(icon,color:color);
      if (url == null || url.isEmpty) return padrao;
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SixCachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          placeholder: padrao,
          errorBuilder: (_, __, ___) => padrao,
        ),
      );
    });
}

class ConsultaNomesCatalogo extends StatelessWidget {
  const ConsultaNomesCatalogo({super.key, required this.itens});
  final List<dynamic> itens;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(context.t('six.similar')),
    subtitle: Text(context.t('six.view')),
    children: [
      for (final p in itens)
        ListTile(
          title: Text(p['nomeProduto']?.toString() ?? ''),
          subtitle: Text([
            context.t(p['ativo'] == false ? 'common.inactive' : 'common.active'),
            p['modeloProduto'], p['detalhes']?['codigoInterno'], p['codigoDeBarras'],
          ].where((v) => v != null && v != '').join(' · ')),
        ),
    ],
  );
}
