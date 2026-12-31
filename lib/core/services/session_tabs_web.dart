import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// No tokens, user IDs or permissions are sent between tabs.
class SessionTabs {
  web.BroadcastChannel? _channel;

  SessionTabs(void Function() onRecovered) {
    try {
      _channel = web.BroadcastChannel('six-session-v1');
      _channel!.onmessage = ((web.MessageEvent event) {
        onRecovered();
      }).toJS;
    } catch (_) {
      _channel = null;
    }
  }

  void recovered() => _channel?.postMessage('renewed'.toJS);
  void dispose() => _channel?.close();
}
