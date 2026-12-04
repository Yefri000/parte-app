import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/data_reload.dart';
import 'groups_screen.dart';
import 'import_screen.dart';
import 'officers_screen.dart';
import 'text_form_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with DataReloadMixin {
  String _nombre = '';
  int _grupos = 0;
  int _estudiantes = 0;
  int _oficiales = 0;

  @override
  Future<void> reload() async {
    final s = AppScope.read(context);
    final nombre = await s.config.nombreControlador();
    final grupos = await s.grupos.contar();
    final estudiantes = await s.estudiantes.contarActivos();
    final oficiales = (await s.oficiales.listar()).length;
    if (!mounted) return;
    setState(() {
      _nombre = nombre;
      _grupos = grupos;
      _estudiantes = estudiantes;
      _oficiales = oficiales;
    });
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  void _editName() {
    final s = AppScope.read(context);
    _push(
      TextFormScreen(
        title: 'Nombre del controlador',
        label: 'Nombre',
        initialValue: _nombre,
        helper: 'Aparece como responsable en los nuevos partes.',
        onSave: s.config.guardarNombreControlador,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const SectionLabel('Controlador'),
          _Tile(
            icon: Icons.person_outline_rounded,
            title: _nombre,
            subtitle: 'Toque para modificar',
            onTap: _editName,
          ),
          const SizedBox(height: 24),
          const SectionLabel('Padrón'),
          _Tile(
            icon: Icons.layers_outlined,
            title: 'Grupos y estudiantes',
            subtitle: '$_grupos grupos · $_estudiantes estudiantes activos',
            onTap: () => _push(const GroupsScreen()),
          ),
          const SizedBox(height: 8),
          _Tile(
            icon: Icons.badge_outlined,
            title: 'Oficiales',
            subtitle: '$_oficiales registrados',
            onTap: () => _push(const OfficersScreen()),
          ),
          const SizedBox(height: 24),
          const SectionLabel('Datos'),
          AppCard(
            color: AppColors.navy,
            borderColor: AppColors.navy,
            onTap: () => _push(const ImportScreen()),
            child: const Row(
              children: [
                Icon(
                  Icons.upload_file_rounded,
                  color: AppColors.gold,
                  size: 28,
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CARGAR DATOS',
                        style: TextStyle(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Importar estudiantes y oficiales desde Excel (.xlsx)',
                        style: TextStyle(
                          color: AppColors.goldSoft,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.gold),
              ],
            ),
          ),
          const SizedBox(height: 32),
          const Center(
            child: Text(
              'PARTE!! v1.0 · Datos guardados solo en este dispositivo',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AppColors.blue),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.gold),
        ],
      ),
    );
  }
}
