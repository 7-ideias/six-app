import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sixpos/l10n/six_i18n.dart';
class LeitorCatalogo extends StatefulWidget {
  const LeitorCatalogo();

  @override
  State<LeitorCatalogo> createState() =>
      LeitorCatalogoState();
}

class LeitorCatalogoState
    extends State<LeitorCatalogo> {
  late final MobileScannerController _controller;
  bool _codigoLido = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(context.t('six.scan')),
      ),
      body: Stack(
        children: <Widget>[
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              if (_codigoLido) return;
              final barcodes = capture.barcodes;
              if (barcodes.isEmpty) return;
              final codigo = barcodes.first.rawValue;
              if (codigo == null || codigo.trim().isEmpty) return;
              _codigoLido = true;
              Navigator.of(context).pop(codigo.trim());
            },
          ),
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 260,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 34,
            child: Container(
              padding: EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha:0.58),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                context.t('six.scanHint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
