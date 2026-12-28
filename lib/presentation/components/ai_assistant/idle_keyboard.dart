import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Keep focus and selection on native devices. EditableText requests the keyboard
// again on tap even when it already holds focus.
class IdleKeyboard extends FocusNode {
  IdleKeyboard() {
    addListener(restart);
  }
  Timer? _timer;
  void restart() {
    _timer?.cancel();
    if (!hasFocus) return;
    // On desktop browsers TextInput.hide also disables hardware typing.
    if (kIsWeb &&
        defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    _timer = Timer(const Duration(seconds: 5), () {
      if (!hasFocus) return;
      unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
