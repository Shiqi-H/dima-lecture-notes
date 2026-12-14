import 'package:material_ui/material_ui.dart';

typedef LectureDetails = ({String title, String course});

/// Asks for the title and the course of a recording.
/// Closes with a [LectureDetails], or null if cancelled.
class ImportDialog extends StatefulWidget {
  const ImportDialog({super.key, required this.fileName, this.course = ''});

  final String fileName;

  /// Suggested course.
  final String course;

  @override
  State<ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<ImportDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(
    // without the extension
    text: widget.fileName.replaceFirst(RegExp(r'\.[^.]+$'), ''),
  );
  late final _course = TextEditingController(text: widget.course);

  @override
  void dispose() {
    _title.dispose();
    _course.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final LectureDetails details = (
      title: _title.text.trim(),
      course: _course.text.trim(),
    );
    Navigator.pop(context, details);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Import recording'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: _required,
              ),
              TextFormField(
                controller: _course,
                decoration: const InputDecoration(labelText: 'Course'),
                validator: _required,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Import')),
      ],
    );
  }
}
