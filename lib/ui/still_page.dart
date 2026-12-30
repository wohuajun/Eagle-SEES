import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/frame_viewer.dart';
import 'calibration_controls.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'responsive.dart';
import 'theme.dart';

class StillPage extends StatefulWidget {
  final AppState state;

  const StillPage({super.key, required this.state});

  @override
  State<StillPage> createState() => _StillPageState();
}

class _StillPageState extends State<StillPage> {
  static const Rect _defaultRect = Rect.fromLTRB(270, 150, 370, 250);

  /// 区域页“人形静态检测 / 趋势检测”两行使用更小的标题。
  static const TextStyle _switchTitleStyle = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.3,
  );

  /// 当前选中的标定边，初始为上边 y1。
  FrameEdge _edge = FrameEdge.top;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final enabled = state.isConnected && !state.busy;
    final rect = state.stillRect ?? _defaultRect;
    final frozen = state.hasFrozenFrame;
    final hasPicture = frozen || state.hasLiveTexture;
    final stillOn = state.sysConfig['stillOn'] == '1';
    final trendOn = state.sysConfig['trendOn'] == '1';
    final trendDist = (int.tryParse(state.dlConfig['trendDist'] ?? '') ?? 50)
        .clamp(10, 200);
    final horizontal = _edge == FrameEdge.left || _edge == FrameEdge.right;

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = AppLayout.resolve(context, constraints);
        final compact = layout.compact;
        return ListView(
          padding: EdgeInsets.only(bottom: layout.bottomInset),
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: layout.hPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    compact: compact,
                    eyebrow: l.t('still.eyebrow'),
                    title: l.t('still.title'),
                    subtitle: l.t('still.sub'),
                  ),
                  FriendlyErrorBanner(state: state),
                ],
              ),
            ),
            // 取景画面宽度撑满手机屏幕宽度
            LiveFeedCard(
              state: state,
              rect: rect,
              color: AppColors.orange,
              label: l.t('still.tag'),
              enabled: enabled && hasPicture,
              highlightEdge: _edge,
              onRectChanged: state.setLocalStillRect,
              trendLineY: trendDist,
              trendLineLabel: '${l.t('still.trendDistTag')} $trendDist',
              onTrendLineChanged: enabled
                  ? (v) => state.setLocalTrendDist(v.clamp(10, 200))
                  : null,
              onTrendLineChangeEnd: enabled
                  ? () {
                      final v =
                          (int.tryParse(state.dlConfig['trendDist'] ?? '') ??
                                  50)
                              .clamp(10, 200);
                      state.setConfig('trendDist', '$v');
                    }
                  : null,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: layout.hPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: compact ? 4 : layout.gap),
                  if (compact)
                    _buildCompactControls(l, rect, enabled, horizontal)
                  else
                    _buildWideControls(l, rect, enabled, horizontal),
                  if (!compact) SectionLabel(l.t('still.switches'), compact: compact),
                  GroupCard(
                    child: Column(
                      children: [
                        Padding(
                          padding:
                              EdgeInsets.symmetric(vertical: compact ? 2 : 10),
                          child: Row(
                            children: [
                              const RowIcon(
                                icon: Icons.show_chart_rounded,
                                color: 'green',
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l.t('still.trendDist'),
                                  style: AppText.rowTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _StepBtn(
                                key: const ValueKey('still-trendDist-minus'),
                                icon: Icons.remove_rounded,
                                onTap: enabled
                                    ? () => state.setConfig(
                                          'trendDist',
                                          '${(trendDist - 1).clamp(10, 200)}',
                                        )
                                    : null,
                              ),
                              SizedBox(
                                width: 38,
                                child: Text(
                                  '$trendDist',
                                  key: const ValueKey('still-trendDist-value'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ),
                              _StepBtn(
                                key: const ValueKey('still-trendDist-plus'),
                                icon: Icons.add_rounded,
                                onTap: enabled
                                    ? () => state.setConfig(
                                          'trendDist',
                                          '${(trendDist + 1).clamp(10, 200)}',
                                        )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        const Hairline(indent: 46),
                        IosSwitchRow(
                          key: const ValueKey('still-switch-stillOn'),
                          icon: Icons.person_outline_rounded,
                          iconColor: 'purple',
                          title: l.t('still.dwell'),
                          value: stillOn,
                          dense: compact,
                          titleStyle: _switchTitleStyle,
                          verticalPadding: compact ? 4 : 10,
                          onChanged: enabled
                              ? (v) => state.setConfig('still_on', v ? '1' : '0')
                              : null,
                        ),
                        const Hairline(indent: 46),
                        IosSwitchRow(
                          key: const ValueKey('still-switch-trendOn'),
                          icon: Icons.show_chart_rounded,
                          iconColor: 'blue',
                          title: l.t('still.trend'),
                          value: trendOn,
                          dense: compact,
                          titleStyle: _switchTitleStyle,
                          verticalPadding: compact ? 4 : 10,
                          onChanged: enabled
                              ? (v) => state.setConfig('trend_on', v ? '1' : '0')
                              : null,
                        ),
                      ],
                    ),
                  ),
                  if (stillOn && !trendOn) ...[
                    const SizedBox(height: 10),
                    NoticeBanner(
                      tone: NoticeBannerTone.warning,
                      text: l.t('still.warn'),
                      trailing: GestureDetector(
                        key: const ValueKey('still-enable-trend'),
                        behavior: HitTestBehavior.opaque,
                        onTap: enabled
                            ? () => state.setConfig('trend_on', '1')
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 2, vertical: 2),
                          child: Text(
                            l.t('still.enableTrend'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.blue,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: compact ? 4 : layout.gap),
                  PrimaryButton(
                    key: const ValueKey('still-save'),
                    icon: Icons.save_outlined,
                    label: l.t('still.save'),
                    height: compact ? 46 : 52,
                    onPressed: enabled ? () => _save(context, rect) : null,
                  ),
                  const SizedBox(height: 2),
                  Center(
                    child: TextButton.icon(
                      key: const ValueKey('still-reload'),
                      onPressed: enabled ? () => _reload(context) : null,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        minimumSize: const Size(0, 32),
                      ),
                      icon: const Icon(Icons.refresh_rounded,
                          size: 16, color: AppColors.blue),
                      label: Text(
                        l.t('monitor.reload'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.blue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// 小屏紧凑布局：选边 + 坐标 + 方向微调（单行），保证保存按钮一屏可见。
  Widget _buildCompactControls(
    AppLocale l,
    Rect rect,
    bool enabled,
    bool horizontal,
  ) {
    return GroupCard(
      key: const ValueKey('still-controls'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _chip(l, FrameEdge.top, 'y1', enabled, 32)),
              const SizedBox(width: 4),
              Expanded(child: _chip(l, FrameEdge.bottom, 'y2', enabled, 32)),
              const SizedBox(width: 4),
              Expanded(child: _chip(l, FrameEdge.left, 'x1', enabled, 32)),
              const SizedBox(width: 4),
              Expanded(child: _chip(l, FrameEdge.right, 'x2', enabled, 32)),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: _field(
                  'still-x1',
                  'L',
                  state.dlConfig['stillLeftX'] ?? '${rect.left.round()}',
                  0,
                  enabled,
                  true,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _field(
                  'still-y1',
                  'T',
                  state.dlConfig['stillLeftY'] ?? '${rect.top.round()}',
                  1,
                  enabled,
                  true,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _field(
                  'still-x2',
                  'R',
                  state.dlConfig['stillRightX'] ?? '${rect.right.round()}',
                  2,
                  enabled,
                  true,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _field(
                  'still-y2',
                  'B',
                  state.dlConfig['stillRightY'] ?? '${rect.bottom.round()}',
                  3,
                  enabled,
                  true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-up'),
                icon: Icons.keyboard_arrow_up_rounded,
                tooltip: l.t('sill.moveUp'),
                enabled: enabled && !horizontal,
                width: 40,
                height: 34,
                iconSize: 24,
                onStep: () => _nudge(dy: -1),
              ),
              const SizedBox(width: 4),
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-down'),
                icon: Icons.keyboard_arrow_down_rounded,
                tooltip: l.t('sill.moveDown'),
                enabled: enabled && !horizontal,
                width: 40,
                height: 34,
                iconSize: 24,
                onStep: () => _nudge(dy: 1),
              ),
              const SizedBox(width: 4),
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-left'),
                icon: Icons.keyboard_arrow_left_rounded,
                tooltip: l.t('sill.moveLeft'),
                enabled: enabled && horizontal,
                width: 40,
                height: 34,
                iconSize: 24,
                onStep: () => _nudge(dx: -1),
              ),
              const SizedBox(width: 4),
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-right'),
                icon: Icons.keyboard_arrow_right_rounded,
                tooltip: l.t('sill.moveRight'),
                enabled: enabled && horizontal,
                width: 40,
                height: 34,
                iconSize: 24,
                onStep: () => _nudge(dx: 1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.t(_hintKey(_edge)),
                  key: const ValueKey('still-edge-hint'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.ink3,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 平板/大屏布局：与手动标定页一致的十字方向键 + 2×2 坐标。
  Widget _buildWideControls(
    AppLocale l,
    Rect rect,
    bool enabled,
    bool horizontal,
  ) {
    return GroupCard(
      key: const ValueKey('still-controls'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.t('still.edgeTitle'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l.t('still.edgeHint'),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.ink3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _chip(l, FrameEdge.top, 'y1', enabled, 40)),
              const SizedBox(width: 6),
              Expanded(child: _chip(l, FrameEdge.bottom, 'y2', enabled, 40)),
              const SizedBox(width: 6),
              Expanded(child: _chip(l, FrameEdge.left, 'x1', enabled, 40)),
              const SizedBox(width: 6),
              Expanded(child: _chip(l, FrameEdge.right, 'x2', enabled, 40)),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final dpad = _buildDpad(l, enabled, horizontal);
              final coords = Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          'still-x1',
                          'L',
                          state.dlConfig['stillLeftX'] ??
                              '${rect.left.round()}',
                          0,
                          enabled,
                          false,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _field(
                          'still-y1',
                          'T',
                          state.dlConfig['stillLeftY'] ??
                              '${rect.top.round()}',
                          1,
                          enabled,
                          false,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          'still-x2',
                          'R',
                          state.dlConfig['stillRightX'] ??
                              '${rect.right.round()}',
                          2,
                          enabled,
                          false,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _field(
                          'still-y2',
                          'B',
                          state.dlConfig['stillRightY'] ??
                              '${rect.bottom.round()}',
                          3,
                          enabled,
                          false,
                        ),
                      ),
                    ],
                  ),
                ],
              );
              if (constraints.maxWidth < 292) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: dpad),
                    const SizedBox(height: 12),
                    coords,
                  ],
                );
              }
              return Row(
                children: [
                  dpad,
                  const SizedBox(width: 12),
                  Expanded(child: coords),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            l.t(_hintKey(_edge)),
            key: const ValueKey('still-edge-hint'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.ink3,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(AppLocale l, FrameEdge edge, String suffix, bool enabled, double height) =>
      CalibrationEdgeChip(
        edge: edge,
        label: '${l.t('edge.${edge.name}')} $suffix',
        selected: _edge == edge,
        enabled: enabled,
        keyPrefix: 'still-edge',
        height: height,
        onTap: () => setState(() => _edge = edge),
      );

  Widget _buildDpad(AppLocale l, bool enabled, bool horizontal) {
    const w = 48.0;
    const h = 46.0;
    const step = 7.0;
    Widget slot(Widget? child) => SizedBox(width: w, height: h, child: child);
    Widget gap() => const SizedBox(width: step);
    Widget vgap() => const SizedBox(height: step);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            slot(null),
            gap(),
            slot(
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-up'),
                icon: Icons.keyboard_arrow_up_rounded,
                tooltip: l.t('sill.moveUp'),
                enabled: enabled && !horizontal,
                width: w,
                height: h,
                iconSize: 26,
                onStep: () => _nudge(dy: -1),
              ),
            ),
            gap(),
            slot(null),
          ],
        ),
        vgap(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            slot(
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-left'),
                icon: Icons.keyboard_arrow_left_rounded,
                tooltip: l.t('sill.moveLeft'),
                enabled: enabled && horizontal,
                width: w,
                height: h,
                iconSize: 26,
                onStep: () => _nudge(dx: -1),
              ),
            ),
            gap(),
            slot(
              const Center(
                child: Text(
                  '1 px',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink3,
                  ),
                ),
              ),
            ),
            gap(),
            slot(
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-right'),
                icon: Icons.keyboard_arrow_right_rounded,
                tooltip: l.t('sill.moveRight'),
                enabled: enabled && horizontal,
                width: w,
                height: h,
                iconSize: 26,
                onStep: () => _nudge(dx: 1),
              ),
            ),
          ],
        ),
        vgap(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            slot(null),
            gap(),
            slot(
              CalibrationNudgeButton(
                key: const ValueKey('still-nudge-down'),
                icon: Icons.keyboard_arrow_down_rounded,
                tooltip: l.t('sill.moveDown'),
                enabled: enabled && !horizontal,
                width: w,
                height: h,
                iconSize: 26,
                onStep: () => _nudge(dy: 1),
              ),
            ),
            gap(),
            slot(null),
          ],
        ),
      ],
    );
  }

  static String _hintKey(FrameEdge edge) => switch (edge) {
        FrameEdge.top => 'still.hintTop',
        FrameEdge.bottom => 'still.hintBottom',
        FrameEdge.left => 'still.hintLeft',
        FrameEdge.right => 'still.hintRight',
      };

  void _nudge({int dx = 0, int dy = 0}) {
    final base = state.stillRect ?? _defaultRect;
    final next = nudgeRectEdge(
      rect: base,
      edge: _edge,
      dx: dx.toDouble(),
      dy: dy.toDouble(),
      frameWidth: state.frameWidth,
      frameHeight: state.frameHeight,
    );
    state.setLocalStillRect(next);
  }

  Widget _field(
    String key,
    String label,
    String value,
    int index,
    bool enabled,
    bool dense,
  ) =>
      NumberField(
        key: ValueKey(key),
        label: label,
        value: value,
        enabled: enabled,
        dense: dense,
        onChanged: (v) => _setCoord(index, v.toDouble()),
      );

  void _setCoord(int index, double value) {
    final r = state.stillRect ?? _defaultRect;
    final l = index == 0 ? value : r.left;
    final t = index == 1 ? value : r.top;
    final ri = index == 2 ? value : r.right;
    final b = index == 3 ? value : r.bottom;
    state.setLocalStillRect(Rect.fromLTRB(l, t, ri, b));
  }

  Future<void> _save(BuildContext context, Rect rect) async {
    final l = AppLocaleScope.of(context);
    final w = state.frameWidth;
    final h = state.frameHeight;
    final left = rect.left.round();
    final top = rect.top.round();
    final right = rect.right.round();
    final bottom = rect.bottom.round();
    if (left < 0 ||
        top < 0 ||
        right > w ||
        bottom > h ||
        right - left < 10 ||
        bottom - top < 10) {
      showAppToast(context, l.t('err.stillRule'));
      return;
    }
    final dist =
        (int.tryParse(state.dlConfig['trendDist'] ?? '') ?? 50).clamp(10, 200);
    await state.saveStill(state.stillRect ?? rect, trendDist: dist);
    if (!context.mounted) return;
    showAppToast(
      context,
      state.error == null
          ? l.t('toast.savedStill')
          : friendlyErrorText(l, state),
    );
  }

  Future<void> _reload(BuildContext context) async {
    final l = AppLocaleScope.of(context);
    try {
      await state.refreshConfigs();
      if (context.mounted) showAppToast(context, l.t('toast.reload'));
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, friendlyErrorText(l, state));
      }
    }
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepBtn({super.key, required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: enabled ? 1 : 0.4,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.fieldBg,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0x0D3C3C43)),
          ),
          child: Icon(
            icon,
            size: 16,
            color: enabled ? AppColors.ink : AppColors.ink3,
          ),
        ),
      ),
    );
  }
}
