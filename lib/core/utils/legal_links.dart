import 'package:sixpos/core/config/app_config.dart';
import 'package:url_launcher/url_launcher.dart';

class LegalLinks {
  const LegalLinks._();

  static Uri get termsOfServiceUri => _publicUri('/terms');

  static Uri get privacyPolicyUri => _publicUri('/privacy');

  static Uri _publicUri(String path) {
    final String origin = AppConfig.publicFrontendOrigin.trim();
    final String base = origin.isEmpty ? 'https://sixoapp.com' : origin;
    return Uri.parse(base).resolve(path);
  }

  static Future<bool> openPrivacyPolicy() {
    return launchUrl(privacyPolicyUri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openTermsOfService() {
    return launchUrl(termsOfServiceUri, mode: LaunchMode.externalApplication);
  }
}
