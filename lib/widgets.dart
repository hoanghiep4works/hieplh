import 'package:flutter/material.dart';

import 'models.dart';

const correctColor = Color(0xFF2E9E4F);
const wrongColor = Color(0xFFE5484D);
const pairColors = [
  Color(0xFF2D7FF9),
  Color(0xFFF76B15),
  Color(0xFF8E4EC6),
  Color(0xFF12A594),
  Color(0xFFD6409F),
];

/// Linh vật Bít kèm bong bóng lời nói.
class Mascot extends StatelessWidget {
  final String message;
  final String face;
  const Mascot(this.message, {super.key, this.face = '🤖'});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(face, style: const TextStyle(fontSize: 44)),
      const SizedBox(width: 10),
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Text(message,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    ]);
  }
}

class Stars extends StatelessWidget {
  final int count;
  final double size;
  const Stars(this.count, {super.key, this.size = 22});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(i < count ? Icons.star_rounded : Icons.star_border_rounded,
                color: const Color(0xFFFFB224), size: size),
        ],
      );
}

/// Nút đáp án to, dễ chạm.
class BigTile extends StatelessWidget {
  final String text;
  final Color color;
  final bool selected;
  final Widget? leading;
  final VoidCallback? onTap;

  const BigTile(
    this.text, {
    super.key,
    this.color = const Color(0xFF2D7FF9),
    this.selected = false,
    this.leading,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: selected ? color.withValues(alpha: 0.16) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: selected ? color : const Color(0xFFD5DEEC),
              width: selected ? 3 : 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
              Expanded(
                  child: Text(text,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Hiển thị một câu hỏi và nhận câu trả lời. [revealed] = hiện đúng/sai.
class QuestionView extends StatefulWidget {
  final QuizItem item;
  final bool revealed;
  final VoidCallback onChanged;

  const QuestionView({
    super.key,
    required this.item,
    required this.onChanged,
    this.revealed = false,
  });

  @override
  State<QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<QuestionView> {
  int? _left; // ô cột trái đang chọn khi nối cặp

  QuizItem get item => widget.item;
  Question get q => item.q;

  void _update(VoidCallback change) {
    if (widget.revealed) return;
    setState(change);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Text(q.emoji, style: const TextStyle(fontSize: 64))),
        const SizedBox(height: 8),
        Text(q.text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        ...switch (q.type) {
          QType.choice => _choice(),
          QType.trueFalse => [_trueFalse()],
          QType.matching => _matching(),
          QType.ordering => _ordering(),
        },
      ],
    );
  }

  List<Widget> _choice() => [
        for (var i = 0; i < item.shuffled.length; i++)
          () {
            final original = item.shuffled[i];
            var selected = item.choice == original;
            var color = const Color(0xFF2D7FF9);
            if (widget.revealed && original == 0) {
              selected = true;
              color = correctColor;
            } else if (widget.revealed && selected) {
              color = wrongColor;
            }
            return BigTile(
              q.options[original],
              selected: selected,
              color: color,
              leading: CircleAvatar(child: Text('ABCD'[i])),
              onTap: () => _update(() => item.choice = original),
            );
          }(),
      ];

  Widget _trueFalse() {
    Widget face(bool value, String emoji, String label, Color base) {
      var selected = item.truth == value;
      var color = base;
      if (widget.revealed && value == q.truth) {
        selected = true;
        color = correctColor;
      } else if (widget.revealed && selected) {
        color = wrongColor;
      }
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Material(
            color: selected ? color.withValues(alpha: 0.2) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: color, width: selected ? 4 : 2),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => _update(() => item.truth = value),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(children: [
                  Text(emoji, style: const TextStyle(fontSize: 56)),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    return Row(children: [
      face(true, '😊', 'Đúng', correctColor),
      face(false, '😢', 'Sai', wrongColor),
    ]);
  }

  List<Widget> _matching() {
    Color colorOf(int left) => pairColors[left % pairColors.length];

    int? leftOf(int right) {
      for (final e in item.matches.entries) {
        if (e.value == right) return e.key;
      }
      return null;
    }

    return [
      const Text('Chạm một ô bên trái, rồi chạm ô tương ứng bên phải',
          textAlign: TextAlign.center),
      const SizedBox(height: 6),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(children: [
            for (var i = 0; i < q.pairs.length; i++)
              BigTile(
                q.pairs[i].key,
                selected: _left == i || item.matches.containsKey(i),
                color: widget.revealed
                    ? (item.matches[i] == i ? correctColor : wrongColor)
                    : colorOf(i),
                onTap: () => _update(() {
                  item.matches.remove(i);
                  _left = i;
                }),
              ),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(children: [
            for (final r in item.shuffled)
              () {
                final left = leftOf(r);
                return BigTile(
                  q.pairs[r].value,
                  selected: left != null,
                  color: left == null
                      ? const Color(0xFF2D7FF9)
                      : widget.revealed
                          ? (left == r ? correctColor : wrongColor)
                          : colorOf(left),
                  onTap: () => _update(() {
                    final current = _left;
                    if (current == null) {
                      if (left != null) item.matches.remove(left);
                      return;
                    }
                    if (left != null) item.matches.remove(left);
                    item.matches[current] = r;
                    _left = null;
                  }),
                );
              }(),
          ]),
        ),
      ]),
    ];
  }

  List<Widget> _ordering() => [
        const Text('Chạm các bước theo thứ tự. Chạm lại để bỏ chọn.',
            textAlign: TextAlign.center),
        const SizedBox(height: 6),
        for (var i = 0; i < item.sequence.length; i++)
          BigTile(
            q.options[item.sequence[i]],
            selected: true,
            color: widget.revealed
                ? (item.sequence[i] == i ? correctColor : wrongColor)
                : const Color(0xFF2D7FF9),
            leading: CircleAvatar(child: Text('${i + 1}')),
            onTap: () => _update(() => item.sequence.removeAt(i)),
          ),
        if (item.sequence.length < q.options.length) const Divider(height: 24),
        for (final s in item.shuffled)
          if (!item.sequence.contains(s))
            BigTile(q.options[s],
                leading: const Icon(Icons.touch_app_rounded),
                onTap: () => _update(() => item.sequence.add(s))),
      ];
}
