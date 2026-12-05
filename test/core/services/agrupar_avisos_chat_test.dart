import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/notificacao_service.dart';

void main() {
  test('mantém o último aviso de cada conversa e conta mensagens distintas', () {
    Map<String, dynamic> resposta(String conversa, String id) => {
      'tipoDeEvento': 'CHAT_SUPORTE_RESPOSTA',
      'conversationId': conversa,
      'eventId': id,
    };
    final recente = resposta('A', '10');
    final venda = {'tipoDeEvento': 'NOVA_VENDA'};
    final outra = resposta('B', '1');
    final avisos = [recente, venda, outra, resposta('A', '10'),
      for (int i = 9; i > 0; i--) resposta('A', '$i')];
    final grupos = agruparAvisosDeChat<Map<String, dynamic>>(avisos, (item) => item);
    expect(grupos.keys.toList(), [recente, venda, outra]);
    expect(grupos.values.toList(), [10, 1, 1]);
  });
}
