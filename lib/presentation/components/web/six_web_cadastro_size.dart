import 'package:flutter/widgets.dart';

/// Dimensões comuns das jornadas de cadastro em diálogo.
class SixWebCadastroSize extends StatelessWidget {
  const SixWebCadastroSize({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 1368,
    height: MediaQuery.sizeOf(context).height * .84,
    child: child,
  );
}
