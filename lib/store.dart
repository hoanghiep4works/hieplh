import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const grades = [3, 4, 5];

/// Câu hỏi và tiến độ học, lưu cục bộ trên máy.
class AppStore extends ChangeNotifier {
  static const _key = 'progress_v1';

  final SharedPreferences _prefs;
  final Map<int, Course> courses;
  Map<String, dynamic> _data = {};

  AppStore(this._prefs, this.courses) {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      try {
        _data = jsonDecode(raw) as Map<String, dynamic>;
      } on FormatException {
        _data = {};
      }
    }
  }

  static Future<AppStore> load() async {
    final courses = <int, Course>{};
    for (final g in grades) {
      courses[g] =
          parseCourse(g, await rootBundle.loadString('assets/data/lop$g.txt'));
    }
    return AppStore(await SharedPreferences.getInstance(), courses);
  }

  void _save() {
    _prefs.setString(_key, jsonEncode(_data));
    notifyListeners();
  }

  Map<String, dynamic> _map(String name) =>
      _data.putIfAbsent(name, () => <String, dynamic>{})
          as Map<String, dynamic>;

  String get name => _data['name'] as String? ?? '';
  set name(String v) {
    _data['name'] = v;
    _save();
  }

  bool get sound => _data['sound'] as bool? ?? true;
  set sound(bool v) {
    _data['sound'] = v;
    _save();
  }

  /// Tự đọc câu hỏi: mặc định bật cho lớp 3.
  bool autoRead(int grade) =>
      _map('autoRead')['$grade'] as bool? ?? grade == 3;
  void setAutoRead(int grade, bool v) {
    _map('autoRead')['$grade'] = v;
    _save();
  }

  /// Tỉ lệ đúng cao nhất (0-100) của một bài, null nếu chưa học.
  int? best(String lessonKey) => _map('best')[lessonKey] as int?;
  int stars(String lessonKey) => _map('stars')[lessonKey] as int? ?? 0;

  void recordLesson(String lessonKey, int correct, int total) {
    final percent = (correct * 100 / total).round();
    if (percent >= (best(lessonKey) ?? 0)) _map('best')[lessonKey] = percent;
    final s = starsFor(correct, total);
    if (s > stars(lessonKey)) _map('stars')[lessonKey] = s;
    _save();
  }

  Set<String> get _wrong =>
      ((_data['wrong'] as List?)?.cast<String>() ?? const <String>[]).toSet();

  List<Question> wrongQuestions(int grade) => _wrong
      .map((id) => courses[grade]!.find(id))
      .whereType<Question>()
      .toList();

  void markAnswer(String id, bool correct) {
    final w = _wrong;
    correct ? w.remove(id) : w.add(id);
    _data['wrong'] = w.toList();
    _save();
  }

  /// Điểm cao nhất thang 10, null nếu chưa thi.
  double? examBest(int grade, ExamKind kind) =>
      (_map('exams')['${grade}_${kind.name}'] as num?)?.toDouble();

  int examTimes(int grade, ExamKind kind) =>
      _map('examTimes')['${grade}_${kind.name}'] as int? ?? 0;

  void recordExam(int grade, ExamKind kind, double score) {
    final k = '${grade}_${kind.name}';
    if (score >= (examBest(grade, kind) ?? 0)) _map('exams')[k] = score;
    _map('examTimes')[k] = examTimes(grade, kind) + 1;
    _save();
  }

  void reset() {
    final keepName = name;
    _data = {'name': keepName};
    _save();
  }
}

/// Âm thanh và giọng đọc. Lỗi thiết bị không được làm hỏng bài làm.
class Media {
  static final _player = AudioPlayer();
  static final _tts = FlutterTts();
  static bool _ready = false;

  static Future<void> play(String name, bool enabled) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/$name.wav'));
    } catch (e) {
      debugPrint('Không phát được âm thanh: $e');
    }
  }

  /// Trả về false nếu máy chưa có giọng đọc tiếng Việt.
  static Future<bool> speak(String text) async {
    try {
      if (!_ready) {
        if (await _tts.isLanguageAvailable('vi-VN') != true) return false;
        await _tts.setLanguage('vi-VN');
        await _tts.setSpeechRate(0.45);
        _ready = true;
      }
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (e) {
      debugPrint('Không đọc được: $e');
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('Không dừng được giọng đọc: $e');
    }
  }
}
