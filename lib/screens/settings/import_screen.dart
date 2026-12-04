import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../services/excel_import_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

/// Importación de estudiantes y oficiales desde un archivo .xlsx:
/// seleccionar → revisar resumen → confirmar.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  bool _busy = false;
  String? _fileName;
  PlanImportacion? _plan;
  ResultadoImportacion? _result;
  String? _error;
  bool _actualizar = false;

  Future<void> _pick() async {
    final importador = AppScope.read(context).importador;
    setState(() {
      _error = null;
      _result = null;
    });
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
        dialogTitle: 'Seleccione el archivo Excel',
      );
      if (files.isEmpty || !mounted) return;
      final file = files.first;
      if (file.extension?.toLowerCase() != 'xlsx') {
        setState(() => _error = 'El archivo debe tener extensión .xlsx.');
        return;
      }
      setState(() => _busy = true);
      final bytes = await file.xFile.readAsBytes();
      final archivo = importador.leer(bytes);
      final plan = await importador.planificar(archivo);
      if (!mounted) return;
      setState(() {
        _fileName = file.name;
        _plan = plan;
        _actualizar = false;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _plan = null;
        _error = errorMessage(e);
      });
    }
  }

  Future<void> _confirm() async {
    final plan = _plan!;
    final importador = AppScope.read(context).importador;
    setState(() => _busy = true);
    try {
      final result = await importador.aplicar(
        plan.archivo,
        actualizarExistentes: _actualizar,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _plan = null;
        _result = result;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No se importó ningún dato. ${errorMessage(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Cargar datos')),
      body: _busy
          ? const LoadingView()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                if (_error != null) ...[
                  _Banner(text: _error!, color: AppColors.falta),
                  const SizedBox(height: 16),
                ],
                if (result != null)
                  _ResultView(result: result)
                else if (plan != null)
                  _PlanView(
                    plan: plan,
                    fileName: _fileName ?? '',
                    actualizar: _actualizar,
                    onActualizarChanged: (v) => setState(() => _actualizar = v),
                  )
                else
                  const _FormatHelp(),
              ],
            ),
      bottomNavigationBar: _busy
          ? null
          : BottomActionArea(
              children: [
                if (plan != null) ...[
                  OutlineButton(label: 'ELEGIR OTRO ARCHIVO', onPressed: _pick),
                  BigButton(
                    label: 'CONFIRMAR IMPORTACIÓN',
                    icon: Icons.check_rounded,
                    onPressed: _confirm,
                  ),
                ] else if (result != null)
                  BigButton(
                    label: 'LISTO',
                    onPressed: () => Navigator.pop(context),
                  )
                else
                  BigButton(
                    label: 'SELECCIONAR ARCHIVO',
                    icon: Icons.folder_open_rounded,
                    onPressed: _pick,
                  ),
              ],
            ),
    );
  }
}

class _FormatHelp extends StatelessWidget {
  const _FormatHelp();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Seleccione un archivo Excel (.xlsx) con dos hojas:',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        _SheetExample(
          title: 'Hoja 1 · ESTUDIANTES',
          headers: const ['NOMBRE', 'AÑO'],
          rows: const [
            ['Yefri Antony Cuenca Mamani', 'Primer año'],
            ['Alex Rodriguez Godoy', 'Segundo año'],
          ],
        ),
        const SizedBox(height: 12),
        _SheetExample(
          title: 'Hoja 2 · OFICIALES',
          headers: const ['NOMBRE'],
          rows: const [
            ['Cap. Juan Pérez'],
            ['Tte. Carlos Mendoza'],
          ],
        ),
        const SizedBox(height: 20),
        const _Bullet(
          'Los grupos (años) que no existan se crean automáticamente.',
        ),
        const _Bullet('Antes de guardar verá un resumen y deberá confirmar.'),
        const _Bullet(
          'Puede volver a importar cuando quiera: nunca se duplican registros.',
        ),
      ],
    );
  }
}

class _SheetExample extends StatelessWidget {
  const _SheetExample({
    required this.title,
    required this.headers,
    required this.rows,
  });

