import 'dart:math';

/// M: trắc nghiệm, T: đúng/sai, G: nối cặp, O: sắp xếp.
enum QType { choice, trueFalse, matching, ordering }

/// Môn học. Câu hỏi nằm ở assets/data/<file><lớp>.txt
enum Subject {
  tinHoc('Tin học', '💻', 'lop', 'K', ''),
  congNghe('Công nghệ', '🔧', 'cn', 'CN', 'cn_');

  final String label;
  final String icon;
  final String file;

  /// Tiền tố mã bài và khoá lưu điểm, để hai môn không lẫn tiến độ.
  final String idPrefix;
  final String examPrefix;
  const Subject(
      this.label, this.icon, this.file, this.idPrefix, this.examPrefix);
}

class Question {
  final String id;
  final QType type;
  final String emoji;
  final String text;
  final String explain;

  /// M: 2-4 lựa chọn, lựa chọn đầu tiên là đáp án đúng.
  /// O: các bước theo đúng thứ tự.
  final List<String> options;
  final bool truth;
  final List<MapEntry<String, String>> pairs;

  Question({
    required this.id,
    required this.type,
    required this.emoji,
    required this.text,
    required this.explain,
    this.options = const [],
    this.truth = false,
    this.pairs = const [],
  });
}

class Lesson {
  final String key;
  final String number;
  final int semester;
  final int topic;
  final String title;
  final List<Question> questions = [];

  Lesson(this.key, this.number, this.semester, this.topic, this.title);
}

class Course {
  final Subject subject;
  final int grade;
  final Map<int, String> topics;
  final List<Lesson> lessons;

  Course(this.subject, this.grade, this.topics, this.lessons);

  List<Lesson> semester(int hk) =>
      lessons.where((l) => l.semester == hk).toList();

  Question? find(String id) {
    for (final l in lessons) {
      for (final q in l.questions) {
        if (q.id == id) return q;
      }
    }
    return null;
  }

  Lesson lessonOf(Question q) =>
      lessons.firstWhere((l) => l.questions.contains(q));
}

/// Đọc file ngân hàng câu hỏi. Ném [FormatException] kèm số dòng nếu ghi sai.
Course parseCourse(Subject subject, int grade, String source) {
  final topics = <int, String>{};
  final lessons = <Lesson>[];
  final lines = source.split('\n');

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty || line.startsWith('# ')) continue;
    final p = line.split('|').map((s) => s.trim()).toList();

    Never fail(String why) =>
        throw FormatException(
        '${subject.file}$grade.txt dòng ${i + 1}: $why');

    void need(int n) {
      if (p.length != n) fail('cần $n cột, đang có ${p.length}');
    }

    if (p[0].startsWith('@')) {
      need(2);
      topics[int.parse(p[0].substring(1))] = p[1];
      continue;
    }
    if (p[0].startsWith('#')) {
      need(4);
      final no = p[0].substring(1);
      final hk = int.parse(p[1]);
      final digits = no.replaceAll(RegExp(r'[^0-9]'), '').padLeft(2, '0');
      final suffix = no.replaceAll(RegExp(r'[0-9]'), '');
      lessons.add(Lesson('${subject.idPrefix}${grade}_HK${hk}_B$digits$suffix',
          no, hk, int.parse(p[2]), p[3]));
      continue;
    }
    if (lessons.isEmpty) fail('câu hỏi phải nằm dưới một dòng bài học (#)');

    final lesson = lessons.last;
    final id =
        '${lesson.key}_${(lesson.questions.length + 1).toString().padLeft(2, '0')}';

    switch (p[0]) {
      case 'M':
        if (p.length < 6 || p.length > 8) {
          fail('trắc nghiệm cần từ 2 đến 4 đáp án và 1 giải thích');
        }
        lesson.questions.add(Question(
            id: id,
            type: QType.choice,
            emoji: p[1],
            text: p[2],
            options: p.sublist(3, p.length - 1),
            explain: p.last));
      case 'T':
        need(5);
        if (p[3] != 'D' && p[3] != 'S') fail('đáp án phải là D hoặc S');
        lesson.questions.add(Question(
            id: id,
            type: QType.trueFalse,
            emoji: p[1],
            text: p[2],
            truth: p[3] == 'D',
            explain: p[4]));
      case 'G':
        need(4);
        final pairs = p[3].split(';').map((s) {
          final at = s.indexOf('=');
          if (at < 0) fail('cặp ghép phải có dấu =');
          return MapEntry(s.substring(0, at).trim(), s.substring(at + 1).trim());
        }).toList();
        lesson.questions.add(Question(
            id: id,
            type: QType.matching,
            emoji: p[1],
            text: p[2],
            pairs: pairs,
            explain: pairs.map((e) => '${e.key} → ${e.value}').join('; ')));
      case 'O':
        need(5);
        lesson.questions.add(Question(
            id: id,
            type: QType.ordering,
            emoji: p[1],
            text: p[2],
            options: p[3].split('>').map((s) => s.trim()).toList(),
            explain: p[4]));
      default:
        fail('loại câu hỏi "${p[0]}" không hợp lệ');
    }
  }
  return Course(subject, grade, topics, lessons);
}

