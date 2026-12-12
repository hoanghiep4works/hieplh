import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

class BadgeScreen extends StatelessWidget {
  final AppStore store;
  final Subject subject;
  final int grade;
  const BadgeScreen(
      {super.key,
      required this.store,
      required this.subject,
      required this.grade});

  @override
  Widget build(BuildContext context) {
    final course = store.course(subject, grade);

    bool allStars(bool Function(Lesson) test) {
      final list = course.lessons.where(test).toList();
      return list.isNotEmpty && list.every((l) => store.stars(l.key) >= 2);
    }

    bool passed(ExamKind k) => (store.examBest(subject, grade, k) ?? 0) >= 5;
    final kinds = ExamKind.values.where((k) => k.countFor(course) > 0);

    final badges = <(String, String, String, bool)>[
      if (subject == Subject.tinHoc) ...[
        (
          '⌨️',
          'Chuyên gia Bàn phím',
          'Đạt 2 sao ở mọi bài về bàn phím, gõ chữ',
          allStars((l) {
            final t = l.title.toLowerCase();
            return t.contains('bàn phím') || t.contains('soạn thảo');
          })
        ),
        (
          '🛡️',
          'Chiến binh An toàn số',
          'Đạt 2 sao ở mọi bài chủ đề 4',
          allStars((l) => l.topic == 4)
        ),
        (
          '🐱',
          'Lập trình viên Nhí',
          'Đạt 2 sao ở mọi bài chủ đề 6',
          allStars((l) => l.topic == 6)
        ),
      ] else
        (
          '🛠️',
          'Nhà Công nghệ Nhí',
          'Đạt 2 sao ở mọi bài học',
          allStars((l) => true)
        ),
      for (final k in kinds)
        ('🏅', 'Vượt ải ${k.label}', 'Thi thử đạt từ 5 điểm', passed(k)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Huy hiệu ${subject.label} $grade')),
      body: GridView.extent(
        maxCrossAxisExtent: 220,
        padding: const EdgeInsets.all(12),
        childAspectRatio: 0.8,
        children: [
          for (final (icon, title, how, earned) in badges)
            Card(
              color: earned ? const Color(0xFFFFF3C4) : null,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(earned ? icon : '🔒',
                          style: const TextStyle(fontSize: 48)),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Flexible(
                          child: Text(earned ? 'Đã đạt!' : how,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12))),
                    ]),
              ),
            ),
        ],
      ),
    );
  }
}

/// Báo cáo cho phụ huynh / giáo viên.
class ReportScreen extends StatelessWidget {
  final AppStore store;
  final Subject subject;
  final int grade;
  const ReportScreen(
      {super.key,
      required this.store,
      required this.subject,
      required this.grade});

  Future<void> _reset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xoá toàn bộ kết quả?'),
        content: const Text(
            'Sao, điểm thi và sổ tay của cả hai môn, mọi khối lớp sẽ bị xoá và không khôi phục được.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Giữ lại')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xoá')),
        ],
      ),
    );
    if (ok == true) store.reset();
  }

  @override
  Widget build(BuildContext context) {
    final course = store.course(subject, grade);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text('Báo cáo ${subject.label} lớp $grade')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (store.name.isNotEmpty)
            Text('Học sinh: ${store.name}',
                style: const TextStyle(fontSize: 18)),
          Text(
              'Số câu đang cần ôn lại: ${store.wrongQuestions(subject, grade).length}'),
          for (final hk in [1, 2]) ..._semester(course, hk),
          const SizedBox(height: 16),
          const Text('Thi thử (điểm cao nhất)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          for (final k
              in ExamKind.values.where((k) => k.countFor(course) > 0))
            ListTile(
              dense: true,
              title: Text(k.label),
              subtitle: Text('Đã thi ${store.examTimes(subject, grade, k)} lần'),
              trailing: Text(
                  store.examBest(subject, grade, k)?.toStringAsFixed(1) ?? '—',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
              onPressed: () => _reset(context),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Xoá kết quả để học lại từ đầu')),
        ]),
      ),
    );
  }

  List<Widget> _semester(Course course, int hk) {
    final list = course.semester(hk);
    if (list.isEmpty) return const [];
    final done = list.where((l) => store.best(l.key) != null).length;
    return [
      const SizedBox(height: 16),
      Text('Học kì $hk: đã học $done/${list.length} bài',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      for (final l in list)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Bài ${l.number}: ${l.title}')),
              Text(store.best(l.key) == null ? '—' : '${store.best(l.key)}%'),
              const SizedBox(width: 6),
              Stars(store.stars(l.key), size: 16),
            ]),
            const SizedBox(height: 3),
            LinearProgressIndicator(
                value: (store.best(l.key) ?? 0) / 100, minHeight: 8),
          ]),
        ),
    ];
  }
}
