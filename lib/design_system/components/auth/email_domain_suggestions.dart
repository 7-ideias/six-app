import 'package:flutter/material.dart';

/// Adds optional domain shortcuts while the login field or a shortcut has focus.
class EmailDomainSuggestions extends StatelessWidget {
  const EmailDomainSuggestions({
    super.key,
    required this.controller,
    required this.passwordFocus,
    required this.child,
  });

  final TextEditingController controller;
  final FocusNode passwordFocus;
  final Widget child;

  static const _domains = ['gmail.com', 'outlook.com', 'hotmail.com'];
  static final _partialEmail = RegExp(r'^([^@\s]+)@([^@\s]*)$');

  @override
  Widget build(BuildContext context) {
    return Focus(
      skipTraversal: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child,
          Builder(
            builder: (context) {
              if (!Focus.of(context).hasFocus) return const SizedBox.shrink();
              return ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final match = _partialEmail.firstMatch(value.text);
                  if (match == null) return const SizedBox.shrink();
                  final prefix = match[2]!.toLowerCase();
                  final options = _domains.where(
                    (domain) => domain.startsWith(prefix) && domain != prefix,
                  );
                  if (options.isEmpty) return const SizedBox.shrink();
                  final colors = Theme.of(context).colorScheme;
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 4,
                      children: [
                        for (final domain in options)
                          ActionChip(
                            backgroundColor: colors.primaryContainer,
                            labelStyle: TextStyle(
                              color: colors.onPrimaryContainer,
                            ),
                            label: Text('@$domain'),
                            onPressed: () {
                              final email = '${match[1]}@$domain';
                              controller.value = TextEditingValue(
                                text: email,
                                selection: TextSelection.collapsed(
                                  offset: email.length,
                                ),
                              );
                              passwordFocus.requestFocus();
                            },
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
