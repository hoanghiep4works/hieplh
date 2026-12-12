import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';
import 'grade.dart';

class HomeScreen extends StatelessWidget {
  final AppStore store;
  const HomeScreen({super.key, required this.store});

  Future<void> _editName(BuildContext context) async {
    var value = store.name;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tên của em là gì?'),
        content: TextFormField(
          initialValue: value,
          maxLength: 20,
          autofocus: true,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Thôi')),
          FilledButton(
              onPressed: () => Navigator.pop(context, value.trim()),
              child: const Text('Lưu')),
        ],
      ),
    );
    if (result != null) store.name = result;
  }

  @override
  Widget build(BuildContext context) {
    const styles = {
      3: ('🐣', Color(0xFF2E9E4F)),
      4: ('🐯', Color(0xFFF76B15)),
      5: ('🚀', Color(0xFF8E4EC6)),
    };
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Vui Học Nhí',
              style: TextStyle(fontWeight: FontWeight.w900)),
          actions: [
            IconButton(
              tooltip: 'Âm thanh',
              icon: Icon(store.sound ? Icons.volume_up : Icons.volume_off),
              onPressed: () => store.sound = !store.sound,
            ),
            IconButton(
              tooltip: 'Tên của em',
              icon: const Icon(Icons.face_rounded),
              onPressed: () => _editName(context),
            ),
          ],
        ),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Mascot(store.name.isEmpty
              ? 'Chào em! Mình là Bít. Em học lớp mấy?'
              : 'Chào ${store.name}! Hôm nay mình cùng ôn bài nhé.'),
          const SizedBox(height: 16),
          SegmentedButton<Subject>(
            segments: [
              for (final s in Subject.values)
                ButtonSegment(
                  value: s,
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text('${s.icon} ${s.label}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
            selected: {store.subject},
            showSelectedIcon: false,
            onSelectionChanged: (v) => store.subject = v.first,
          ),
          const SizedBox(height: 16),
          for (final g in grades)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Material(
                color: styles[g]!.$2,
                borderRadius: BorderRadius.circular(24),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => GradeScreen(
                              store: store,
                              subject: store.subject,
                              grade: g))),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Row(children: [
                      Text(styles[g]!.$1, style: const TextStyle(fontSize: 52)),
                      const SizedBox(width: 20),
                      Text('Lớp $g',
                          style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                      const Spacer(),
                      const Icon(Icons.play_circle_fill,
                          color: Colors.white, size: 40),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
