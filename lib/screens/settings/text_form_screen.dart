import 'package:material_ui/material_ui.dart';

import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

/// Formulario de un solo campo (nombre del controlador, nombre de grupo...).
class TextFormScreen extends StatefulWidget {
  const TextFormScreen({
    super.key,
    required this.title,
    required this.label,
    required this.onSave,
    this.initialValue = '',
    this.helper,
    this.hint,
  });

  final String title;
  final String label;
  final String initialValue;
  final String? helper;
  final String? hint;
  final Future<void> Function(String value) onSave;

  @override
  State<TextFormScreen> createState() => _TextFormScreenState();
}

class _TextFormScreenState extends State<TextFormScreen> {
  late final _controller = TextEditingController(text: widget.initialValue);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_controller.text);
      if (mounted) Navigator.pop(context, true);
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
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: widget.hint,
              helperText: widget.helper,
              errorText: _error,
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionArea(
        children: [
          BigButton(label: 'GUARDAR', loading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
