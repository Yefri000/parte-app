import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/parte.dart';
import '../../services/share_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/data_reload.dart';
import '../../widgets/feedback.dart';
import '../../widgets/parte_receipt.dart';
import '../home_shell.dart';
import 'parte_workspace.dart';

enum PreviewMode {
  /// Abierta desde el parte en curso: "Editar" vuelve atrás.
  nuevo,

  /// Abierta desde el historial: "Editar" abre el parte.
  historial,
}

/// Vista previa del parte con las acciones Editar, Compartir y Guardar.
class PartePreviewScreen extends StatefulWidget {
  const PartePreviewScreen({
    super.key,
    required this.parteId,
    required this.mode,
  });

  final int parteId;
  final PreviewMode mode;

  @override
  State<PartePreviewScreen> createState() => _PartePreviewScreenState();
}

class _PartePreviewScreenState extends State<PartePreviewScreen>
    with DataReloadMixin {
  Parte? _parte;
  List<DetalleParte> _detalles = const [];
  bool _loaded = false;
  bool _saving = false;

  @override
  Future<void> reload() async {
    final repo = AppScope.read(context).partes;
    final parte = await repo.obtener(widget.parteId);
    final detalles = await repo.detalles(widget.parteId);
    if (!mounted) return;
    setState(() {
      _parte = parte;
      _detalles = detalles;
      _loaded = true;
    });
  }

  final _receiptKey = GlobalKey();
  bool _sharing = false;

  void _edit() {
    if (widget.mode == PreviewMode.nuevo) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              ParteWorkspace(parteId: widget.parteId, fromPreview: true),
        ),
      );
    }
  }

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final fecha = _parte!.fechaCreacion;
      final stamp =
          '${fecha.year}${_two(fecha.month)}${_two(fecha.day)}_'
          '${_two(fecha.hour)}${_two(fecha.minute)}';
      await ShareService.compartirImagen(
        _receiptKey,
        nombreArchivo: 'parte_$stamp.png',
      );
    } catch (e) {
      if (mounted) {
        showMessage(
          context,
          'No se pudo compartir la imagen del parte.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  Future<void> _saveAndExit() async {
    final s = AppScope.read(context);
    setState(() => _saving = true);
    try {
      await s.partes.marcarGenerado(widget.parteId);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).popUntil((r) => r.isFirst);
      if (widget.mode == PreviewMode.nuevo) s.tab.value = HomeShell.tabInicio;
      messenger.showSnackBar(const SnackBar(content: Text('Parte guardado')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, errorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parte = _parte;
    return Scaffold(
      appBar: AppBar(title: const Text('Vista previa')),
      body: !_loaded
          ? const LoadingView()
          : parte == null
          ? const EmptyState(
              icon: Icons.delete_outline_rounded,
              title: 'Este parte ya no existe',
              message: 'Los partes se eliminan automáticamente a los 14 días.',
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: RepaintBoundary(
                key: _receiptKey,
                child: ColoredBox(
                  color: AppColors.background,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: ParteReceipt(parte: parte, detalles: _detalles),
                  ),
                ),
              ),
            ),
      bottomNavigationBar: parte == null
          ? null
          : BottomActionArea(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlineButton(
                        label: 'EDITAR PARTE',
                        icon: Icons.edit_outlined,
                        onPressed: _edit,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlineButton(
                        label: _sharing ? 'PREPARANDO…' : 'COMPARTIR',
                        icon: Icons.image_outlined,
                        onPressed: _sharing ? null : _share,
                      ),
                    ),
                  ],
                ),
                BigButton(
                  label: 'GUARDAR Y SALIR',
                  icon: Icons.check_rounded,
                  loading: _saving,
                  onPressed: _saveAndExit,
                ),
              ],
            ),
    );
  }
}
