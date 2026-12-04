import 'package:material_ui/material_ui.dart';

import '../models/situacion.dart';
import '../theme/app_colors.dart';

extension SituacionStyle on Situacion {
  Color get color => switch (this) {
    Situacion.forma => AppColors.navy,
    Situacion.falta => AppColors.falta,
    Situacion.permiso => AppColors.permiso,
    Situacion.guardia => AppColors.guardia,
  };

  IconData get icon => switch (this) {
    Situacion.forma => Icons.check_rounded,
    Situacion.falta => Icons.close_rounded,
    Situacion.permiso => Icons.event_available_outlined,
    Situacion.guardia => Icons.shield_outlined,
  };
}

/// Etiqueta compacta con el color de la situación.
class SituacionBadge extends StatelessWidget {
  const SituacionBadge(this.situacion, {super.key, this.count});

  final Situacion situacion;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final label = count == null
        ? situacion.label.toUpperCase()
        : '${situacion.label} $count';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: situacion.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: situacion.color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
