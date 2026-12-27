import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/user_providers.dart';
import '../services/reminders.dart';
import '../utils/remind_at.dart';

class ExamReminder extends ConsumerWidget {
  const ExamReminder({super.key, required this.id, required this.exam});
  final String id;
  final DateTime? exam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    void message(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));

    Future<void> remind() async {
      if (!await Reminders.enable()) {
        message('Enable notifications in Settings to get reminders');
        return;
      }
      final time = remindAt(exam, DateTime.now());
      await Reminders.schedule(id, time);
      message('Reminder set for ${time.toString().substring(0, 16)}');
    }

    Future<void> cancel() async {
      await Reminders.cancel(id);
      message('Reminder cancelled');
    }

    Future<void> chooseExam() async {
      final now = DateTime.now();
      final first = DateTime(now.year, now.month, now.day + 1);
      final chosen = await showDatePicker(
        context: context,
        firstDate: first,
        initialDate: DateTime(now.year, now.month, now.day + 7),
        lastDate: DateTime(now.year + 5, 12, 31),
      );
      if (chosen == null || !context.mounted) return;
      final date = DateTime(chosen.year, chosen.month, chosen.day, 9);
      ref.read(userRepositoryProvider)!.saveStudy(id, {
        'exam': date.toIso8601String(),
      }).ignore();
    }

    final due = remindAt(exam, DateTime.now());
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.event),
          title: Text(
            exam == null
                ? 'Set exam date'
                : 'Exam · ${exam!.day}/${exam!.month}/${exam!.year}',
          ),
          onTap: chooseExam,
        ),
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: const Text('Remind me once'),
          subtitle: Text(due.toString().substring(0, 16)),
          onTap: remind,
          trailing: IconButton(
            tooltip: 'Cancel reminder',
            icon: const Icon(Icons.notifications_off_outlined),
            onPressed: cancel,
          ),
        ),
      ],
    );
  }
}
