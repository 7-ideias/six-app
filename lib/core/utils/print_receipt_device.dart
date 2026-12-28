import 'package:flutter/services.dart';

Future<void> printReceipt(Uint8List bytes) =>
    const MethodChannel('six/receipt').invokeMethod<void>('print', bytes);
