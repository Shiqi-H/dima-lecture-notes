import '../widgets/term_editor.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/language.dart';
import '../providers/glossary_providers.dart';
import '../providers/user_providers.dart';
import '../utils/breakpoints.dart';
import '../widgets/glossary_card.dart';

/// Glossary of one course, with search and a choice of translation language.
class GlossaryScreen extends ConsumerStatefulWidget {
  const GlossaryScreen({super.key, required this.course});

  final String course;

  @override
  ConsumerState<GlossaryScreen> createState() => _GlossaryScreenState();
}

class _GlossaryScreenState extends ConsumerState<GlossaryScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allTerms = ref.watch(courseGlossaryProvider(widget.course));
    final language = ref.watch(translationLanguageProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.course} glossary'),
        actions: [
          IconButton(
            onPressed: () => editTerm(context, ref, widget.course),
            tooltip: 'Add term',
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: SafeArea(
        child: allTerms.isEmpty
            ? const Center(child: Text('No terms yet'))
            : ValueListenableBuilder(
                valueListenable: _search,
                builder: (context, value, _) {
                  final query = value.text.trim();
                  final terms = allTerms
                      .where((t) => t.matches(query, language))
                      .toList();
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: TextField(
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search terms and definitions',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: value.text.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: _search.clear,
                                    tooltip: 'Clear search',
                                    icon: const Icon(Icons.clear),
                                  ),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const _LanguagePicker(),
                      Expanded(
                        child: terms.isEmpty
                            ? Center(child: Text('No terms match "$query"'))
                            : _TermList(
                                cards: [
                                  for (final t in terms)
                                    InkWell(
                                      onTap: () => editTerm(
                                        context,
                                        ref,
                                        widget.course,
                                        term: t,
                                      ),
                                      child: GlossaryCard(
                                        key: ValueKey(t.id),
                                        term: t,
                                        language: language,
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Translate to'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<Language>(
                showSelectedIcon: false,
                segments: [
                  for (final l in Language.values)
                    ButtonSegment(value: l, label: Text(l.label)),
                ],
                selected: {ref.watch(translationLanguageProvider)},
                onSelectionChanged: (selection) => ref
                    .read(userRepositoryProvider)
                    ?.saveTranslationLanguage(selection.single),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One column on phones, two on tablets.
class _TermList extends StatelessWidget {
  const _TermList({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= kTabletBreakpoint ? 2 : 1;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          itemCount: (cards.length / columns).ceil(),
          itemBuilder: (context, row) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = row * columns; i < (row + 1) * columns; i++)
                Expanded(
                  child: i < cards.length ? cards[i] : const SizedBox.shrink(),
                ),
            ],
          ),
        );
      },
    );
  }
}
