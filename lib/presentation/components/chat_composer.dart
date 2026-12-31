import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ai_assistant/idle_keyboard.dart';

class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.keyboard,
    required this.hint,
    required this.sendLabel,
    required this.onSend,
    required this.busy,
    required this.fill,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.limit,
    this.attachLabel,
    this.onAttach,
    this.hasImages = false,
    this.enabled = true,
    this.formatters,
    this.enforcement,
    this.submitOnEnter = false,
  });

  final TextEditingController controller;
  final IdleKeyboard keyboard;
  final String hint, sendLabel;
  final String? attachLabel;
  final VoidCallback onSend;
  final VoidCallback? onAttach;
  final bool busy, hasImages, enabled, submitOnEnter;
  final Color fill, border, accent, onAccent;
  final int limit;
  final List<TextInputFormatter>? formatters;
  final MaxLengthEnforcement? enforcement;

  @override
  Widget build(BuildContext context) {
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: border),
    );
    bool canSend() =>
        enabled && !busy && (hasImages || controller.text.trim().isNotEmpty);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: keyboard,
            onTap: keyboard.restart,
            onChanged: (_) => keyboard.restart(),
            enabled: enabled,
            minLines: 1,
            maxLines: submitOnEnter ? 4 : 5,
            maxLength: limit,
            maxLengthEnforcement: enforcement,
            inputFormatters: formatters,
            textCapitalization: TextCapitalization.sentences,
            textInputAction:
                submitOnEnter ? TextInputAction.send : TextInputAction.newline,
            onSubmitted:
                submitOnEnter
                    ? (_) {
                      if (canSend()) onSend();
                    }
                    : null,
            buildCounter:
                (
                  context, {
                  required currentLength,
                  required isFocused,
                  required maxLength,
                }) =>
                    currentLength >= limit * .9
                        ? Text('$currentLength/$limit')
                        : null,
            decoration: InputDecoration(
              hintText: hint,
              hintMaxLines: 1,
              filled: true,
              fillColor: fill,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
              border: shape,
              enabledBorder: shape,
              focusedBorder: shape.copyWith(
                borderSide: BorderSide(color: accent, width: 1.5),
              ),
              prefixIcon:
                  onAttach == null
                      ? null
                      : IconButton(
                        tooltip: attachLabel,
                        onPressed: busy || !enabled ? null : onAttach,
                        icon: const Icon(Icons.attach_file_rounded, size: 22),
                      ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder:
              (context, value, child) => IconButton.filled(
                tooltip: sendLabel,
                onPressed: canSend() ? onSend : null,
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(48),
                  shape: const CircleBorder(),
                  backgroundColor: accent,
                  foregroundColor: onAccent,
                  disabledBackgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  disabledForegroundColor:
                      Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                icon:
                    busy
                        ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.send_rounded, size: 21),
              ),
        ),
      ],
    );
  }
}
