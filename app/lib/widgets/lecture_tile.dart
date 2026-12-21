import 'package:material_ui/material_ui.dart';

import '../models/lecture.dart';

class LectureTile extends StatelessWidget {
  const LectureTile({
    super.key,
    required this.lecture,
    this.selected = false,
    this.onTap,
    this.onDelete,
  });

  final Lecture lecture;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final d = lecture.date;
    final colors = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: selected ? colors.primaryContainer : colors.surface,
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          child: Icon(
            lecture.jobId == null ? Icons.graphic_eq : Icons.hourglass_top,
            size: 22,
          ),
        ),
        title: Text(
          lecture.title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('${lecture.course} · ${d.day}/${d.month}/${d.year}'),
        trailing: IconButton(
          onPressed: onDelete,
          tooltip: 'Delete',
          icon: const Icon(Icons.delete_outline),
        ),
        selected: selected,
        onTap: onTap,
      ),
    );
  }
}
