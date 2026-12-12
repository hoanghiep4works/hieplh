import 'dart:async';

import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

class ExamScreen extends StatefulWidget {
  final AppStore store;
  final Subject subject;
  final int grade;
  final ExamKind kind;
  const ExamScreen(
      {super.key,
      required this.store,
      required this.subject,
      required this.grade,
      required this.kind});

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late final Course course =
      widget.store.course(widget.subject, widget.grade);
  late final List<QuizItem> items = widget.kind.build(course);
  late final DateTime deadline =
      DateTime.now().add(Duration(minutes: widget.kind.minutes));
  Timer? timer;
  int index = 0;
  bool submitted = false;

  Duration get left {
    final d = deadline.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  double get score => items.where((i) => i.correct).length * 10 / items.length;

  @override
  void initState() {
    super.initState();
    // Tính theo giờ kết thúc nên thoát ra ngoài ứng dụng không dừng được giờ.
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left == Duration.zero) {
        // Đóng các hộp thoại đang mở trước khi tự nộp bài.
        final route = ModalRoute.of(context);
        if (route != null) {
          Navigator.of(context).popUntil((r) => r == route);
        }
        _submit();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _submit() {
    if (submitted) return;
    timer?.cancel();
    for (final i in items) {
      widget.store.markAnswer(i.q.id, i.correct);
    }
    widget.store
        .recordExam(widget.subject, widget.grade, widget.kind, score);
    Media.play('finish', widget.store.sound);
    setState(() => submitted = true);
  }

  Future<bool> _confirm(String title, String body, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Làm tiếp')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(yes)),
          ],
        ),
      ) ??
      false;

  Future<void> _askSubmit() async {
    final missing = items.where((i) => !i.answered).length;
    final ok = await _confirm(
        'Nộp bài?',
        missing == 0
            ? 'Em đã làm hết các câu.'
            : 'Em còn $missing câu chưa làm xong.',
        'Nộp bài');
    if (ok && mounted) _submit();
  }

  @override
  Widget build(BuildContext context) {
    if (submitted) return ExamResult(course: course, items: items);
    final item = items[index];
    final time =
        '${left.inMinutes.toString().padLeft(2, '0')}:${(left.inSeconds % 60).toString().padLeft(2, '0')}';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _confirm(
            'Thoát bài thi?', 'Bài làm sẽ không được tính điểm.', 'Thoát');
        if (ok && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.kind.label),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text('⏰ $time',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: left.inSeconds < 60 ? wrongColor : null)),
              ),
            ),
          ],
        ),
        body: Column(children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (var i = 0; i < items.length; i++)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                      label: Text('${i + 1}${items[i].answered ? ' ✓' : ''}'),
                      showCheckmark: false,
                      selected: i == index,
                      onSelected: (_) => setState(() => index = i),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              key: ValueKey(index),
              padding: const EdgeInsets.all(16),
              children: [
                QuestionView(
                  key: ObjectKey(item),
                  item: item,
                  onChanged: () => setState(() {}),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                IconButton.filledTonal(
                  onPressed: index > 0 ? () => setState(() => index--) : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 10),
                Expanded(
                    child: FilledButton(
                        onPressed: _askSubmit, child: const Text('Nộp bài'))),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: index + 1 < items.length
                      ? () => setState(() => index++)
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Điểm số, phân tích theo chủ đề và xem lại bài.
class ExamResult extends StatelessWidget {
  final Course course;
  final List<QuizItem> items;
  const ExamResult({super.key, required this.course, required this.items});

  @override
  Widget build(BuildContext context) {
    final right = items.where((i) => i.correct).length;
    final score = right * 10 / items.length;
    final topics = <int, List<QuizItem>>{};
    final review = <Lesson>{};
    for (final i in items) {
      final lesson = course.lessonOf(i.q);
      topics.putIfAbsent(lesson.topic, () => []).add(i);
      if (!i.correct) review.add(lesson);
    }
    final sortedReview = review.toList()
      ..sort((a, b) => course.lessons.indexOf(a) - course.lessons.indexOf(b));

    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả bài thi')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: Text(score.toStringAsFixed(1),
              style: TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
                  color: score >= 5 ? correctColor : wrongColor)),
        ),
        Center(
            child: Text('Đúng $right/${items.length} câu',
                style: const TextStyle(fontSize: 18))),
        const SizedBox(height: 16),
        const Text('Em làm thế nào ở từng chủ đề?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        for (final t in topics.keys.toList()..sort())
          () {
            final list = topics[t]!;
            final ok = list.where((i) => i.correct).length;
            final ratio = ok / list.length;
            return Card(
              child: ListTile(
                title: Text(course.topics[t] ?? ''),
                subtitle: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 10,
                    color: ratio >= 0.7 ? correctColor : wrongColor),
                trailing:
                    Text('$ok/${list.length} ${ratio >= 0.7 ? '👍' : '📖'}'),
              ),
            );
          }(),
        if (sortedReview.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Em nên ôn thêm',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          for (final l in sortedReview)
            ListTile(
                dense: true,
                leading: const Icon(Icons.menu_book_rounded),
                title: Text('Bài ${l.number}: ${l.title}')),
        ],
        const SizedBox(height: 12),
        const Text('Xem lại bài làm',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        for (var n = 0; n < items.length; n++)
          Card(
            child: ExpansionTile(
              leading: Icon(
                  items[n].correct ? Icons.check_circle : Icons.cancel,
                  color: items[n].correct ? correctColor : wrongColor),
              title: Text('Câu ${n + 1}: ${items[n].q.text}'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'Đáp án đúng:\n${items[n].correctAnswer}\n\n💡 ${items[n].q.explain}'),
              ],
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Quay về')),
        const SizedBox(height: 16),
      ]),
    );
  }
}
