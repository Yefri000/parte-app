import 'package:material_ui/material_ui.dart';

import '../models/parte_totales.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Indicadores del parte: efectivo arriba y novedades en una fila.
/// Las guardias siempre se muestran al final de las novedades.
class TotalsPanel extends StatelessWidget {
  const TotalsPanel({super.key, required this.totales});

  final ParteTotales totales;

  @override
  Widget build(BuildContext context) {
    final t = totales;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: const BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppTheme.radius - 1),
              ),
              border: Border(
                bottom: BorderSide(color: AppColors.yellow, width: 3),
              ),
            ),
            child: Row(
              children: [
                const Text(
                  'EFECTIVO',
                  style: TextStyle(
                    color: AppColors.yellow,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Text(
                  '${t.efectivo}',
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                _cell('Faltan', t.faltan, AppColors.falta),
                _cell('Permisos', t.permisos, AppColors.permiso),
                _cell('Guardias', t.guardias, AppColors.guardia),
                _cell('Forman', t.forman, AppColors.blue, strong: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(String label, int value, Color color, {bool strong = false}) =>
      Expanded(
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: value == 0 && !strong ? AppColors.textSecondary : color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
}

/// Barra compacta de indicadores para el pie de la pantalla de marcación.
class TotalsStrip extends StatelessWidget {
  const TotalsStrip({super.key, required this.totales});

  final ParteTotales totales;

  @override
  Widget build(BuildContext context) {
    final t = totales;
    Widget item(String label, int value, Color color) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    return Row(
      children: [
        item('EFECTIVO', t.efectivo, AppColors.text),
        item('FALTAN', t.faltan, AppColors.falta),
        item('PERMISOS', t.permisos, AppColors.permiso),
        item('GUARDIAS', t.guardias, AppColors.guardia),
        item('FORMAN', t.forman, AppColors.blue),
      ],
    );
  }
}
