import 'package:material_ui/material_ui.dart';

import '../../models/oficial.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';

/// Lista de oficiales para elegir al capitán de servicio.
class OfficerList extends StatelessWidget {
  const OfficerList({
    super.key,
    required this.oficiales,
    required this.selectedId,
    required this.onSelected,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 16),
    this.header,
  });

  final List<Oficial> oficiales;
  final int? selectedId;
  final ValueChanged<Oficial> onSelected;
  final EdgeInsets padding;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final extra = header == null ? 0 : 1;
    return ListView.separated(
      padding: padding,
      itemCount: oficiales.length + extra,
      separatorBuilder: (_, i) =>
          SizedBox(height: i == 0 && extra == 1 ? 0 : 8),
      itemBuilder: (context, index) {
        if (index < extra) return header!;
        final o = oficiales[index - extra];
        final selected = o.id == selectedId;
        return AppCard(
          onTap: () => onSelected(o),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          color: selected ? AppColors.goldSoft : null,
          borderColor: selected ? AppColors.blue : null,
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.navy : AppColors.gold,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  o.nombre,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Pantalla para cambiar el capitán de un parte existente. Un toque elige.
class OfficerPickerScreen extends StatelessWidget {
  const OfficerPickerScreen({
    super.key,
    required this.oficiales,
    required this.selectedId,
  });

  final List<Oficial> oficiales;
  final int? selectedId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capitán de servicio')),
      body: oficiales.isEmpty
          ? const EmptyState(
              icon: Icons.badge_outlined,
              title: 'No hay oficiales activos',
              message: 'Regístrelos en Configuración › Oficiales.',
            )
          : OfficerList(
              oficiales: oficiales,
              selectedId: selectedId,
              padding: const EdgeInsets.all(16),
              onSelected: (o) => Navigator.pop(context, o),
            ),
    );
  }
}
