import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/app_services.dart';
import 'theme/app_theme.dart';

class ParteApp extends StatefulWidget {
  const ParteApp({super.key, required this.services});

  final AppServices services;

  @override
  State<ParteApp> createState() => _ParteAppState();
}

class _ParteAppState extends State<ParteApp> with WidgetsBindingObserver {
  bool? _configured;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkConfigured();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Limpia el historial cada vez que la aplicación vuelve al frente.
    if (state == AppLifecycleState.resumed) {
      widget.services.limpiarHistorial();
    }
  }

  Future<void> _checkConfigured() async {
    final name = await widget.services.config.nombreControlador();
    if (!mounted) return;
    setState(
      () => _configured =
          name.isNotEmpty && widget.services.settings.onboardingCompletado,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: widget.services,
      child: MaterialApp(
        title: 'PARTE!!',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: switch (_configured) {
          null => const Scaffold(),
          false => WelcomeScreen(
            onDone: () => setState(() => _configured = true),
          ),
          true => const HomeShell(),
        },
      ),
    );
  }
}
