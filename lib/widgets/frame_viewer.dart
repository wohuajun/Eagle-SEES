import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// 矩形框的四条边，用于“选边 + 方向微调”标定。
enum FrameEdge { top, bottom, left, right }

/// 按选中边平移矩形的一条边（单位：整帧像素），
/// 限制在画面内并保持至少 1px 的宽高。
Rect nudgeRectEdge({
  required Rect rect,
  required FrameEdge edge,
  required double dx,
  required double dy,
  required int frameWidth,
  required int frameHeight,
}) {
  var l = rect.left;
  var t = rect.top;
  var r = rect.right;
  var b = rect.bottom;
  switch (edge) {
    case FrameEdge.top:
      t = (t + dy).clamp(0.0, b - 1);
      break;
    case FrameEdge.bottom:
      b = (b + dy).clamp(t + 1, frameHeight.toDouble());
      break;
    case FrameEdge.left:
      l = (l + dx).clamp(0.0, r - 1);
      break;
    case FrameEdge.right:
      r = (r + dx).clamp(l + 1, frameWidth.toDouble());
      break;
  }
  return Rect.fromLTRB(l, t, r, b);
}

/// 画面查看器：显示 RTSP 实时预览纹理或冻结的单帧画面，
/// 并支持拖拽四角/整体调整矩形框。
/// 矩形使用整帧像素坐标，与 dk_x1..dk_y2 / stillLeftX..stillRightY 对应。
class FrameViewer extends StatelessWidget {
  /// 冻结的单帧画面（截帧）。与 [textureId] 二选一，优先显示 [image]。
  final ui.Image? image;

  /// RTSP 实时预览的 Flutter 纹理 ID（来自 media_kit_video 的 VideoController）。
  final int? textureId;
  final Rect? rect;
  final int frameWidth;
  final int frameHeight;
  final Color color;
  final String label;
  final bool enabled;

  /// 右上角状态角标，例如“● 实时”或“已冻结”。
  final String? statusLabel;

  /// 高亮显示矩形的一条边（配合“选边 + 方向微调”使用）。
  final FrameEdge? highlightEdge;
  final ValueChanged<Rect>? onRectChanged;

  /// 趋势检测距离线（整帧 Y 坐标）：绿色水平线代表趋势检测的最远距离。
  final int? trendLineY;
  final String? trendLineLabel;
  final ValueChanged<int>? onTrendLineChanged;
  final VoidCallback? onTrendLineChangeEnd;

