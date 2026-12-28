import 'dart:js_interop';
import 'package:web/web.dart' as web;

Future<void> playSupportAudio(String sound) async {
  if (!const {
    'six_new',
    'six_message',
    'six_reminder',
    'six_priority',
    'six_critical',
  }.contains(sound)) {
    return;
  }
  try {
    final audio = web.HTMLAudioElement()..src = 'support/$sound.wav';
    await audio.play().toDart;
  } catch (_) {
    // Browser autoplay permissions never block delivery of the chat event.
  }
}
