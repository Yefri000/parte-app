import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/oficial.dart';
import '../../models/parte.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/data_reload.dart';
import '../../widgets/feedback.dart';
import '../home_shell.dart';
import 'officer_picker.dart';
import 'parte_workspace.dart';

/// Pestaña "Tomar parte": continúa el parte en curso o inicia uno nuevo.
class ParteTab extends StatefulWidget {
  const ParteTab({super.key});

  @override
  State<ParteTab> createState() => _ParteTabState();
}

class _ParteTabState extends State<ParteTab> with DataReloadMixin {
  bool _loaded = false;
  Parte? _borrador;
  List<Oficial> _oficiales = const [];
  int _estudiantes = 0;
  int? _selectedId;
  bool _creating = false;

  @override
  Future<void> reload() async {
    final s = AppScope.read(context);
    final borrador = await s.partes.borradorActual();
    final oficiales = await s.oficiales.listar(soloActivos: true);
    final estudiantes = await s.estudiantes.contarActivos();
    if (!mounted) return;
    setState(() {
      _borrador = borrador;
      _oficiales = oficiales;
      _estudiantes = estudiantes;
      if (!oficiales.any((o) => o.id == _selectedId)) {
        _selectedId = oficiales.length == 1 ? oficiales.first.id : null;
      }
      _loaded = true;
    });
  }

  Future<void> _create() async {
    final s = AppScope.read(context);
    final oficial = _oficiales.firstWhere((o) => o.id == _selectedId);
    setState(() => _creating = true);
    try {
      await s.partes.crearBorrador(
        oficial: oficial,
        nombreControlador: await s.config.nombreControlador(),
      );
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const LoadingView();
    final borrador = _borrador;
    if (borrador != null) {
      return ParteWorkspace(key: ValueKey(borrador.id), parteId: borrador.id);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo parte')),
      body: _body(),
      bottomNavigationBar: _estudiantes == 0 || _oficiales.isEmpty
          ? null
          : BottomActionArea(
              children: [
                BigButton(
                  label: 'CONTINUAR',
                  icon: Icons.arrow_forward_rounded,
                  loading: _creating,
                  onPressed: _selectedId == null ? null : _create,
                ),
              ],
            ),
    );
  }

  Widget _body() {
    final tab = AppScope.of(context).tab;
    if (_estudiantes == 0) {
      return EmptyState(
        icon: Icons.group_off_outlined,
        title: 'No hay estudiantes registrados',
        message: 'Cargue el archivo Excel o registre grupos y estudiantes en Configuración.',
        action: SizedBox(
          width: 240,
          child: OutlineButton(
            label: 'IR A CONFIGURACIÓN',
            onPressed: () => tab.value = HomeShell.tabConfig,
          ),
        ),
      );
    }
    if (_oficiales.isEmpty) {
      return EmptyState(
        icon: Icons.badge_outlined,
        title: 'No hay oficiales registrados',
        message: 'Registre al menos un oficial para seleccionarlo como capitán de servicio.',
        action: SizedBox(
          width: 240,
          child: OutlineButton(
            label: 'IR A CONFIGURACIÓN',
            onPressed: () => tab.value = HomeShell.tabConfig,
          ),
        ),
      );
    }
    return OfficerList(
      oficiales: _oficiales,
      selectedId: _selectedId,
      onSelected: (o) => setState(() => _selectedId = o.id),
      header: const Padding(
        padding: EdgeInsets.fromLTRB(4, 4, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Seleccione al capitán de servicio',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text(
              'Podrá cambiarlo antes de generar el parte.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
