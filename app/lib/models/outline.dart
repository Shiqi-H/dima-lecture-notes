import 'study.dart';

// index 是第几句话，点击后从那里播放
class OutlinePoint {
  const OutlinePoint(this.index, this.text);
  final int index;
  final String text;
}

class OutlineSection {
  const OutlineSection(this.index, this.title, this.points);
  final int index;
  final String title;
  final List<OutlinePoint> points;
}

class Outline {
  const Outline(this.title, this.sections);
  final String title;
  final List<OutlineSection> sections;

  factory Outline.fromJson(Data json) {
    final sections = <OutlineSection>[];
    for (final s in json['sections']) {
      final points = <OutlinePoint>[];
      for (final p in s['points']) {
        points.add(OutlinePoint(p['index'], p['text']));
      }
      sections.add(OutlineSection(s['index'], s['title'], points));
    }
    return Outline(json['title'], sections);
  }

  Data toJson() => {
    'title': title,
    'sections': [
      for (final s in sections)
        {
          'index': s.index,
          'title': s.title,
          'points': [
            for (final p in s.points) {'index': p.index, 'text': p.text},
          ],
        },
    ],
  };
}
