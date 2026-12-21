import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/glossary_term.dart';
import '../models/language.dart';
import '../providers/glossary_providers.dart';
import '../providers/user_providers.dart';

Future<void> editTerm(
  BuildContext context,
  WidgetRef ref,
  String course, {
  GlossaryTerm? term,
  String quote = '',
  Language source = Language.english,
}) async {
  source = term?.lectureLanguage ?? source;
  var target = ref.read(translationLanguageProvider);
  if (target == source) target = Language.values.firstWhere((l) => l != source);
  final fields = [
    term?.original.term ?? '',
    term?.original.definition ?? quote,
    term?.translations[target]?.term ?? '',
    term?.translations[target]?.definition ?? '',
  ];
  final labels = [
    'Term · ${source.label}',
    'Definition or quote',
    'Translation · ${target.label}',
    'Translated definition',
  ];
  final key = GlobalKey<FormState>();
  final save = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(term == null ? 'Add term' : 'Edit term'),
      scrollable: true,
      content: Form(
        key: key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 4; i++)
              TextFormField(
                initialValue: fields[i],
                readOnly: i == 0 && term != null,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(labelText: labels[i]),
                onChanged: (v) => fields[i] = v.trim(),
                validator: (v) => i < 2 && (v ?? '').trim().isEmpty
                    ? 'Required'
                    : i.isEven && (v?.length ?? 0) > 80
                    ? 'Up to 80 characters'
                    : null,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (key.currentState!.validate()) Navigator.pop(ctx, true);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (save == true && context.mounted) {
    try {
      await ref
          .read(userRepositoryProvider)!
          .saveTerm(
            course,
            TermText(fields[0], fields[1]),
            source,
            target,
            TermText(fields[2], fields[3]),
          );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Could not save term')));
      }
    }
  }
}
