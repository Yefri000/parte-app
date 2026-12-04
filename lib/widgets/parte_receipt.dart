import 'package:material_ui/material_ui.dart';

import '../models/parte.dart';
import '../services/parte_calculator.dart';
import '../services/parte_text_builder.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import 'emi_logo.dart';
import 'situacion_style.dart';

/// Comprobante del parte. Es lo que se ve en la vista previa y lo que se
/// comparte como imagen.
class ParteReceipt extends StatelessWidget {
  const ParteReceipt({super.key, required this.parte, required this.detalles});

  final Parte parte;
  final List<DetalleParte> detalles;

  @override
  Widget build(BuildContext context) {
    final t = parte.totales;
    final secciones = ParteTextBuilder.secciones(detalles);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _hero(),
                const SizedBox(height: 18),
                const _DashedLine(),
                const SizedBox(height: 14),
                _info('Cap. de servicio', parte.nombreOficial, strong: true),
                _info('Controlador', parte.nombreControlador),
                _info('Creado', formatNumericDateTime(parte.fechaCreacion)),
                _info(
                  parte.esBorrador ? 'Última edición' : 'Guardado / editado',
                  formatNumericDateTime(parte.fechaModificacion),
                ),
                const SizedBox(height: 12),
                const _DashedLine(),
                const SizedBox(height: 12),
                _total('Efectivo', t.efectivo, AppColors.text),
                _total('Faltan', t.faltan, AppColors.falta),
                _total('Permisos', t.permisos, AppColors.permiso),
                _total('Guardias', t.guardias, AppColors.guardia),
                _total('Forman', t.forman, AppColors.blue, strong: true),
                _total('Total', t.total, AppColors.text, strong: true),
                if (!ParteCalculator.isConsistent(t))
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Los cálculos no son consistentes. Edite el parte.',
                      style: TextStyle(
                        color: AppColors.falta,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                for (final seccion in secciones) ...[
                  const SizedBox(height: 14),
                  const _DashedLine(),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 16,
                        color: seccion.situacion.color,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        seccion.titulo,
                        style: TextStyle(
                          fontSize: 13.5,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w900,
                          color: seccion.situacion.color,
                        ),
                      ),
                    ],
                  ),
                  for (final grupo in seccion.grupos) ...[
                    const SizedBox(height: 10),
                    Text(
                      '-${grupo.key}-',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    for (final nombre in grupo.value)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          'Est. $nombre',
                          style: const TextStyle(fontSize: 14.5, height: 1.25),
                        ),
                      ),
                  ],
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 16,
                  color: AppColors.blue,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'PARTE!! · ${parte.estado.label} · N.º ${parte.id}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
    decoration: const BoxDecoration(
      color: AppColors.navy,
      border: Border(bottom: BorderSide(color: AppColors.yellow, width: 4)),
    ),
    child: Row(
      children: [
        const EmiLogo(size: 54),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PARTE!!',
                style: TextStyle(
                  color: AppColors.surface,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'CONTROL DE EFECTIVOS',
                style: TextStyle(
                  color: AppColors.yellow,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: parte.esBorrador ? AppColors.permiso : AppColors.yellow,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            parte.estado.label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _hero() {
    final t = parte.totales;
    return Column(
      children: [
        Text(
          formatLongDate(parte.fechaCreacion),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${t.forman}',
              style: const TextStyle(
                fontSize: 54,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
                height: 1,
              ),
            ),
            Text(
              ' / ${t.efectivo}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'FORMAN',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 2,
            fontWeight: FontWeight.w800,
            color: AppColors.blue,
          ),
        ),
      ],
    );
  }

  Widget _info(String label, String value, {bool strong = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 128,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.5,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: strong ? 15 : 13.5,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _total(String label, int value, Color color, {bool strong = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: value == 0 && !strong ? AppColors.textSecondary : color,
              ),
            ),
          ],
        ),
      );
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final count = (c.maxWidth / 9).floor();
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(
          count,
          (_) => Container(width: 5, height: 1.4, color: AppColors.border),
        ),
      );
    },
  );
}
