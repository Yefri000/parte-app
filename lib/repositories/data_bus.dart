import 'package:flutter/foundation.dart';

/// Notifica a las pantallas cuando los datos guardados cambian, para que
/// se actualicen sin recargar manualmente.
class DataBus extends ChangeNotifier {
  void changed() => notifyListeners();
}
