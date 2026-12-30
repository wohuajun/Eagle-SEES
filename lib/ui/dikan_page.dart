import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'manual_calibration_page.dart';
import 'responsive.dart';
import 'theme.dart';

/// 地坎主页面：预览当前地坎框，提供自学习、手动标定、录像、设备重启四个快捷操作，
/// 以及保存地坎区域。手动微调（选边 + 方向键 + 坐标）在 [ManualCalibrationPage] 中完成。
class DikanPage extends StatelessWidget {
  final AppState state;
  final VoidCallback? onDisconnect;

  const DikanPage({super.key, required this.state, this.onDisconnect});

  static const Rect _defaultRect = Rect.fromLTRB(215, 220, 425, 240);

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final enabled = state.isConnected;
    final recording = state.isRecording;
    final rect = state.dikanRect ?? _defaultRect;

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = AppLayout.resolve(context, constraints);
        return ListView(
          padding: EdgeInsets.only(bottom: layout.bottomInset),
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: layout.hPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    compact: layout.compact,
                    eyebrow: l.t('sill.eyebrow'),
                    title: l.t('sill.title'),
                    subtitle: l.t('sill.sub'),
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
              enabled: false,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: layout.hPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: layout.gap),
                  GroupCard(
                    padding: EdgeInsets.all(layout.compact ? 10 : 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _ActionButton(
                                key: const ValueKey('sill-auto'),
                                icon: Icons.auto_awesome_rounded,
                                label: l.t('sill.auto'),
                                color: AppColors.blue,
                                height: layout.compact ? 62 : 70,
                                onTap: enabled ? () => _autoLearn(context) : null,
                              ),
                            ),
                            SizedBox(width: layout.compact ? 10 : 12),
                            Expanded(
                              child: _ActionButton(
                                key: const ValueKey('sill-manual'),
                                icon: Icons.pan_tool_alt_outlined,
                                label: l.t('sill.manual'),
                                color: AppColors.green,
                                height: layout.compact ? 62 : 70,
                                onTap: enabled ? () => _openManual(context) : null,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: layout.compact ? 10 : 12),
                        Row(
                          children: [
                            Expanded(
                              child: _ActionButton(
                                key: const ValueKey('sill-record'),
                                icon: recording
                                    ? Icons.stop_circle_outlined
                                    : Icons.videocam_outlined,
                                label: l.t(
                                    recording ? 'sill.stopRecord' : 'sill.record'),
                                sub: recording
                                    ? _formatElapsed(state.recordingElapsed)
                                    : null,
                                color: AppColors.red,
                                background: recording
                                    ? AppColors.redTint
                                    : AppColors.fieldBg,
                                active: recording,
                                height: layout.compact ? 62 : 70,
                                onTap: state.isConnected
                                    ? () => _toggleRecord(context)
                                    : null,
                              ),
                            ),
                            SizedBox(width: layout.compact ? 10 : 12),
                            Expanded(
                              child: _ActionButton(
                                key: const ValueKey('sill-reboot'),
                                icon: Icons.restart_alt_rounded,
                                label: l.t('sill.reboot'),
                                color: AppColors.orange,
                                height: layout.compact ? 62 : 70,
                                onTap: enabled
                                    ? () => confirmDeviceReboot(
                                          context,
                                          state,
                                          onDisconnect: onDisconnect,
                                        )
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (state.autoLearning)
                    Padding(
                      padding: EdgeInsets.only(top: layout.compact ? 12 : 14),
                      child: Row(
                        key: const ValueKey('sill-learning'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.blue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              l.t('sill.learning'),
                              key: const ValueKey('sill-learning-text'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.blue,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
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

  static String _formatElapsed(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _autoLearn(BuildContext context) async {
    final l = AppLocaleScope.of(context);
    if (state.busy) return;
    final ok = await state.startAutoLearn();
    if (!context.mounted) return;
    if (ok) showAppToast(context, l.t('toast.learned'));
  }

  Future<void> _openManual(BuildContext context) async {
    if (state.busy) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManualCalibrationPage(state: state),
      ),
    );
  }

  Future<void> _toggleRecord(BuildContext context) async {
    final l = AppLocaleScope.of(context);
    if (state.busy) return;
    if (state.isRecording) {
      await state.stopRecording();
      if (!context.mounted) return;
      showAppToast(
        context,
        '${l.t('toast.recordSaved')}${state.recordingName ?? ''}',
      );
      return;
    }
    final result = await state.startRecording();
    if (!context.mounted) return;
    switch (result) {
      case RecordStartResult.started:
        showAppToast(context, l.t('toast.recordStarted'));
        break;
      case RecordStartResult.noStream:
        showAppToast(context, l.t('toast.recordNoStream'));
        break;
      case RecordStartResult.permissionDenied:
        showAppToast(context, l.t('toast.recordPermDenied'));
        break;
      case RecordStartResult.failed:
        showAppToast(context, l.t('toast.recordFail'));
        break;
    }
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final Color color;
  final Color? background;
  final bool active;
  final double height;
  final VoidCallback? onTap;

  const _ActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.sub,
    required this.color,
    this.background,
    this.active = false,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: enabled ? 1 : 0.45,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: background ?? AppColors.fieldBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? color.withValues(alpha: 0.35) : AppColors.line,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: enabled ? color : AppColors.ink3),
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: enabled ? AppColors.ink : AppColors.ink3,
                      ),
                    ),
                    if (sub != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub!,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          color: color,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
