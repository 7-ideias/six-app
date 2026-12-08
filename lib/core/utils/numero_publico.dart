final _numeroPublico = RegExp(r'^[0-9]{13}$');
final _hashAssistencia = RegExp(
  r'\bAT-(?:[0-9a-f]{32}|[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12})\b',
  caseSensitive: false,
);

String numeroPublico(Object? valor, [Object? alternativo]) {
  for (final candidato in [valor, alternativo]) {
    final texto = candidato?.toString().trim() ?? '';
    if (_numeroPublico.hasMatch(texto)) return texto;
  }
  return '';
}

String descricaoSemHashAssistencia(String texto, [Object? numero]) =>
    texto.replaceAll(_hashAssistencia, numeroPublico(numero)).trim();
