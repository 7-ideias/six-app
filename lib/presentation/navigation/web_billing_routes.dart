/// An explicit billing action must finish in the authenticated app.
bool shouldOpenBlockedStorefront(Uri location) {
  if (location.path == '/checkout/flutter') return false;
  if (location.path != '/app/assinatura') return true;
  return !['plan', 'retorno', 'acao', 'campaignId'].any(location.queryParameters.containsKey);
}
