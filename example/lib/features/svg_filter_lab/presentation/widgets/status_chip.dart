import 'package:flutter/material.dart';

/// The qualitative outcome of a rendering test, shown as a coloured chip.
enum RenderStatus {
  ok('정상 렌더링', Color(0xFF2E7D32), Icons.check_circle),
  partial('일부 차이 있음', Color(0xFFF9A825), Icons.error_outline),
  unsupported('미지원 / 무시됨', Color(0xFFC62828), Icons.block),
  failed('파싱 실패', Color(0xFFB71C1C), Icons.dangerous),
  info('확인 필요', Color(0xFF1565C0), Icons.visibility);

  const RenderStatus(this.label, this.color, this.icon);

  final String label;
  final Color color;
  final IconData icon;
}

/// A compact status pill. Optionally overrides the default [RenderStatus.label]
/// with custom [text].
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.text});

  final RenderStatus status;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(status.icon, size: 14, color: status.color),
          const SizedBox(width: 4),
          Text(
            text ?? status.label,
            style: TextStyle(
              color: status.color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
