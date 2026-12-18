import 'dart:js_interop';
import 'package:web/web.dart' as web;

// Same-origin tabs receive only the lock flag, never credentials or cart data.
void watchOperatorLock(void Function(String, bool) onChange) {
  web.window.addEventListener('storage', ((web.Event event) {
    final change = event as web.StorageEvent;
    final key = change.key;
    if (key == null || !key.contains('pdv.lock.')) return;
    onChange(key, change.newValue == 'true');
  }).toJS);
}
