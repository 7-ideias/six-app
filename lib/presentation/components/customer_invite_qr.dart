import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

class CustomerInviteQr extends CustomPainter {
  CustomerInviteQr(String link)
    : image = QrImage(
        QrCode.fromData(data: link, errorCorrectLevel: QrErrorCorrectLevel.M),
      );
  final QrImage image;
  @override
  void paint(Canvas canvas, Size size) {
    final ink =
        Paint()
          ..isAntiAlias = false
          ..color = Colors.white;
    canvas.drawRect(Offset.zero & size, ink);
    ink.color = Colors.black;
    final step = size.shortestSide / (image.moduleCount + 8);
    for (var row = 0; row < image.moduleCount; row++) {
      for (var col = 0; col < image.moduleCount; col++) {
        if (image.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH((col + 4) * step, (row + 4) * step, step, step),
            ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(CustomerInviteQr oldDelegate) =>
      oldDelegate.image != image;
}

const inviteIcons = <String, IconData>{
  'whatsapp': Icons.chat_outlined,
  'copy': Icons.copy_rounded,
  'qr': Icons.qr_code_rounded,
  'more': Icons.ios_share_rounded,
};
Rect inviteOrigin(BuildContext context) {
  final box = context.findRenderObject()! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}
