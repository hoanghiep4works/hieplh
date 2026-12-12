import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tin_hoc_nhi/main.dart';
import 'package:tin_hoc_nhi/models.dart';
import 'package:tin_hoc_nhi/store.dart';

Course load(Subject s, int g) => parseCourse(
    s, g, File('assets/data/${s.file}$g.txt').readAsStringSync());

void main() {
  test('Ngân hàng câu hỏi hợp lệ, đủ để tạo đề thi', () {
    for (final (s, g) in [
      for (final s in Subject.values)
        for (final g in grades) (s, g)
    ]) {
      final course = load(s, g);
      for (final lesson in course.lessons) {
        expect(lesson.questions, isNotEmpty, reason: lesson.key);
        expect(course.topics, contains(lesson.topic));
      }
      for (final kind in ExamKind.values) {
        final items = kind.build(course);
        expect(items.length, kind.countFor(course));
        expect(items.map((i) => i.q.id).toSet().length, items.length);
      }
    }
  });

  test('Chấm đúng câu sắp xếp và nối cặp', () {
    final all = load(Subject.tinHoc, 3).lessons.expand((l) => l.questions);
    final order = QuizItem(all.firstWhere((q) => q.type == QType.ordering));
    order.sequence.addAll(List.generate(order.q.options.length, (i) => i));
    expect(order.correct, isTrue);

    final match = QuizItem(all.firstWhere((q) => q.type == QType.matching));
    for (var i = 0; i < match.q.pairs.length; i++) {
      match.matches[i] = i;
    }
    expect(match.correct, isTrue);
  });

  testWidgets('Mở ứng dụng, chọn lớp 3', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(await SharedPreferences.getInstance(), {
      for (final s in Subject.values)
        s: {for (final g in grades) g: load(s, g)}
    });
    await tester.pumpWidget(TinHocNhiApp(store: store));
    await tester.tap(find.text('Lớp 3'));
    await tester.pumpAndSettle();
    expect(find.text('Tin học lớp 3'), findsOneWidget);
  });
}
