import 'package:material_ui/material_ui.dart';

/// Escudo institucional (circular, con fondo transparente fuera del anillo).
class EmiLogo extends StatelessWidget {
  const EmiLogo({super.key, this.size = 48});

  static const asset = 'assets/images/logo_emi.png';

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'Escudo',
  );
}
