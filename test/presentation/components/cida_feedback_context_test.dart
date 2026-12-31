import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/ai_assistant_models.dart';
import 'package:sixpos/presentation/components/ai_assistant/cida_feedback_context.dart';

void main() {
  test('feedback uses the original question context for every locale', () {
    for (final locale in ['pt-BR', 'en-US', 'es-ES']) {
      for (final platform in ['web', 'mobile']) {
        final request = AiAssistantRequestModel(
          pergunta: 'Question',
          idioma: locale,
          plataforma: platform,
          modulo: 'catalogo',
          telaAtual: 'estoque',
          perfilUsuario: 'COLABORADOR',
          permissoes: [],
        );
        final payload = cidaFeedback(
          question: request.pergunta,
          answer: 'Answer',
          useful: false,
          origin: request,
        ).toJson();
        expect(payload['idioma'], locale);
        expect(payload['plataforma'], platform);
        expect(payload['modulo'], 'catalogo');
        expect(payload['telaAtual'], 'estoque');
        expect(payload['util'], false);
        expect(payload.containsKey('permissoes'), false);
      }
    }
  });

  test('old history does not invent context or cross a session boundary', () {
    final payload = cidaFeedback(
      question: 'Earlier question',
      answer: 'Earlier answer',
      useful: true,
    ).toJson();
    expect(payload['idioma'], isNull);
    expect(payload['modulo'], isNull);
    expect(cidaFeedbackAllowed(null, 1), isFalse);
    expect(cidaFeedbackAllowed(1, 2), isFalse);
    expect(cidaFeedbackAllowed(2, 2), isTrue);
  });
}
