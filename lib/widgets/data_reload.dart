import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../repositories/data_bus.dart';

/// Recarga la pantalla cada vez que cambian los datos guardados.
mixin DataReloadMixin<T extends StatefulWidget> on State<T> {
  DataBus? _bus;
  bool _pending = false;

  Future<void> reload();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bus = AppScope.of(context).bus;
    if (!identical(bus, _bus)) {
      _bus?.removeListener(_onData);
      _bus = bus..addListener(_onData);
      reload();
    }
  }

  void _onData() {
    // Agrupa varias notificaciones seguidas en una sola recarga.
    if (_pending) return;
    _pending = true;
    Future.microtask(() {
      _pending = false;
      if (mounted) reload();
    });
  }

  @override
  void dispose() {
    _bus?.removeListener(_onData);
    super.dispose();
  }
}
