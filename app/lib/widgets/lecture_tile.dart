import 'package:material_ui/material_ui.dart';

import '../models/lecture.dart';

class LectureTile extends StatelessWidget {
  const LectureTile({
    super.key,
    required this.lecture,
    this.selected = false,
    this.onTap,
  });

  final Lecture lecture;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final d = lecture.date;
    return ListTile(
      leading: const Icon(Icons.mic_none),
      title: Text(lecture.title),
      subtitle: Text('${lecture.course} · ${d.day}/${d.month}/${d.year}'),
      selected: selected,
      onTap: onTap,
    );
  }
}
