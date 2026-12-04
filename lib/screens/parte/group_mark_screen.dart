import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/parte.dart';
import '../../models/parte_totales.dart';
import '../../models/situacion.dart';
import '../../theme/app_colors.dart';
import '../../utils/text_utils.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/situacion_style.dart';
import '../../widgets/totals_panel.dart';

/// Marcación rápida de situaciones dentro de un grupo.
/// Cada toque se guarda al instante; tocar la situación activa la quita.
class GroupMarkScreen extends StatefulWidget {
  const GroupMarkScreen({
    super.key,
    required this.parteId,
    required this.grupos,
    required this.initialIndex,
  });

  final int parteId;
  final List<String> grupos;
  final int initialIndex;

  @override
  State<GroupMarkScreen> createState() => _GroupMarkScreenState();
}

class _GroupMarkScreenState extends State<GroupMarkScreen> {
  final _search = TextEditingController();
  late int _index = widget.initialIndex;
  List<DetalleParte> _all = const [];
  ParteTotales _totales = ParteTotales.zero;
  bool _loaded = false;
  String _query = '';

  /// Evita que dos toques rápidos sobre el mismo estudiante se crucen.
  final _busy = <int>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = AppScope.read(context).partes;
    final detalles = await repo.detalles(widget.parteId);
    final parte = await repo.obtener(widget.parteId);
    if (!mounted) return;
    setState(() {
      _all = detalles;
      _totales = parte?.totales ?? ParteTotales.zero;
      _loaded = true;
    });
  }

  String get _grupo => widget.grupos[_index];

  List<DetalleParte> get _visible => _all
      .where((d) => d.nombreGrupo == _grupo)
      .where((d) => matchesQuery(d.nombreEstudiante, _query))
      .toList();

  Future<void> _mark(DetalleParte d, Situacion s) async {
    if (_busy.contains(d.id)) return;
    final nueva = d.situacion == s ? Situacion.forma : s;
    final previous = d.situacion;
    _busy.add(d.id);
    _replace(d.copyWith(situacion: nueva));
    try {
      final totales = await AppScope.read(context).partes.marcar(d.id, nueva);
      if (mounted) setState(() => _totales = totales);
    } catch (e) {
      _replace(d.copyWith(situacion: previous));
      if (mounted) showMessage(context, errorMessage(e), error: true);
    } finally {
      _busy.remove(d.id);
    }
  }

  void _replace(DetalleParte updated) {
    if (!mounted) return;
    setState(() {
      _all = [for (final d in _all) d.id == updated.id ? updated : d];
    });
  }

  void _goTo(int index) {
    setState(() {
      _index = index;
      _query = '';
      _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final enGrupo = _all.where((d) => d.nombreGrupo == _grupo).toList();
    final novedades = enGrupo.where((d) => d.situacion.isSpecial).length;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_grupo),
            if (_loaded)
              Text(
                '${enGrupo.length} estudiantes · $novedades con novedad',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFFB9C6E0),
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
      body: !_loaded
          ? const LoadingView()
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
                          icon: Icons.search_off_rounded,
                          title: _query.isEmpty
                              ? 'Este grupo no tiene estudiantes'
                              : 'Sin resultados para "$_query"',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                          itemCount: visible.length,
                          itemBuilder: (context, i) => _StudentTile(
                            key: ValueKey(visible[i].id),
                            detalle: visible[i],
                            onSelect: (s) => _mark(visible[i], s),
                          ),
                        ),
                ),
              ],
            ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TotalsStrip(totales: _totales),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: Text(
                          _index > 0 ? widget.grupos[_index - 1] : 'Anterior',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: TextButton.icon(
                          onPressed: _index < widget.grupos.length - 1
                              ? () => _goTo(_index + 1)
                              : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                          label: Text(
                            _index < widget.grupos.length - 1
                                ? widget.grupos[_index + 1]
                                : 'Siguiente',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentTile extends StatelessWidget {
  const _StudentTile({
    super.key,
    required this.detalle,
    required this.onSelect,
  });

  final DetalleParte detalle;
  final ValueChanged<Situacion> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = detalle.situacion;
    final marked = s.isSpecial;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: marked ? s.color.withValues(alpha: 0.06) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: marked ? s.color.withValues(alpha: 0.45) : AppColors.border,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  detalle.nombreEstudiante,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              marked
                  ? SituacionBadge(s)
                  : const Text(
                      'FORMA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final option in Situacion.marcables) ...[
                Expanded(
                  child: _SituationButton(
                    situacion: option,
                    selected: option == s,
                    onTap: () => onSelect(option),
                  ),
                ),
                if (option != Situacion.marcables.last)
                  const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SituationButton extends StatelessWidget {
  const _SituationButton({
    required this.situacion,
    required this.selected,
    required this.onTap,
  });

  final Situacion situacion;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = situacion.color;
    return Semantics(
      button: true,
      selected: selected,
      label: situacion.label,
      child: Material(
        color: selected ? color : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? color : color.withValues(alpha: 0.45),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 42,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    situacion.label,
                    style: TextStyle(
                      color: selected ? AppColors.surface : color,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
