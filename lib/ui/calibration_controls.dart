import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/frame_viewer.dart';
import 'theme.dart';

/// 标定“选边”按钮：用于手动标定页与区域页，选中态高亮。
class CalibrationEdgeChip extends StatelessWidget {
  final FrameEdge edge;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  /// 生成组件 key 的前缀（如 `edge` → `edge-top`，`still-edge` → `still-edge-top`）。
  final String keyPrefix;
  final double height;

  const CalibrationEdgeChip({
    super.key,
    required this.edge,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.keyPrefix = 'edge',
    this.height = 34,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: ValueKey('$keyPrefix-${edge.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.blue : AppColors.fieldBg,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x330A84FF),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : (enabled ? AppColors.ink : AppColors.ink3),
                ),
              ),
            ),
          ),
        ),
      );
}

/// 单个方向的微调按钮：单击移动 1px，长按连续移动。
class CalibrationNudgeButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final double width;
  final double height;
  final double iconSize;
  final VoidCallback onStep;

  const CalibrationNudgeButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.width,
    required this.height,
    this.iconSize = 22,
    required this.onStep,
  });

  @override
  State<CalibrationNudgeButton> createState() => _CalibrationNudgeButtonState();
}

class _CalibrationNudgeButtonState extends State<CalibrationNudgeButton> {
  Timer? _timer;

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _start() {
    _stop();
    widget.onStep();
    _timer = Timer.periodic(const Duration(milliseconds: 70), (_) {
      if (!mounted || !widget.enabled) {
        _stop();
        return;
      }
      widget.onStep();
    });
  }

  @override
  void didUpdateWidget(covariant CalibrationNudgeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _stop();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? widget.onStep : null,
          onLongPressStart: enabled ? (_) => _start() : null,
          onLongPressEnd: enabled ? (_) => _stop() : null,
          onLongPressCancel: enabled ? _stop : null,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: enabled ? 1 : 0.42,
            child: Container(
              width: widget.width,
              height: widget.height,
              decoration: BoxDecoration(
                color: AppColors.fieldBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x0D3C3C43)),
              ),
              child: Icon(
                widget.icon,
                size: widget.iconSize,
                color: enabled ? AppColors.ink : AppColors.ink3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