  const FrameViewer({
    super.key,
    required this.image,
    this.textureId,
    required this.rect,
    required this.frameWidth,
    required this.frameHeight,
    required this.color,
    required this.label,
    this.enabled = true,
    this.statusLabel,
    this.highlightEdge,
    this.onRectChanged,
    this.trendLineY,
    this.trendLineLabel,
    this.onTrendLineChanged,
    this.onTrendLineChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final live = image == null && textureId != null;
    final hasPicture = image != null || live;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : 400.0;
        final maxH = constraints.hasBoundedHeight ? constraints.maxHeight : 320.0;
        // 按“铺满”方式缩放：画面宽度撑满取景区域，避免左右出现黑边。
        final scale = math.max(maxW / frameWidth, maxH / frameHeight);
        final dispW = frameWidth * scale;
        final dispH = frameHeight * scale;
        final offX = (maxW - dispW) / 2;
        final offY = (maxH - dispH) / 2;

        return ClipRect(
          child: ColoredBox(
            color: Colors.black,
            child: SizedBox(
              width: maxW,
              height: maxH,
              child: Stack(
                children: [
                  Positioned(
                    left: offX,
                    top: offY,
                    width: dispW,
                    height: dispH,
                    child: image != null
                        ? RawImage(image: image, fit: BoxFit.fill)
                        : live
                            ? SizedBox.expand(
                                child: Texture(
                                  textureId: textureId!,
                                  filterQuality: FilterQuality.low,
                                ),
                              )
                            : const Center(
                                // 推流缓冲中：只显示转动的缓冲图标，不显示文字提示。
                                child: SizedBox(
                                  key: ValueKey('feed-buffering'),
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white70,
                                    backgroundColor: Colors.white24,
                                  ),
                                ),
                              ),
                  ),
                  if (rect != null && hasPicture)
                    _RectOverlay(
                      rect: rect!,
                      scale: scale,
                      offX: offX,
                      offY: offY,
                      frameWidth: frameWidth.toDouble(),
                      frameHeight: frameHeight.toDouble(),
                      color: color,
                      label: label,
                      enabled: enabled,
                      highlightEdge: highlightEdge,
                      onRectChanged: onRectChanged,
                    ),
                  if (trendLineY != null)
                    _TrendLineOverlay(
                      y: trendLineY!.toDouble(),
                      scale: scale,
                      offY: offY,
                      frameHeight: frameHeight.toDouble(),
                      label: trendLineLabel ?? '',
                      enabled: enabled && onTrendLineChanged != null,
                      onChanged: onTrendLineChanged,
                      onChangeEnd: onTrendLineChangeEnd,
                    ),
                  if (statusLabel != null && hasPicture)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0x8C120F1A),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0x1FFFFFFF)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: live
                                    ? const Color(0xFFFF453A)
                                    : const Color(0xFFFFD60A),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              statusLabel!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TrendLineOverlay extends StatelessWidget {
  final double y;
  final double scale;
  final double offY;
  final double frameHeight;
  final String label;
  final bool enabled;
  final ValueChanged<int>? onChanged;
  final VoidCallback? onChangeEnd;

  const _TrendLineOverlay({
    required this.y,
    required this.scale,
    required this.offY,
    required this.frameHeight,
    required this.label,
    required this.enabled,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    const band = 44.0;
    const half = band / 2;
    final lineTop = offY + y * scale;
    // 距离线靠近画面顶部时，标签放在线下方，避免与左上角“实时”角标重叠
    final labelBelow = lineTop < 70;
    return Positioned(
      left: 0,
      right: 0,
      top: lineTop - half,
      height: band,
      child: GestureDetector(
        key: const ValueKey('trend-line'),
        behavior: HitTestBehavior.translucent,
        onVerticalDragUpdate: enabled
            ? (d) {
                final next = (y + d.delta.dy / scale)
                    .round()
                    .clamp(0, frameHeight.round());
                if (next != y.round()) onChanged?.call(next);
              }
            : null,
        onVerticalDragEnd: enabled ? (_) => onChangeEnd?.call() : null,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: half - 1,
              height: 2,
              child: IgnorePointer(
                child: Container(color: const Color(0xFF30D158)),
              ),
            ),
            if (label.isNotEmpty)
              Positioned(
                left: 10,
                top: labelBelow ? half + 5 : 2,
                child: IgnorePointer(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF30D158),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      label,
                      key: const ValueKey('trend-line-label'),
                      style: const TextStyle(
                        color: Color(0xFF04240F),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RectOverlay extends StatelessWidget {
  final Rect rect;
  final double scale;
  final double offX;
  final double offY;
  final double frameWidth;
  final double frameHeight;
  final Color color;
  final String label;
  final bool enabled;
  final FrameEdge? highlightEdge;
  final ValueChanged<Rect>? onRectChanged;

  const _RectOverlay({
    required this.rect,
    required this.scale,
    required this.offX,
    required this.offY,
    required this.frameWidth,
    required this.frameHeight,
    required this.color,
    required this.label,
    required this.enabled,
    required this.highlightEdge,
    required this.onRectChanged,
  });

  void _updateCorner(int index, Offset delta) {
    if (!enabled || onRectChanged == null) return;
    final dx = delta.dx / scale;
    final dy = delta.dy / scale;
    var l = rect.left;
    var t = rect.top;
    var r = rect.right;
    var b = rect.bottom;
    if (index == 0 || index == 2) l = (l + dx).clamp(0.0, r - 1);
    if (index == 0 || index == 1) t = (t + dy).clamp(0.0, b - 1);
    if (index == 1 || index == 3) r = (r + dx).clamp(l + 1, frameWidth);
    if (index == 2 || index == 3) b = (b + dy).clamp(t + 1, frameHeight);
    onRectChanged!(Rect.fromLTRB(l, t, r, b));
  }

  void _move(Offset delta) {
    if (!enabled || onRectChanged == null) return;
    final w = rect.width;
    final h = rect.height;
    final left = (rect.left + delta.dx / scale).clamp(0.0, frameWidth - w);
    final top = (rect.top + delta.dy / scale).clamp(0.0, frameHeight - h);
    onRectChanged!(Rect.fromLTWH(left, top, w, h));
  }

  @override
  Widget build(BuildContext context) {
    final left = offX + rect.left * scale;
    final top = offY + rect.top * scale;
    final width = rect.width * scale;
    final height = rect.height * scale;
    const handle = 22.0;

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: width,
          height: height,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: enabled ? (d) => _move(d.delta) : null,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 2),
                color: color.withValues(alpha: 0.12),
              ),
              alignment: Alignment.topLeft,
              child: Container(
                color: color,
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                child: Text(
                  '$label  ${rect.left.round()},${rect.top.round()} - ${rect.right.round()},${rect.bottom.round()}',
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ),
          ),
        ),
        if (highlightEdge != null)
          Positioned(
            left: switch (highlightEdge!) {
              FrameEdge.left => left - 2,
              FrameEdge.right => left + width - 2,
              _ => left,
            },
            top: switch (highlightEdge!) {
              FrameEdge.top => top - 2,
              FrameEdge.bottom => top + height - 2,
              _ => top,
            },
            width: (highlightEdge == FrameEdge.left ||
                    highlightEdge == FrameEdge.right)
                ? 4
                : width,
            height: (highlightEdge == FrameEdge.top ||
                    highlightEdge == FrameEdge.bottom)
                ? 4
                : height,
            child: IgnorePointer(
              child: Container(color: Colors.yellowAccent),
            ),
          ),
        if (enabled)
          for (int i = 0; i < 4; i++)
            Positioned(
              left: left + (i == 0 || i == 2 ? 0 : width) - handle / 2,
              top: top + (i == 0 || i == 1 ? 0 : height) - handle / 2,
              width: handle,
              height: handle,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) => _updateCorner(i, d.delta),
                child: Center(
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
