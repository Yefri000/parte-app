import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/grupo.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/data_reload.dart';
import '../../widgets/feedback.dart';
import 'group_students_screen.dart';
import 'text_form_screen.dart';

/// Gestión de grupos (años académicos). Mantener presionado para reordenar.
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> with DataReloadMixin {
  List<Grupo> _grupos = const [];
  bool _loaded = false;

  @override
  Future<void> reload() async {
    final grupos = await AppScope.read(context).grupos.listar();
    if (!mounted) return;
    setState(() {
      _grupos = grupos;
      _loaded = true;
    });
  }

  void _create() {
    final repo = AppScope.read(context).grupos;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TextFormScreen(
          title: 'Nuevo grupo',
          label: 'Nombre del grupo',
          hint: 'Ej. Primer año',
          onSave: repo.crear,
        ),
      ),
    );
  }

  void _rename(Grupo g) {
    final repo = AppScope.read(context).grupos;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TextFormScreen(
          title: 'Editar grupo',
          label: 'Nombre del grupo',
          initialValue: g.nombre,
          onSave: (v) => repo.renombrar(g.id, v),
        ),
      ),
    );
  }

  Future<void> _delete(Grupo g) async {
    if (!g.vacio) {
      showMessage(
        context,
        'Solo se pueden eliminar grupos vacíos. "${g.nombre}" tiene ${g.totalEstudiantes} estudiantes.',
        error: true,
      );
      return;
    }
    final ok = await confirmAction(
      context,
      title: 'Eliminar grupo',
      message: '¿Eliminar "${g.nombre}"?',
    );
    if (!ok || !mounted) return;
    try {
      await AppScope.read(context).grupos.eliminar(g.id);
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e), error: true);
    }
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final list = [..._grupos];
    list.insert(newIndex, list.removeAt(oldIndex));
    setState(() => _grupos = list);
    await AppScope.read(context).grupos
        .reordenar(list.map((g) => g.id).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Grupos')),
      body: !_loaded
          ? const LoadingView()
          : _grupos.isEmpty
          ? const EmptyState(
              icon: Icons.layers_outlined,
              title: 'No hay grupos',
              message: 'Cree un grupo por cada año académico o cargue un archivo Excel.',
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              buildDefaultDragHandles: false,
              header: const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 12),
                child: Text(
                  'Arrastre ≡ para cambiar el orden.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              itemCount: _grupos.length,
              onReorderItem: _reorder,
              itemBuilder: (context, i) {
                final g = _grupos[i];
                return Padding(
                  key: ValueKey(g.id),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GroupStudentsScreen(grupoId: g.id),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.nombre,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${g.totalEstudiantes} estudiantes'
                                '${g.estudiantesActivos != g.totalEstudiantes ? ' · ${g.totalEstudiantes - g.estudiantesActivos} inactivos' : ''}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Opciones',
                          onSelected: (v) =>
                              v == 'edit' ? _rename(g) : _delete(g),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Renombrar'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Eliminar'),
                            ),
                          ],
                        ),
                        ReorderableDragStartListener(
                          index: i,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              Icons.drag_handle_rounded,
                              color: AppColors.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: BottomActionArea(
        children: [
          BigButton(
            label: 'NUEVO GRUPO',
            icon: Icons.add_rounded,
            onPressed: _create,
          ),
        ],
      ),
    );
  }
}
