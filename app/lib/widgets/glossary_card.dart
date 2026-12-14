import 'package:material_ui/material_ui.dart';

import '../models/glossary_term.dart';
import '../models/language.dart';

/// Shows a term as used in class and, below, its translation to [language].
/// Nothing is translated if the lecture already is in that language.
class GlossaryCard extends StatelessWidget {
  const GlossaryCard({super.key, required this.term, required this.language});

  final GlossaryTerm term;
  final Language language;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final translation = term.translations[language];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(term.original.term, style: theme.textTheme.titleMedium),
                // some terms are the same in both languages
                if (translation != null &&
                    translation.term != term.original.term)
                  Text(
                    translation.term,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(term.original.definition),
            if (language != term.lectureLanguage) ...[
              const SizedBox(height: 4),
              Text(
                translation?.definition ?? 'No translation yet',
                style: muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
