import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/oficial.dart';
import '../../models/parte.dart';
import '../../models/situacion.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_utils.dart';
import '../../widgets/common.dart';
import '../../widgets/data_reload.dart';
import '../../widgets/feedback.dart';
import '../../widgets/situacion_style.dart';
import '../../widgets/totals_panel.dart';
import 'group_mark_screen.dart';
import 'officer_picker.dart';
import 'parte_preview_screen.dart';

/// Grupo tal como quedó registrado en el parte.
class GrupoParte {
  GrupoParte(this.nombre, this.orden);
  final String nombre;
  final int orden;
  final List<DetalleParte> detalles = [];

  int count(Situacion s) => detalles.where((d) => d.situacion == s).length;
  int get novedades => detalles.where((d) => d.situacion.isSpecial).length;

  static List<GrupoParte> agrupar(List<DetalleParte> detalles) {
    final map = <String, GrupoParte>{};
    for (final d in detalles) {
      map
          .putIfAbsent(
            '${d.ordenGrupo}|${d.nombreGrupo}',
            () => GrupoParte(d.nombreGrupo, d.ordenGrupo),
          )
          .detalles
          .add(d);
    }
    return map.values.toList()..sort((a, b) {
      final c = a.orden.compareTo(b.orden);
      return c != 0 ? c : a.nombre.compareTo(b.nombre);
    });
  }
}

/// Área de trabajo de un parte: capitán, indicadores y grupos.
class ParteWorkspace extends StatefulWidget {
  const ParteWorkspace({
    super.key,
    required this.parteId,
    this.fromPreview = false,
  });

  final int parteId;

  /// Si se abrió desde la vista previa, "Generar parte" vuelve a ella.
  final bool fromPreview;

  @override
  State<ParteWorkspace> createState() => _ParteWorkspaceState();
}

class _ParteWorkspaceState extends State<ParteWorkspace> with DataReloadMixin {
  Parte? _parte;
  List<GrupoParte> _grupos = const [];
  bool _loaded = false;
  bool _synced = false;

  @override
  Future<void> reload() async {
    final repo = AppScope.read(context).partes;
    if (!_synced) {
      _synced = true;
      await repo.sincronizarBorrador(widget.parteId);
    }
    final parte = await repo.obtener(widget.parteId);
    final detalles = await repo.detalles(widget.parteId);
    if (!mounted) return;
    setState(() {
      _parte = parte;
      _grupos = GrupoParte.agrupar(detalles);
      _loaded = true;
    });
  }

  Future<void> _changeOfficer() async {
    final s = AppScope.read(context);
    final oficiales = await s.oficiales.listar(soloActivos: true);
    if (!mounted) return;
    final selected = await Navigator.of(context).push<Oficial>(
      MaterialPageRoute(
        builder: (_) => OfficerPickerScreen(
          oficiales: oficiales,
          selectedId: _parte?.oficialId,
        ),
      ),
    );
    if (selected == null || !mounted) return;
    try {
      await s.partes.cambiarOficial(widget.parteId, selected);
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e), error: true);
    }
  }

  Future<void> _discard() async {
    final ok = await confirmAction(
      context,
      title: 'Descartar parte',
      message: 'Se eliminarán todas las marcaciones de este parte en curso.',
      confirmLabel: 'DESCARTAR',
    );
    if (!ok || !mounted) return;
    final s = AppScope.read(context);
    await s.partes.eliminar(widget.parteId);
    if (mounted && widget.fromPreview) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  void _openGroup(int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GroupMarkScreen(
          parteId: widget.parteId,
          grupos: _grupos.map((g) => g.nombre).toList(),
          initialIndex: index,
        ),
      ),
    );
  }

  void _generate() {
    if (widget.fromPreview) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PartePreviewScreen(
          parteId: widget.parteId,
          mode: PreviewMode.nuevo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parte = _parte;
    if (!_loaded) return const Scaffold(body: LoadingView());
    if (parte == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.delete_outline_rounded,
          title: 'Este parte ya no existe',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(parte.esBorrador ? 'Parte en curso' : 'Editar parte'),
        actions: [
          if (parte.esBorrador)
            PopupMenuButton<String>(
              tooltip: 'Más opciones',
              onSelected: (_) => _discard(),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'descartar',
                  child: Text('Descartar parte'),
                ),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(
              '${formatShortDateTime(parte.fechaCreacion)} · ${parte.nombreControlador}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          AppCard(
            onTap: _changeOfficer,
            child: Row(
              children: [
                const Icon(Icons.military_tech_outlined, color: AppColors.gold),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CAP DE SERVICIO',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        parte.nombreOficial,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'CAMBIAR',
                  style: TextStyle(
                    color: AppColors.blue,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TotalsPanel(totales: parte.totales),
          const SizedBox(height: 24),
          const SectionLabel('Grupos'),
          if (_grupos.isEmpty)
            const AppCard(
              child: Text(
                'Este parte no tiene estudiantes.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          for (var i = 0; i < _grupos.length; i++) ...[
            _GroupTile(grupo: _grupos[i], onTap: () => _openGroup(i)),
            const SizedBox(height: 8),
          ],
        ],
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          BigButton(
            label: 'GENERAR PARTE',
            icon: Icons.description_outlined,
            onPressed: _generate,
          ),
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.grupo, required this.onTap});

  final GrupoParte grupo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badges = [
      for (final s in Situacion.marcables)
        if (grupo.count(s) > 0) SituacionBadge(s, count: grupo.count(s)),
    ];
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  grupo.nombre,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${grupo.detalles.length} estudiantes · '
                  '${grupo.novedades == 0 ? 'sin novedades' : '${grupo.novedades} con novedad'}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: badges),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.gold),
        ],
      ),
    );
  }
}
