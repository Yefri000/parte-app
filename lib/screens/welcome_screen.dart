import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/emi_logo.dart';
import '../widgets/feedback.dart';

/// Pantalla del primer inicio: solo pide el nombre del controlador.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _controller = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final services = AppScope.read(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await services.config.guardarNombreControlador(_controller.text);
      await services.settings.completarOnboarding();
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = errorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Spacer(flex: 2),
                      const EmiLogo(size: 104),
                      const SizedBox(height: 28),
                      Container(width: 48, height: 4, color: AppColors.yellow),
                      const SizedBox(height: 20),
                      const Text(
                        'PARTE!!',
                        style: TextStyle(
                          color: AppColors.surface,
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'CONTROL DE EFECTIVOS',
                        style: TextStyle(
                          color: AppColors.yellow,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(flex: 4),
                      const Text(
                        'Nombre del controlador',
                        style: TextStyle(
                          color: AppColors.goldSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _controller,
                        autofocus: false,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _start(),
                        style: const TextStyle(fontSize: 17),
                        decoration: InputDecoration(
                          hintText: 'Ej. Sgto. Juan Ramos',
                          errorText: _error,
                          errorStyle: const TextStyle(color: Color(0xFFF0B8AF)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Aparecerá como responsable de los partes. Puede cambiarlo luego en Configuración.',
                        style: TextStyle(
                          color: Color(0xFFB9C6E0),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Theme(
                        data: Theme.of(context).copyWith(
                          filledButtonTheme: FilledButtonThemeData(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.yellow,
                              foregroundColor: AppColors.navy,
                              minimumSize: const Size.fromHeight(60),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                        ),
                        child: BigButton(
                          label: 'COMENZAR',
                          loading: _saving,
                          onPressed: _start,
                        ),
                      ),
                    ],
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
