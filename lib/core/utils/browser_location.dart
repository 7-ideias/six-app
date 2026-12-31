import 'browser_location_stub.dart'
    if (dart.library.html) 'browser_location_web.dart';

bool assignBrowserLocation(String url) => assignBrowserLocationImpl(url);
bool replaceBrowserLocation(String url) => replaceBrowserLocationImpl(url);

String? publicCheckoutSelection({bool consume = false}) =>
    publicCheckoutSelectionImpl(consume: consume);

bool takeLoginCompanyNotice() => takeLoginCompanyNoticeImpl();

void setOnboardingBrowserStep(String? step) =>
    setOnboardingBrowserStepImpl(step);
