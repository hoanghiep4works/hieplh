import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'exam.dart';
import 'progress.dart';
import 'quiz.dart';

class GradeScreen extends StatelessWidget {
  final AppStore store;
  final Subject subject;
  final int grade;
  const GradeScreen(
      {super.key,
      required this.store,
      required this.subject,
      required this.grade});

  void _open(BuildContext context, Widget screen) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final course = store.course(subject, grade);
    return DefaultTabController(
      length: 3,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final wrong = store.wrongQuestions(subject, grade);
          return Scaffold(
            appBar: AppBar(
              title: Text('${subject.label} lớp $grade'),
              actions: [
                IconButton(
                  tooltip: 'Huy hiệu',
                  icon: const Icon(Icons.emoji_events_rounded),
                  onPressed: () => _open(
                      context, BadgeScreen(
                          store: store, subject: subject, grade: grade)),
                ),
                IconButton(
                  tooltip: 'Báo cáo cho phụ huynh, giáo viên',
                  icon: const Icon(Icons.bar_chart_rounded),
                  onPressed: () => _open(
                      context, ReportScreen(
                          store: store, subject: subject, grade: grade)),
                ),
              ],
              bottom: const TabBar(tabs: [
                Tab(text: 'Học kì 1'),
                Tab(text: 'Học kì 2'),
                Tab(text: 'Thi thử'),
              ]),
            ),
            body: TabBarView(children: [
              _lessons(context, course, 1),
              _lessons(context, course, 2),
              _exams(context, course),
            ]),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text('Sổ tay câu sai (${wrong.length})'),
                  onPressed: wrong.isEmpty
                      ? null
                      : () => _open(
                          context,
                          QuizScreen(
                            store: store,
                            grade: grade,
                            title: 'Làm lại câu sai',
                            questions: wrong,
                          )),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _lessons(BuildContext context, Course course, int hk) {
    final list = course.semester(hk);
    if (list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topCenter,
          child: Mascot('Học kì này chưa có câu hỏi. Em chờ thầy cô bổ sung nhé!'),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (var i = 0; i < list.length; i++) ...[
          if (i == 0 || list[i].topic != list[i - 1].topic)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
              child: Text(
                  'Chủ đề ${list[i].topic}: ${course.topics[list[i].topic]}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: CircleAvatar(child: Text(list[i].number)),
              title: Text(list[i].title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Align(
                  alignment: Alignment.centerLeft,
                  child: Stars(store.stars(list[i].key))),
              trailing: const Icon(Icons.play_arrow_rounded, size: 32),
              onTap: () => _open(
                  context,
                  QuizScreen(
                    store: store,
                    grade: grade,
                    title: 'Bài ${list[i].number}: ${list[i].title}',
                    questions: list[i].questions,
                    lessonKey: list[i].key,
                  )),
            ),
          ),
        ],
      ],
    );
  }

  Widget _exams(BuildContext context, Course course) => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Mascot('Đề được trộn ngẫu nhiên. Nộp bài xong mới biết điểm!'),
          const SizedBox(height: 12),
          for (final kind
              in ExamKind.values.where((k) => k.countFor(course) > 0))
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: const Text('📝', style: TextStyle(fontSize: 34)),
                title: Text(kind.label,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${kind.countFor(course)} câu • ${kind.minutes} phút'
                    '${store.examBest(subject, grade, kind) == null ? '' : '\nĐiểm cao nhất: ${store.examBest(subject, grade, kind)!.toStringAsFixed(1)}'}'),
                trailing: const Icon(Icons.play_arrow_rounded, size: 32),
                onTap: () => _open(context,
                    ExamScreen(
                        store: store,
                        subject: subject,
                        grade: grade,
                        kind: kind)),
              ),
            ),
        ],
      );
}
