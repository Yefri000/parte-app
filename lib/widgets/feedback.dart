import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../utils/app_exception.dart';

/// Muestra un mensaje breve en la parte inferior.
void showMessage(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.falta : AppColors.navy,
        duration: Duration(seconds: error ? 4 : 2),
      ),
    );
}

/// Mensaje legible para cualquier error.
String errorMessage(Object error) => error is AppException
    ? error.message
    : 'Ocurrió un error inesperado. Intente nuevamente.';

/// Pide confirmación para acciones destructivas.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'ELIMINAR',
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('CANCELAR'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            backgroundColor: destructive ? AppColors.falta : AppColors.navy,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