/// Một câu hỏi đang được làm: thứ tự hiển thị đã trộn và câu trả lời.
class QuizItem {
  final Question q;

  /// Thứ tự hiển thị (chỉ số gốc) của lựa chọn / cột phải / các bước.
  late final List<int> shuffled;

  int? choice;
  bool? truth;
  final Map<int, int> matches = {}; // chỉ số cột trái -> chỉ số cột phải
  final List<int> sequence = [];

  QuizItem(this.q, [Random? random]) {
    final n = q.type == QType.matching ? q.pairs.length : q.options.length;
    shuffled = List.generate(n, (i) => i)..shuffle(random ?? Random());
    // Không để câu sắp xếp / nối cặp xuất hiện sẵn đúng thứ tự.
    final sorted = List.generate(n, (i) => i).join(',');
    if ((q.type == QType.ordering || q.type == QType.matching) &&
        n > 1 &&
        shuffled.join(',') == sorted) {
      shuffled.add(shuffled.removeAt(0));
    }
  }

  bool get answered => switch (q.type) {
        QType.choice => choice != null,
        QType.trueFalse => truth != null,
        QType.matching => matches.length == q.pairs.length,
        QType.ordering => sequence.length == q.options.length,
      };

  bool get correct {
    if (!answered) return false;
    return switch (q.type) {
      QType.choice => choice == 0,
      QType.trueFalse => truth == q.truth,
      QType.matching => matches.entries.every((e) => e.key == e.value),
      QType.ordering =>
        List.generate(sequence.length, (i) => sequence[i] == i).every((x) => x),
    };
  }

  String get correctAnswer => switch (q.type) {
        QType.choice => q.options[0],
        QType.trueFalse => q.truth ? 'Đúng' : 'Sai',
        QType.matching =>
          q.pairs.map((e) => '${e.key} → ${e.value}').join('\n'),
        QType.ordering => [
            for (var i = 0; i < q.options.length; i++)
              '${i + 1}. ${q.options[i]}'
          ].join('\n'),
      };
}

enum ExamKind {
  mid1('Giữa học kì 1', 1, true),
  end1('Cuối học kì 1', 1, false),
  mid2('Giữa học kì 2', 2, true),
  end2('Cuối học kì 2', 2, false);

  final String label;
  final int semester;
  final bool isMid;
  const ExamKind(this.label, this.semester, this.isMid);

  int get questionCount => isMid ? 15 : 20;
  int get minutes => isMid ? 20 : 25;

  List<Lesson> lessons(Course c) {
    final all = c.semester(semester);
    return isMid ? all.sublist(0, (all.length + 1) ~/ 2) : all;
  }

  /// Số câu thực tế của đề (ít hơn chuẩn nếu ngân hàng chưa đủ câu).
  int countFor(Course c) {
    final available =
        lessons(c).fold<int>(0, (sum, l) => sum + l.questions.length);
    return available < questionCount ? available : questionCount;
  }

  /// Chọn ngẫu nhiên, chia đều qua các bài.
  List<QuizItem> build(Course c, [Random? random]) {
    final r = random ?? Random();
    final pools = lessons(c)
        .map((l) => List<Question>.of(l.questions)..shuffle(r))
        .toList()
      ..shuffle(r);
    final picked = <Question>[];
    while (picked.length < questionCount && pools.any((p) => p.isNotEmpty)) {
      for (final p in pools) {
        if (p.isNotEmpty && picked.length < questionCount) {
          picked.add(p.removeLast());
        }
      }
    }
    picked.shuffle(r);
    return picked.map((q) => QuizItem(q, r)).toList();
  }
}

int starsFor(int correct, int total) {
  if (total == 0) return 0;
  final ratio = correct / total;
  if (ratio >= 0.9) return 3;
  if (ratio >= 0.7) return 2;
  if (ratio >= 0.5) return 1;
  return 0;
}
