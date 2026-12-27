import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart';

Future<void> printReceipt(Uint8List bytes) async {
  final url = URL.createObjectURL(
    Blob([bytes.toJS].toJS, BlobPropertyBag(type: 'application/pdf')),
  );
  final frame =
      HTMLIFrameElement()
        ..style.position = 'fixed'
        ..style.left = '-9999px'
        ..src = url;
  try {
    final loaded = frame.onLoad.first;
    document.body!.appendChild(frame);
    await loaded.timeout(const Duration(seconds: 15));
    frame.contentWindow!.print();
  } finally {
    Future<void>.delayed(const Duration(minutes: 1), () {
      frame.remove();
      URL.revokeObjectURL(url);
    });
  }
}
