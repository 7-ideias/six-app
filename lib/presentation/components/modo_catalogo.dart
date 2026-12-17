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
      return url==null?padrao:Image.network(url,fit:BoxFit.contain,errorBuilder:(_,__,___)=>padrao);
    });
}
