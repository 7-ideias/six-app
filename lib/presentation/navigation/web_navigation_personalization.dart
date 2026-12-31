import '../../data/models/onboarding_feature_catalog.dart';
import 'web_navigation_item.dart';

/// Filter an already-authorized presentation tree only. The resolver/route
/// guard must continue using the complete permission-filtered registry.
List<WebNavigationItem> personalizedWebNavigation(
  List<WebNavigationItem> authorized,
  Set<String> hidden,
) {
  WebNavigationItem? filter(WebNavigationItem item) {
    final feature =
        OnboardingFeatureCatalog.webDestinations[item.destination?.name];
    if (feature != null && hidden.contains(feature)) return null;
    if (item.children.isEmpty) return item;
    final children =
        item.children.map(filter).whereType<WebNavigationItem>().toList();
    if (children.isEmpty && item.destination == null && item.onActivate == null)
      return null;
    return WebNavigationItem(
      id: item.id,
      labelKey: item.labelKey,
      labelFallback: item.labelFallback,
      icon: item.icon,
      visibility: item.visibility,
      destination: item.destination,
      onActivate: item.onActivate,
      children: children,
    );
  }

  return authorized.map(filter).whereType<WebNavigationItem>().toList();
}
