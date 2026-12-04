import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'parte/parte_tab.dart';
import 'settings/settings_screen.dart';

/// Navegación principal con cuatro secciones.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const tabInicio = 0;
  static const tabParte = 1;
  static const tabHistorial = 2;
  static const tabConfig = 3;

  @override
  Widget build(BuildContext context) {
    final tab = AppScope.of(context).tab;
    return ValueListenableBuilder<int>(
      valueListenable: tab,
      builder: (context, index, _) => PopScope(
        canPop: index == tabInicio,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) tab.value = tabInicio;
        },
        child: Scaffold(
          body: IndexedStack(
            index: index,
            children: const [
              HomeScreen(),
              ParteTab(),
              HistoryScreen(),
              SettingsScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => tab.value = i,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check_rounded),
                label: 'Tomar parte',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_rounded),
                label: 'Historial',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Configuración',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
