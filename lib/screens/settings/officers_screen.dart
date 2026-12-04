import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/oficial.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/data_reload.dart';
import '../../widgets/feedback.dart';

class OfficersScreen extends StatefulWidget {
  const OfficersScreen({super.key});

  @override
  State<OfficersScreen> createState() => _OfficersScreenState();
}

class _OfficersScreenState extends State<OfficersScreen> with DataReloadMixin {
  List<Oficial> _oficiales = const [];
  bool _loaded = false;

  @override
  Future<void> reload() async {
    final list = await AppScope.read(context).oficiales.listar();
    if (!mounted) return;
    setState(() {
      _oficiales = list;
      _loaded = true;
    });
  }

  void _open([Oficial? o]) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => OfficerFormScreen(oficial: o)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Oficiales')),
      body: !_loaded
          ? const LoadingView()
          : _oficiales.isEmpty
          ? const EmptyState(
              icon: Icons.badge_outlined,
              title: 'No hay oficiales',
              message: 'Regístrelos aquí o cárguelos desde un archivo Excel.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              itemCount: _oficiales.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final o = _oficiales[i];
                return AppCard(
                  onTap: () => _open(o),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          o.nombre,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: o.activo
                                ? AppColors.text
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      if (!o.activo)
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
      bottomNavigationBar: BottomActionArea(
        children: [
          BigButton(
            label: 'NUEVO OFICIAL',
            icon: Icons.add_rounded,
            onPressed: () => _open(),
          ),
        ],
      ),
    );
  }
}

class OfficerFormScreen extends StatefulWidget {
  const OfficerFormScreen({super.key, this.oficial});

  final Oficial? oficial;

  @override
  State<OfficerFormScreen> createState() => _OfficerFormScreenState();
}

class _OfficerFormScreenState extends State<OfficerFormScreen> {
  late final _name = TextEditingController(text: widget.oficial?.nombre ?? '');
  late bool _activo = widget.oficial?.activo ?? true;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.oficial != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = AppScope.read(context).oficiales;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_editing) {
        await repo.actualizar(
          id: widget.oficial!.id,
          nombre: _name.text,
          activo: _activo,
        );
      } else {
        await repo.crear(_name.text, activo: _activo);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = errorMessage(e);
      });
    }
  }

  Future<void> _delete() async {
    final o = widget.oficial!;
    final ok = await confirmAction(
      context,
      title: 'Eliminar oficial',
      message:
          '¿Eliminar a "${o.nombre}"? Los partes anteriores conservarán su nombre.',
    );
    if (!ok || !mounted) return;
    await AppScope.read(context).oficiales.eliminar(o.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar oficial' : 'Nuevo oficial'),
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            autofocus: !_editing,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Grado y nombre',
              hintText: 'Ej. Cap. Juan Pérez',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: const Text('Activo'),
            subtitle: const Text(
              'Solo los activos aparecen al tomar un parte.',
            ),
            value: _activo,
            onChanged: (v) => setState(() => _activo = v),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          BigButton(label: 'GUARDAR', loading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
