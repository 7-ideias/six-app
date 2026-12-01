import 'package:flutter/material.dart';

/// A native language name stays readable as the surrounding UI switches locale.
class OnboardingLanguageOption extends StatelessWidget {
  const OnboardingLanguageOption({
    super.key,
    required this.locale,
    required this.label,
    required this.onSelected,
  });

  final Locale locale;
  final String label;
  final ValueChanged<Locale> onSelected;

  @override
  Widget build(BuildContext context) {
    final selected =
        Localizations.localeOf(context).languageCode == locale.languageCode;
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final accent = dark ? const Color(0xff99b7ff) : const Color(0xff123df1);
    final radius = BorderRadius.circular(16);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected
            ? Color.alphaBlend(accent.withValues(alpha: .13), scheme.surface)
            : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? accent : scheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => onSelected(locale),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                ClipOval(
                  child: Image.asset(
                    'assets/images/first_access/${locale.languageCode}.webp',
                    width: 36,
                    height: 36,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: selected ? accent : scheme.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