  final String title;
  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    TableRow row(List<String> cells, {bool header = false}) => TableRow(
      decoration: header
          ? const BoxDecoration(color: AppColors.goldSoft)
          : null,
      children: [
        for (final c in cells)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(
              c,
              style: TextStyle(
                fontSize: 13,
                fontWeight: header ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
      ],
    );
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Table(
            border: TableBorder.all(color: AppColors.border),
            columnWidths: headers.length == 2
                ? const {0: FlexColumnWidth(2), 1: FlexColumnWidth(1.1)}
                : null,
            children: [
              row(headers, header: true),
              for (final r in rows) row(r),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_rounded, size: 16, color: AppColors.blue),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PlanView extends StatelessWidget {
  const _PlanView({
    required this.plan,
    required this.fileName,
    required this.actualizar,
    required this.onActualizarChanged,
  });

  final PlanImportacion plan;
  final String fileName;
  final bool actualizar;
  final ValueChanged<bool> onActualizarChanged;

  @override
  Widget build(BuildContext context) {
    final a = plan.archivo;
    final conflictos = [
      ...plan.estudiantesConflicto,
      ...plan.oficialesConflicto,
    ];
    final observaciones = [...a.advertencias, ...a.errores, ...a.duplicados];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.description_outlined, color: AppColors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                fileName,
                style: const TextStyle(fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SectionLabel('Resumen'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              _SummaryRow(
                'Estudiantes nuevos',
                plan.estudiantesNuevos,
                highlight: true,
              ),
              _SummaryRow(
                'Estudiantes sin cambios',
                plan.estudiantesSinCambios,
              ),
              _SummaryRow(
                'Estudiantes ya existentes con diferencias',
                plan.estudiantesConflicto.length,
              ),
              const Divider(),
              _SummaryRow(
                'Grupos nuevos',
                plan.gruposNuevos.length,
                highlight: true,
              ),
              const Divider(),
              _SummaryRow(
                'Oficiales nuevos',
                plan.oficialesNuevos,
                highlight: true,
              ),
              _SummaryRow('Oficiales sin cambios', plan.oficialesSinCambios),
              _SummaryRow(
                'Oficiales con diferencias',
                plan.oficialesConflicto.length,
              ),
              const Divider(),
              _SummaryRow('Filas vacías ignoradas', a.filasVacias),
              _SummaryRow('Duplicados en el archivo', a.duplicados.length),
              _SummaryRow('Filas incompletas', a.errores.length),
            ],
          ),
        ),
        if (plan.gruposNuevos.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionLabel('Se crearán los grupos'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in plan.gruposNuevos)
                Chip(
                  label: Text(g),
                  backgroundColor: AppColors.goldSoft,
                  side: BorderSide.none,
                ),
            ],
          ),
        ],
        if (conflictos.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionLabel('Registros existentes'),
          AppCard(
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                RadioGroup<bool>(
                  groupValue: actualizar,
                  onChanged: (v) => onActualizarChanged(v ?? false),
                  child: const Column(
                    children: [
                      RadioListTile<bool>(
                        value: false,
                        title: Text('Conservar los datos actuales'),
                      ),
                      RadioListTile<bool>(
                        value: true,
                        title: Text('Actualizar con los datos del archivo'),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                for (final c in conflictos.take(30))
                  ListTile(
                    dense: true,
                    title: Text(c.nombreArchivo),
                    subtitle: Text(c.detalle),
                  ),
                if (conflictos.length > 30)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'y ${conflictos.length - 30} más…',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (observaciones.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionLabel('Observaciones (no se importarán)'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final o in observaciones.take(40))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(
                      '• $o',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                if (observaciones.length > 40)
                  Text(
                    'y ${observaciones.length - 40} más…',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.highlight = false});

  final String label;
  final int value;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: value == 0 ? AppColors.textSecondary : AppColors.text,
            ),
          ),
        ),
        Text(
          '$value',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: highlight && value > 0 ? AppColors.navy : null,
          ),
        ),
      ],
    ),
  );
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.result});

  final ResultadoImportacion result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Icon(
          Icons.check_circle_outline_rounded,
          size: 64,
          color: AppColors.blue,
        ),
        const SizedBox(height: 12),
        const Text(
          'Importación completada',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 24),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              _SummaryRow(
                'Estudiantes registrados',
                r.estudiantesCreados,
                highlight: true,
              ),
              _SummaryRow(
                'Estudiantes actualizados',
                r.estudiantesActualizados,
              ),
              _SummaryRow('Grupos creados', r.gruposCreados, highlight: true),
              _SummaryRow(
                'Oficiales registrados',
                r.oficialesCreados,
                highlight: true,
              ),
              _SummaryRow('Oficiales actualizados', r.oficialesActualizados),
              _SummaryRow('Existentes conservados sin cambios', r.omitidos),
            ],
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline_rounded, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
