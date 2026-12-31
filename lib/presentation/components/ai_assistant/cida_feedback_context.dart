import '../../../data/models/ai_assistant_models.dart';

bool cidaFeedbackAllowed(int? questionRevision, int currentRevision) =>
    questionRevision != null && questionRevision == currentRevision;

/// Use the context captured when the question was sent, rather than the
/// current locale/screen. Historical entries without metadata remain valid.
AiAssistantFeedbackRequestModel cidaFeedback({
  required String question,
  required String answer,
  required bool useful,
  AiAssistantRequestModel? origin,
}) {
  return AiAssistantFeedbackRequestModel(
    pergunta: question,
    resposta: answer,
    util: useful,
    modulo: origin?.modulo,
    telaAtual: origin?.telaAtual,
    plataforma: origin?.plataforma,
    idioma: origin?.idioma,
  );
}
