import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Luyện theo bài (có [lessonKey]) hoặc làm lại câu sai.
class QuizScreen extends StatefulWidget {
  final AppStore store;
  final int grade;
  final String title;
  final List<Question> questions;
  final String? lessonKey;

  const QuizScreen({
    super.key,
    required this.store,
    required this.grade,
    required this.title,
    required this.questions,
    this.lessonKey,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<QuizItem> items;
  int index = 0;
  int score = 0;
  bool revealed = false;
  bool finished = false;

  QuizItem get item => items[index];

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void dispose() {
    Media.stop();
    super.dispose();
  }

  void _restart() {
    final list = List<Question>.of(widget.questions)..shuffle();
    items = list.map(QuizItem.new).toList();
    index = 0;
    score = 0;
    revealed = false;
    finished = false;
    _autoRead();
  }

  void _autoRead() {
    if (widget.store.autoRead(widget.grade)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _read(warn: false);
      });
    }
  }

  Future<void> _read({bool warn = true}) async {
    final q = item.q;
    final extra = q.type == QType.choice
        ? '. ${item.shuffled.map((i) => q.options[i]).join('. ')}'
        : '';
    final ok = await Media.speak('${q.text}$extra');
    if (!ok && warn && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Máy chưa có giọng đọc tiếng Việt. Nhờ người lớn cài trong phần Chuyển văn bản thành giọng nói nhé.')));
    }
  }

  void _check() {
    setState(() => revealed = true);
    final ok = item.correct;
    if (ok) score++;
    widget.store.markAnswer(item.q.id, ok);
    Media.play(ok ? 'correct' : 'wrong', widget.store.sound);
  }

  void _next() {
    Media.stop();
    if (index + 1 < items.length) {
      setState(() {
        index++;
        revealed = false;
      });
      _autoRead();
      return;
    }
    if (widget.lessonKey != null) {
      widget.store.recordLesson(widget.lessonKey!, score, items.length);
    }
    Media.play('finish', widget.store.sound);
    setState(() => finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (finished) return _result(context);
    final auto = widget.store.autoRead(widget.grade);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: auto ? 'Tắt tự đọc' : 'Bật tự đọc',
            icon: Icon(auto
                ? Icons.record_voice_over
                : Icons.voice_over_off_rounded),
            onPressed: () {
              setState(() => widget.store.setAutoRead(widget.grade, !auto));
              if (auto) Media.stop();
            },
          ),
        ],
      ),
      body: Column(children: [
        LinearProgressIndicator(
            value: (index + (revealed ? 1 : 0)) / items.length, minHeight: 10),
        Expanded(
          child: ListView(
            key: ValueKey('list$index${item.q.id}'),
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                Text('Câu ${index + 1}/${items.length}',
                    style: const TextStyle(fontSize: 16)),
                const Spacer(),
                FilledButton.tonalIcon(
                    onPressed: _read,
                    icon: const Icon(Icons.volume_up_rounded),
                    label: const Text('Đọc')),
              ]),
              QuestionView(
                key: ObjectKey(item),
                item: item,
                revealed: revealed,
                onChanged: () => setState(() {}),
              ),
              if (revealed) ...[
                const SizedBox(height: 12),
                _feedback(),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: revealed
                    ? _next
                    : item.answered
                        ? _check
                        : null,
                child: Text(!revealed
                    ? 'Kiểm tra'
                    : index + 1 < items.length
                        ? 'Câu tiếp theo'
                        : 'Xem kết quả'),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _feedback() {
    final ok = item.correct;
    const praise = ['Giỏi quá!', 'Chính xác!', 'Tuyệt vời!', 'Em làm tốt lắm!'];
    final message = ok
        ? praise[Random(index).nextInt(praise.length)]
        : 'Chưa đúng rồi, không sao cả!';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Mascot(message, face: ok ? '🥳' : '🤗'),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: (ok ? correctColor : wrongColor).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          '${ok ? '' : 'Đáp án đúng:\n${item.correctAnswer}\n\n'}💡 ${item.q.explain}',
          style: const TextStyle(fontSize: 16),
        ),
      ),
    ]);
  }

  Widget _result(BuildContext context) {
    final stars = starsFor(score, items.length);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Text(stars >= 2 ? '🎉' : '💪', style: const TextStyle(fontSize: 90)),
            if (widget.lessonKey != null) Stars(stars, size: 64),
            const SizedBox(height: 12),
            Text('Em đúng $score/${items.length} câu',
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              score == items.length
                  ? 'Không sai câu nào. Bít tự hào về em!'
                  : 'Câu làm sai đã được ghi vào Sổ tay để em ôn lại.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            if (widget.lessonKey != null)
              FilledButton.tonal(
                  onPressed: () => setState(_restart),
                  child: const Text('Làm lại bài này')),
            const SizedBox(height: 10),
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Quay về')),
          ]),
        ),
      ),
    );
  }
}
