import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/parte.dart';
import '../theme/app_colors.dart';
import '../utils/date_utils.dart';
import '../widgets/common.dart';
import '../widgets/data_reload.dart';
import '../widgets/emi_logo.dart';
import 'home_shell.dart';
import 'parte/parte_preview_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with DataReloadMixin {
  String _nombre = '';
  int _residentes = 0;
  int _grupos = 0;
  Parte? _ultimo;
  Parte? _borrador;
  bool _loaded = false;

  @override
  Future<void> reload() async {
    final s = AppScope.read(context);
    final results = await Future.wait([
      s.config.nombreControlador(),
      s.estudiantes.contarActivos(),
      s.grupos.contar(),
      s.partes.ultimoGenerado(),
      s.partes.borradorActual(),
    ]);
    if (!mounted) return;
    setState(() {
      _nombre = results[0] as String;
      _residentes = results[1] as int;
      _grupos = results[2] as int;
      _ultimo = results[3] as Parte?;
      _borrador = results[4] as Parte?;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tab = AppScope.of(context).tab;
    final now = DateTime.now();
    if (!_loaded) return const LoadingView();
    return Column(
      children: [
        _Header(nombre: _nombre, now: now),
        Expanded(
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              value: _residentes,
                              label: 'Residentes',
                              icon: Icons.groups_outlined,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatTile(
                              value: _grupos,
                              label: _grupos == 1 ? 'Grupo' : 'Grupos',
                              icon: Icons.layers_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const SectionLabel('Último parte'),
                      _LastParteCard(
                        parte: _ultimo,
                        onTap: _ultimo == null
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PartePreviewScreen(
                                    parteId: _ultimo!.id,
                                    mode: PreviewMode.historial,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    children: [
                      BigButton(
                        height: 72,
                        icon: _borrador == null
                            ? Icons.add_task_rounded
                            : Icons.play_arrow_rounded,
                        label: _borrador == null
                            ? 'NUEVO PARTE'
                            : 'CONTINUAR PARTE',
                        onPressed: () => tab.value = HomeShell.tabParte,
                      ),
                      const SizedBox(height: 10),
                      OutlineButton(
                        icon: Icons.history_rounded,
                        label: 'VER HISTORIAL',
                        onPressed: () => tab.value = HomeShell.tabHistorial,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.nombre, required this.now});

  final String nombre;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.navy,
        border: Border(bottom: BorderSide(color: AppColors.yellow, width: 4)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${greetingFor(now)},',
                      style: const TextStyle(
                        color: Color(0xFFB9C6E0),
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      nombre,
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: AppColors.yellow,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            formatLongDate(now),
                            style: const TextStyle(
                              color: Color(0xFFB9C6E0),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const EmiLogo(size: 68),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
  });

  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.gold, size: 22),
          const SizedBox(height: 12),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _LastParteCard extends StatelessWidget {
  const _LastParteCard({required this.parte, this.onTap});

  final Parte? parte;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = parte;
    if (p == null) {
      return const AppCard(
        child: Row(
          children: [
            Icon(Icons.inbox_outlined, color: AppColors.gold),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Aún no hay partes generados.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      );
    }
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatShortDateTime(p.fechaCreacion),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  p.nombreOficial,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                if (p.fueEditado) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Editado ${formatShortDateTime(p.fechaModificacion)}',
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${p.totales.forman}/${p.totales.efectivo}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text(
                'forman',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.gold),
        ],
      ),
    );
  }
}
