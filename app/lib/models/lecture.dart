/// One recorded lecture. Transcript, glossary, slides etc. will be added later.
class Lecture {
  const Lecture({
    required this.id,
    required this.course,
    required this.title,
    required this.date,
  });

  final String id;
  final String course;
  final String title;
  final DateTime date;
}
