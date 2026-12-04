import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/estudiante.dart';
import '../../models/grupo.dart';
import '../../theme/app_colors.dart';
import '../../utils/text_utils.dart';
import '../../widgets/common.dart';
import '../../widgets/data_reload.dart';
import 'student_form_screen.dart';

/// Estudiantes de un grupo con búsqueda, alta y edición.
class GroupStudentsScreen extends StatefulWidget {
  const GroupStudentsScreen({super.key, required this.grupoId});

  final int grupoId;

  @override
  State<GroupStudentsScreen> createState() => _GroupStudentsScreenState();
}

class _GroupStudentsScreenState extends State<GroupStudentsScreen>
    with DataReloadMixin {
  final _search = TextEditingController();
  Grupo? _grupo;
  List<Estudiante> _estudiantes = const [];
  String _query = '';
  bool _loaded = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Future<void> reload() async {
    final s = AppScope.read(context);
    final grupos = await s.grupos.listar();
    final estudiantes = await s.estudiantes.listarPorGrupo(widget.grupoId);
    if (!mounted) return;
    setState(() {
      _grupo = grupos.where((g) => g.id == widget.grupoId).firstOrNull;
      _estudiantes = estudiantes;
      _loaded = true;
    });
  }

  void _open([Estudiante? e]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            StudentFormScreen(estudiante: e, grupoId: widget.grupoId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _estudiantes
        .where((e) => matchesQuery(e.nombre, _query))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(_grupo?.nombre ?? 'Grupo')),
      body: !_loaded
          ? const LoadingView()
          : _grupo == null
          ? const EmptyState(
              icon: Icons.layers_clear_outlined,
              title: 'El grupo ya no existe',
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: SearchField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                Expanded(
                  child: visible.isEmpty
                      ? EmptyState(
                          icon: Icons.person_search_outlined,
                          title: _query.isEmpty
                              ? 'Sin estudiantes'
                              : 'Sin resultados',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                          itemCount: visible.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final e = visible[i];
                            return AppCard(
                              onTap: () => _open(e),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      e.nombre,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w600,
                                        color: e.activo
                                            ? AppColors.text
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  if (!e.activo)
                                    const Text(
                                      'INACTIVO',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: AppColors.gold,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: _grupo == null
          ? null
          : BottomActionArea(
              children: [
                BigButton(
                  label: 'AGREGAR ESTUDIANTE',
                  icon: Icons.person_add_alt_rounded,
                  onPressed: () => _open(),
                ),
              ],
            ),
    );
  }
}
