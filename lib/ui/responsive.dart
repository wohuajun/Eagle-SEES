import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 手机屏幕自适应尺寸：按页面实际可用高度/宽度计算紧凑间距、取景画面高度与底部悬浮栏预留。
class AppLayout {
  /// 是否为紧凑手机布局（小屏/矮屏）。
  final bool compact;

  /// 页面左右内边距。
  final double hPadding;

  /// 带底部悬浮 TabBar 的页面滚动列表底部预留高度。
  final double bottomInset;

  /// 模块之间的纵向间距。
  final double gap;

  /// 取景卡宽度：始终撑满手机屏幕宽度（左右无边距）。
  final double feedWidth;

  /// 取景卡默认高度（按 4:3 画面比例占满宽度时的完整高度）。
  final double feedHeight;

  /// 4:3 完整取景卡高度（与 [feedHeight] 一致，保留供外部估算使用）。
  final double feedFullHeight;

  const AppLayout({
    required this.compact,
    required this.hPadding,
    required this.bottomInset,
    required this.gap,
    required this.feedWidth,
    required this.feedHeight,
    required this.feedFullHeight,
  });

  /// 根据页面布局约束计算（优先使用实际约束而不是 MediaQuery，避免分屏/特殊导航栏误差）。
  factory AppLayout.resolve(BuildContext context, BoxConstraints constraints) {
    final media = MediaQuery.of(context);
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : media.size.width;
    final height = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : media.size.height;
    final bottom = media.padding.bottom;
    final compact = math.min(width, media.size.height) < 520 && height < 960;
    final hPadding = width < 360 ? 14.0 : 18.0;
    // 取景画面宽度撑满屏幕宽度，高度按画面比例由 LiveFeedCard 计算。
    final feedWidth = math.max(0.0, width);
    final tabReserve = 74.0 + bottom + 14.0;
    final full = feedWidth * 3 / 4;
    return AppLayout(
      compact: compact,
      hPadding: hPadding,
      bottomInset: tabReserve,
      gap: compact ? 10.0 : 14.0,
      feedWidth: feedWidth,
      feedHeight: full,
      feedFullHeight: full,
    );
  }

  /// 无布局约束时的兜底计算（按屏幕尺寸估算）。
  factory AppLayout.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AppLayout.resolve(
      context,
      BoxConstraints(maxWidth: size.width, maxHeight: size.height),
    );
  }
}
