// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

const bool _disableBrowserHandoff = bool.fromEnvironment(
  'SIXAPP_DISABLE_WEB_BROWSER_HANDOFF',
  defaultValue: false,
);

bool assignBrowserLocationImpl(String url) {
  if (_disableBrowserHandoff) {
    return false;
  }
  html.window.location.assign(url);
  return true;
}

bool replaceBrowserLocationImpl(String url) {
  if (_disableBrowserHandoff) {
    return false;
  }
  html.window.location.replace(url);
  return true;
}

String? publicCheckoutSelectionImpl({required bool consume}) {
  const key = 'sixapp.checkout.selection';
  try {
    final storage = html.window.sessionStorage;
    final selection = storage[key];
    if (consume) storage.remove(key);
    return selection;
  } catch (_) {
    return null;
  }
}

bool takeLoginCompanyNoticeImpl() {
  final url = Uri.base;
  if (url.queryParameters['loginCompanyNotice'] != '1') return false;
  final params = Map<String, dynamic>.of(url.queryParametersAll)
    ..remove('loginCompanyNotice');
  final history = html.window.history;
  final cleaned = url.replace(queryParameters: params);
  history.replaceState(history.state, '', cleaned.toString());
  return true;
}

void setOnboardingBrowserStepImpl(String? step) {
  const steps = {
    'language',
    'identity',
    'business',
    'activities',
    'region',
    'review',
    'success',
  };
  if (step != null && !steps.contains(step)) return;
  html.window.history.replaceState(
    null,
    '',
    step == null ? '/app' : '/app/onboarding/$step',
  );
}
