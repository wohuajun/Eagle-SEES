import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../widgets/frame_viewer.dart';
import 'calibration_controls.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'responsive.dart';
import 'theme.dart';

/// 手动标定页：进入后通知设备进入标定模式，可拖拽画面中的地坎框、
/// 选择四条边并用方向键/坐标输入微调，保存后返回地坎主页面。
class ManualCalibrationPage extends StatefulWidget {
  final AppState state;

  /// 进入页面时是否自动下发“手动标定”命令（测试可关闭）。
  final bool autoStart;

  const ManualCalibrationPage({
    super.key,
    required this.state,
    this.autoStart = true,
  });

  @override
  State<ManualCalibrationPage> createState() => _ManualCalibrationPageState();
}

class _ManualCalibrationPageState extends State<ManualCalibrationPage> {
  static const Rect _defaultRect = Rect.fromLTRB(215, 220, 425, 240);

  /// 当前选中的标定边，初始为上边 y1。
  FrameEdge _edge = FrameEdge.top;
  bool _entering = false;
  bool _exiting = false;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _enterManual());
    }
  }

  Future<void> _enterManual() async {
    if (_entering || state.manualMode) return;
    _entering = true;
    final l = AppLocaleScope.of(context);
    await state.startManualCalibration();
    _entering = false;
    if (!mounted) return;
    showAppToast(
      context,
      state.manualMode ? l.t('toast.manualOn') : friendlyErrorText(l, state),
    );
  }

  Future<void> _exit() async {
    if (_exiting) return;
    _exiting = true;
    final l = AppLocaleScope.of(context);
    if (state.manualMode) {
      await state.cancelCalibration();
    }
    if (!mounted) return;
    showAppToast(context, l.t('toast.manualExit'));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit();
      },
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => _buildPage(context),
      ),
    );
  }

  Widget _buildPage(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final enabled = state.isConnected && !state.busy;
    final rect = state.dikanRect ?? _defaultRect;
    final frozen = state.hasFrozenFrame;
    final hasPicture = frozen || state.hasLiveTexture;
    final canDrag = enabled && hasPicture;
    final horizontal = _edge == FrameEdge.left || _edge == FrameEdge.right;

    return Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final layout = AppLayout.resolve(context, constraints);
              final compact = layout.compact;
              return ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: layout.hPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DetailNav(
                      title: l.t('sill.manualTitle'),
                      onBack: _exit,
                    ),
                    if (state.manualMode)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: NoticeBanner(text: l.t('sill.manualBanner')),
                      ),
                    FriendlyErrorBanner(state: state),
                  ],
                ),
              ),
              // 取景画面宽度撑满手机屏幕宽度
              LiveFeedCard(
                state: state,
                rect: rect,
                color: AppColors.green,
                label: l.t('sill.tag'),
                enabled: canDrag,
                highlightEdge: _edge,
                onRectChanged: state.setLocalDikanRect,
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: layout.hPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              SizedBox(height: layout.gap),
              GroupCard(
                padding: EdgeInsets.all(compact ? 12 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.t('sill.edgeTitle'),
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
                            l.t('sill.edgeHint'),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.ink3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: compact ? 8 : 10),
                    Row(
                      children: [
                        Expanded(
                          child: CalibrationEdgeChip(
                            edge: FrameEdge.top,
                            label: '${l.t('edge.top')} y1',
                            selected: _edge == FrameEdge.top,
                            enabled: enabled,
                            onTap: () => setState(() => _edge = FrameEdge.top),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: CalibrationEdgeChip(
                            edge: FrameEdge.bottom,
                            label: '${l.t('edge.bottom')} y2',
                            selected: _edge == FrameEdge.bottom,
                            enabled: enabled,
                            onTap: () =>
                                setState(() => _edge = FrameEdge.bottom),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: CalibrationEdgeChip(
                            edge: FrameEdge.left,
                            label: '${l.t('edge.left')} x1',
                            selected: _edge == FrameEdge.left,
                            enabled: enabled,
                            onTap: () => setState(() => _edge = FrameEdge.left),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: CalibrationEdgeChip(
                            edge: FrameEdge.right,
                            label: '${l.t('edge.right')} x2',
                            selected: _edge == FrameEdge.right,
                            enabled: enabled,
                            onTap: () =>
                                setState(() => _edge = FrameEdge.right),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final dpad = _buildDpad(l, enabled, horizontal, compact);
                        final coords = Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: NumberField(
                                    key: const ValueKey('sill-x1'),
                                    label: 'x1',
                                    value: state.dlConfig['dk_x1'] ??
                                        '${rect.left.round()}',
                                    enabled: enabled,
                                    onChanged: (v) =>
                                        _setCoord(0, v.toDouble()),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: NumberField(
                                    key: const ValueKey('sill-y1'),
                                    label: 'y1',
                                    value: state.dlConfig['dk_y1'] ??
                                        '${rect.top.round()}',
                                    enabled: enabled,
                                    onChanged: (v) =>
                                        _setCoord(1, v.toDouble()),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: NumberField(
                                    key: const ValueKey('sill-x2'),
                                    label: 'x2',
                                    value: state.dlConfig['dk_x2'] ??
                                        '${rect.right.round()}',
                                    enabled: enabled,
                                    onChanged: (v) =>
                                        _setCoord(2, v.toDouble()),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: NumberField(
                                    key: const ValueKey('sill-y2'),
                                    label: 'y2',
                                    value: state.dlConfig['dk_y2'] ??
                                        '${rect.bottom.round()}',
                                    enabled: enabled,
                                    onChanged: (v) =>
                                        _setCoord(3, v.toDouble()),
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
                    SizedBox(height: compact ? 6 : 10),
                    Text(
                      l.t(_hintKey(_edge)),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.ink3,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: layout.gap),
              PrimaryButton(
                key: const ValueKey('sill-manual-save'),
                icon: Icons.save_outlined,
                label: l.t('sill.save'),
                height: compact ? 46 : 52,
                onPressed: enabled ? () => _save(context, rect) : null,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  l.t('sill.rule'),
                  textAlign: TextAlign.center,
                  style: AppText.rowSub,
                ),
              ),
                  ],
                ),
              ),
            ],
          );
            },
          ),
        ),
    );
  }

  Widget _buildDpad(
    AppLocale l,
    bool enabled,
    bool horizontal,
    bool compact,
  ) {
    final w = compact ? 38.0 : 44.0;
    final h = compact ? 36.0 : 42.0;
    final step = compact ? 4.0 : 6.0;
    Widget slot(Widget? child) => SizedBox(width: w, height: h, child: child);
    Widget gap() => SizedBox(width: step);
    Widget vgap() => SizedBox(height: step);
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
                key: const ValueKey('nudge-up'),
                icon: Icons.keyboard_arrow_up_rounded,
                tooltip: l.t('sill.moveUp'),
                enabled: enabled && !horizontal,
                width: w,
                height: h,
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
                key: const ValueKey('nudge-left'),
                icon: Icons.keyboard_arrow_left_rounded,
                tooltip: l.t('sill.moveLeft'),
                enabled: enabled && horizontal,
                width: w,
                height: h,
                onStep: () => _nudge(dx: -1),
              ),
            ),
            gap(),
            slot(
              Center(
                child: Text(
                  '1 px',
                  style: const TextStyle(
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
                key: const ValueKey('nudge-right'),
                icon: Icons.keyboard_arrow_right_rounded,
                tooltip: l.t('sill.moveRight'),
                enabled: enabled && horizontal,
                width: w,
                height: h,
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
                key: const ValueKey('nudge-down'),
                icon: Icons.keyboard_arrow_down_rounded,
                tooltip: l.t('sill.moveDown'),
                enabled: enabled && !horizontal,
                width: w,
                height: h,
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
        FrameEdge.top => 'sill.hintTop',
        FrameEdge.bottom => 'sill.hintBottom',
        FrameEdge.left => 'sill.hintLeft',
        FrameEdge.right => 'sill.hintRight',
      };

  void _nudge({int dx = 0, int dy = 0}) {
    final base = state.dikanRect ?? _defaultRect;
    final next = nudgeRectEdge(
      rect: base,
      edge: _edge,
      dx: dx.toDouble(),
      dy: dy.toDouble(),
      frameWidth: state.frameWidth,
      frameHeight: state.frameHeight,
    );
    state.setLocalDikanRect(next);
  }

  void _setCoord(int index, double value) {
    final r = state.dikanRect ?? _defaultRect;
    final l = index == 0 ? value : r.left;
    final t = index == 1 ? value : r.top;
    final ri = index == 2 ? value : r.right;
    final b = index == 3 ? value : r.bottom;
    state.setLocalDikanRect(Rect.fromLTRB(l, t, ri, b));
  }

  Future<void> _save(BuildContext context, Rect rect) async {
    final l = AppLocaleScope.of(context);
    final w = state.frameWidth;
    final h = state.frameHeight;
    final x1 = rect.left.round();
    final y1 = rect.top.round();
    final x2 = rect.right.round();
    final y2 = rect.bottom.round();
    if (x1 < 0 ||
        y1 < 120 ||
        y1 > 320 ||
        x2 > w ||
        y2 > h ||
        y2 - y1 < 5 ||
        x2 <= x1) {
      showAppToast(context, l.t('err.sillRule'));
      return;
    }
    await state.saveDikan(rect);
    if (!context.mounted) return;
    if (state.error != null) {
      showAppToast(context, friendlyErrorText(l, state));
      return;
    }
    showAppToast(context, l.t('toast.savedSill'));
    Navigator.of(context).pop();
  }
}

