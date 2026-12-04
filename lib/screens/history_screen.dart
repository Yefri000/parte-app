import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/parte.dart';
import '../repositories/parte_repository.dart';
import '../services/history_export_service.dart';
import '../services/share_service.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../widgets/common.dart';
import '../widgets/data_reload.dart';
import '../widgets/feedback.dart';
import 'parte/parte_preview_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with DataReloadMixin {
  List<Parte> _partes = const [];
  bool _loaded = false;
  bool _exporting = false;

  @override
  Future<void> reload() async {
    final repo = AppScope.read(context).partes;
    await repo.limpiarAntiguos();
    final partes = await repo.historial();
    if (!mounted) return;
    setState(() {
      _partes = partes;
      _loaded = true;
    });
  }

  /// Genera el Excel y abre el diálogo de Android para guardarlo
  /// (por ejemplo, en Descargas).
  Future<void> _download() async {
    final repo = AppScope.read(context).partes;
    setState(() => _exporting = true);
    try {
      final data = <ParteConDetalle>[
        for (final p in _partes)
          (parte: p, detalles: await repo.detalles(p.id)),
      ];
      final bytes = HistoryExportService.generar(data);
      final name = HistoryExportService.nombreArchivo(DateTime.now());
      Uri? saved;
      try {
        saved = await FilePicker.saveFile(
          fileName: name,
          bytes: bytes,
          mimeType: HistoryExportService.mimeType,
          dialogTitle: 'Guardar historial',
        );
      } catch (_) {
        // Si el dispositivo no ofrece el diálogo de guardado, se comparte.
        await ShareService.compartirArchivo(
          bytes,
          name,
          HistoryExportService.mimeType,
        );
        return;
      }
      if (saved != null && mounted) {
        showMessage(context, 'Historial guardado: $name');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'No se pudo generar el Excel.', error: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: !_loaded
          ? const LoadingView()
          : _partes.isEmpty
          ? const EmptyState(
              icon: Icons.history_rounded,
              title: 'Sin partes recientes',
              message:
                  'Aquí aparecerán los partes de los últimos ${ParteRepository.diasRetencion} días.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: _partes.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                if (i == _partes.length) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'Los partes se eliminan automáticamente a los ${ParteRepository.diasRetencion} días.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  );
                }
                final p = _partes[i];
                return _HistoryTile(
                  parte: p,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PartePreviewScreen(
                        parteId: p.id,
                        mode: PreviewMode.historial,
                      ),
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: _partes.isEmpty
          ? null
          : BottomActionArea(
              children: [
                BigButton(
                  label: 'DESCARGAR EXCEL',
                  icon: Icons.download_rounded,
                  loading: _exporting,
                  onPressed: _download,
                ),
              ],
            ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.parte, required this.onTap});

  final Parte parte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = parte;
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatShortDateTime(p.fechaCreacion),
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                _line(Icons.military_tech_outlined, p.nombreOficial),
                const SizedBox(height: 2),
                _line(Icons.person_outline_rounded, p.nombreControlador),
                const SizedBox(height: 2),
                _line(
                  Icons.edit_calendar_outlined,
                  p.fueEditado
                      ? 'Editado: ${formatShortDateTime(p.fechaModificacion)}'
                      : 'Guardado: ${formatShortDateTime(p.fechaModificacion)}',
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${p.totales.efectivo}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text(
                'efectivo',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.esBorrador
                      ? AppColors.permiso.withValues(alpha: 0.14)
                      : AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  p.estado.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: p.esBorrador ? AppColors.permiso : AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 15, color: AppColors.blue),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ),
    ],
  );
}
