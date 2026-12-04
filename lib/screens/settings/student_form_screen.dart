import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/estudiante.dart';
import '../../models/grupo.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

/// Alta o edición de un estudiante.
class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, this.estudiante, required this.grupoId});

  final Estudiante? estudiante;
  final int grupoId;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  late final _name = TextEditingController(
    text: widget.estudiante?.nombre ?? '',
  );
  late int _grupoId = widget.estudiante?.grupoId ?? widget.grupoId;
  late bool _activo = widget.estudiante?.activo ?? true;
  List<Grupo> _grupos = const [];
  bool _saving = false;
  String? _error;

  bool get _editing => widget.estudiante != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_grupos.isEmpty) {
      AppScope.read(context).grupos.listar().then((g) {
        if (mounted) setState(() => _grupos = g);
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save({bool addAnother = false}) async {
    final repo = AppScope.read(context).estudiantes;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_editing) {
        await repo.actualizar(
          id: widget.estudiante!.id,
          nombre: _name.text,
          grupoId: _grupoId,
          activo: _activo,
        );
      } else {
        await repo.crear(
          nombre: _name.text,
          grupoId: _grupoId,
          activo: _activo,
        );
      }
      if (!mounted) return;
      if (addAnother) {
        showMessage(context, 'Estudiante registrado');
        setState(() {
          _saving = false;
          _name.clear();
        });
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = errorMessage(e);
      });
    }
  }

  Future<void> _delete() async {
    final e = widget.estudiante!;
    final ok = await confirmAction(
      context,
      title: 'Eliminar estudiante',
      message:
          '¿Eliminar a "${e.nombre}" del padrón? Los partes anteriores conservarán su nombre.',
    );
    if (!ok || !mounted) return;
    await AppScope.read(context).estudiantes.eliminar(e.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar estudiante' : 'Nuevo estudiante'),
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
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Nombre completo',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _grupos.any((g) => g.id == _grupoId)
                ? _grupoId
                : null,
            decoration: const InputDecoration(labelText: 'Grupo'),
            items: [
              for (final g in _grupos)
                DropdownMenuItem(value: g.id, child: Text(g.nombre)),
            ],
            onChanged: (v) => setState(() => _grupoId = v ?? _grupoId),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: const Text('Activo'),
            subtitle: const Text(
              'Solo los activos se incluyen en el efectivo.',
            ),
            value: _activo,
            onChanged: (v) => setState(() => _activo = v),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          if (!_editing)
            OutlineButton(
              label: 'GUARDAR Y AGREGAR OTRO',
              onPressed: _saving ? null : () => _save(addAnother: true),
            ),
          BigButton(label: 'GUARDAR', loading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
