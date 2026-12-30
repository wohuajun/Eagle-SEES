import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../protocol/edvia_protocol.dart';
import '../state/app_state.dart';
import '../widgets/frame_viewer.dart';
import 'i18n.dart';
import 'theme.dart';

/// 轻提示：底部浮动深色圆角条。
void showAppToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message, textAlign: TextAlign.center),
      duration: const Duration(milliseconds: 1900),
    ),
  );
}

/// 面向用户的友好错误文案（不暴露地址/端口/协议细节）。
String friendlyErrorText(AppLocale l, AppState state) {
  if (state.linkStatus != LinkStatus.connected) return l.t('err.connect');
  if (state.cameraStatus == CameraStatus.offline) return l.t('err.camera');
  return l.t('err.generic');
}

/// 仅在连接断开或摄像头离线导致错误时展示错误横幅。
class FriendlyErrorBanner extends StatelessWidget {
  final AppState state;

  const FriendlyErrorBanner({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.error == null) return const SizedBox.shrink();
    final disconnected = state.linkStatus != LinkStatus.connected;
    final cameraDown = state.cameraStatus == CameraStatus.offline;
    if (!disconnected && !cameraDown) return const SizedBox.shrink();
    final l = AppLocaleScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NoticeBanner(
        tone: NoticeBannerTone.error,
        text: l.t(disconnected ? 'err.connect' : 'err.camera'),
      ),
    );
  }
}

enum NoticeBannerTone { info, warning, error }

class NoticeBanner extends StatelessWidget {
  final String text;
  final NoticeBannerTone tone;
  final Widget? trailing;

  const NoticeBanner({
    super.key,
    required this.text,
    this.tone = NoticeBannerTone.info,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isError = tone == NoticeBannerTone.error;
    final bg = isError ? AppColors.redTint : AppColors.amberBg;
    final fg = isError ? const Color(0xFFB3261E) : AppColors.amberInk;
    final dot = isError ? AppColors.red : AppColors.orange;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: fg,
                height: 1.4,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget? trailing;

  /// 紧凑模式：小屏下压缩标题区高度，保证下方内容与保存按钮一屏可见。
  final bool compact;

  const PageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: compact
            ? const EdgeInsets.fromLTRB(2, 2, 2, 4)
            : const EdgeInsets.fromLTRB(2, 10, 2, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(bottom: compact ? 2 : 4),
                      child: Text(
                        eyebrow.toUpperCase(),
                        style: compact
                            ? AppText.eyebrow.copyWith(fontSize: 9.5)
                            : AppText.eyebrow,
                      ),
                    ),
                  Text(
                    title,
                    style: compact
                        ? AppText.pageTitle.copyWith(
                            fontSize: 25,
                            letterSpacing: -0.5,
                          )
                        : AppText.pageTitle,
                  ),
                  if (subtitle.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: compact ? 3 : 5),
                      child: Text(
                        subtitle,
                        style: compact
                            ? AppText.pageSub.copyWith(
                                fontSize: 12,
                                height: 1.35,
                              )
                            : AppText.pageSub,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ],
          ],
        ),
      );
}

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xF2FFFFFF),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x0D000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon, size: 20, color: AppColors.ink),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class DetailNav extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;

  const DetailNav({super.key, required this.title, this.onBack});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: Row(
          children: [
            CircleIconButton(
              icon: Icons.arrow_back_ios_new_rounded,
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      );
}

class SectionLabel extends StatelessWidget {
  final String text;
  final bool compact;

  const SectionLabel(this.text, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: compact
            ? const EdgeInsets.fromLTRB(4, 5, 4, 2)
            : const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(text.toUpperCase(), style: AppText.sectionLabel),
      );
}

class Hairline extends StatelessWidget {
  final double indent;

  const Hairline({super.key, this.indent = 0});

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        margin: EdgeInsets.only(left: indent),
        color: AppColors.line,
      );
}

class RowIcon extends StatelessWidget {
  final IconData icon;
  final String color;

  const RowIcon({super.key, required this.icon, this.color = 'blue'});

  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          gradient: AppGradients.icon(color),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      );
}

class GroupCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const GroupCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppShadows.card,
        ),
        child: child,
      );
}

class ListRow extends StatelessWidget {
  final IconData? icon;
  final String iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  /// 紧凑行高：小屏下减少上下留白。
  final bool dense;

  /// 自定义标题/副标题样式与行内上下留白（如区域页缩小两项开关文本）。
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final double? verticalPadding;

  const ListRow({
    super.key,
    this.icon,
    this.iconColor = 'blue',
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.dense = false,
    this.titleStyle,
    this.subtitleStyle,
    this.verticalPadding,
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 2,
        vertical: verticalPadding ?? (dense ? 8 : 12),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            RowIcon(icon: icon!, color: iconColor),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: titleStyle ?? AppText.rowTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      subtitle!,
                      style: subtitleStyle ?? AppText.rowSub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
          if (showChevron) ...[
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: Color(0xFFC3C7CE),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: row,
      ),
    );
  }
}

class IosSwitchRow extends StatelessWidget {
  final IconData icon;
  final String iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool dense;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final double? verticalPadding;

  const IosSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor = 'blue',
    this.subtitle,
    required this.value,
    this.onChanged,
    this.dense = false,
    this.titleStyle,
    this.subtitleStyle,
    this.verticalPadding,
  });

  @override
  Widget build(BuildContext context) => ListRow(
        icon: icon,
        iconColor: iconColor,
        title: title,
        subtitle: subtitle,
        dense: dense,
        titleStyle: titleStyle,
        subtitleStyle: subtitleStyle,
        verticalPadding: verticalPadding,
        trailing: CupertinoSwitch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: AppColors.green,
          inactiveTrackColor: const Color(0xFFE4E5EA),
        ),
      );
}

class SegmentOption<T> {
  final T value;
  final String label;

  const SegmentOption({required this.value, required this.label});
}

/// iOS 风格分段控件（例如 中文 | English）。
class SegmentedControl<T> extends StatelessWidget {
  final List<SegmentOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final bool compact;
  final bool expand;
  final String keyPrefix;

  const SegmentedControl({
    super.key,
    required this.options,
    required this.value,
    this.onChanged,
    this.compact = false,
    this.expand = false,
    this.keyPrefix = 'seg',
  });

  @override
  Widget build(BuildContext context) {
    Widget item(SegmentOption<T> o) {
      final active = o.value == value;
      final segment = GestureDetector(
        key: ValueKey('$keyPrefix-${o.value}'),
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(o.value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: expand ? Alignment.center : null,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 5 : 6,
          ),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x290F172A),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            o.label,
            style: TextStyle(
              fontSize: 12,
              height: 1.1,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active
                  ? AppColors.ink
                  : (onChanged == null ? AppColors.ink3 : AppColors.ink2),
            ),
          ),
        ),
      );
      return expand ? Expanded(child: segment) : segment;
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0x24767680),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [for (final o in options) item(o)],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;
  final double height;

  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.busy = false,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: (enabled || busy) ? 1 : 0.45,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: AppGradients.blue,
          boxShadow: (enabled || busy) ? AppShadows.button : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (busy)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    else if (icon != null)
                      Icon(icon, size: 19, color: Colors.white),
                    if (busy || icon != null) const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.button,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SoftButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;

  const SoftButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: onPressed == null ? 0.45 : 1,
        child: SizedBox(
          height: height,
          child: Material(
            color: AppColors.blueTint,
            borderRadius: BorderRadius.circular(15),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null)
                      Icon(icon, size: 17, color: AppColors.blue),
                    if (icon != null) const SizedBox(width: 6),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// 坐标数字输入框（iOS 圆角填充样式），外部值变化时同步文本且不打断光标。
class NumberField extends StatefulWidget {
  final String label;
  final String value;
  final ValueChanged<int>? onChanged;
  final bool enabled;

  /// 紧凑模式：用于小屏区域页，降低输入框高度。
  final bool dense;

  const NumberField({
    super.key,
    required this.label,
    required this.value,
    this.onChanged,
    this.enabled = true,
    this.dense = false,
  });

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant NumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dense = widget.dense;
    return Container(
        height: dense ? 32 : 40,
        padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10),
        decoration: BoxDecoration(
          color: AppColors.fieldBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x0D3C3C43)),
        ),
        child: Row(
          children: [
            Text(
              widget.label,
              style: TextStyle(
                fontSize: dense ? 10.5 : 11,
                fontWeight: FontWeight.w600,
                color: AppColors.ink3,
              ),
            ),
            SizedBox(width: dense ? 3 : 4),
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: dense ? 12.5 : 13,
                  fontWeight: FontWeight.w700,
                  color: widget.enabled ? AppColors.ink : AppColors.ink3,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: dense ? 6 : 10),
                  hintText: '0',
                ),
                onChanged: (v) {
                  final n = int.tryParse(v.trim());
                  if (n != null) widget.onChanged?.call(n);
                },
              ),
            ),
          ],
        ),
      );
  }
}

/// 取景卡右下角的毛玻璃按钮：冻结当前帧 / 恢复实时。
class FreezeOverlayButton extends StatelessWidget {
  final AppState state;

  const FreezeOverlayButton({super.key, required this.state});

  Future<void> _onTap(BuildContext context) async {
    final l = AppLocaleScope.of(context);
    if (state.hasFrozenFrame) {
      state.resumeLivePreview();
      showAppToast(context, l.t('toast.resumed'));
      return;
    }
    if (!state.isConnected || state.busy) return;
    final ok = await state.captureFrame();
    if (!context.mounted) return;
    if (ok) {
      showAppToast(context, l.t('toast.frozen'));
      return;
    }
    showAppToast(context, l.t('toast.freezeFail'));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          l.t('dlg.freezeFailTitle'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          l.t('dlg.freezeFailBody'),
          style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.ink2),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l.t('common.ok'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final frozen = state.hasFrozenFrame;
    final disabled = !state.isConnected || (state.busy && !frozen);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: disabled ? 0.5 : 1,
      child: GestureDetector(
        key: const ValueKey('freeze-btn'),
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : () => _onTap(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0x94120F1A),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x29FFFFFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                frozen ? Icons.play_arrow_rounded : Icons.photo_camera_outlined,
                size: 16,
                color: Colors.white,
              ),
              const SizedBox(width: 5),
              Text(
                l.t(frozen ? 'live.resume' : 'live.freeze'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 实时取景卡 + 冻结按钮，三页（监控 / 地坎 / 静态）共用。
/// 宽度始终撑满手机屏幕，高度按实际画面宽高比计算，画面铺满不留黑边。
class LiveFeedCard extends StatelessWidget {
  final AppState state;
  final Rect? rect;
  final Color color;
  final String label;
  final bool enabled;
  final FrameEdge? highlightEdge;
  final ValueChanged<Rect>? onRectChanged;

  /// 趋势检测距离线（整帧 Y 坐标）。
  final int? trendLineY;
  final String? trendLineLabel;
  final ValueChanged<int>? onTrendLineChanged;
  final VoidCallback? onTrendLineChangeEnd;

  /// 指定取景卡高度；不传时按实际画面宽高比自适应（宽度始终撑满）。
  final double? height;

  const LiveFeedCard({
    super.key,
    required this.state,
    this.rect,
    required this.color,
    required this.label,
    this.enabled = true,
    this.highlightEdge,
    this.onRectChanged,
    this.trendLineY,
    this.trendLineLabel,
    this.onTrendLineChanged,
    this.onTrendLineChangeEnd,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final frozen = state.hasFrozenFrame;
    final live = state.hasLiveTexture;
    final recording = state.isRecording;
    final frameW = state.frameWidth;
    final frameH = state.frameHeight;
    final aspect = (frameW > 0 && frameH > 0) ? frameH / frameW : 3 / 4;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final cardHeight = height ?? width * aspect;
        return SizedBox(
          height: cardHeight,
          width: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(
                child: FrameViewer(
                  image: state.snapshot?.image,
                  textureId: state.snapshot == null ? state.rtsp.textureId : null,
                  rect: rect,
                  frameWidth: state.frameWidth,
                  frameHeight: state.frameHeight,
                  color: color,
                  label: label,
                  enabled: enabled,
                  statusLabel: frozen
                      ? l.t('live.frozen')
                      : (live ? l.t('live.live') : null),
                  highlightEdge: highlightEdge,
                  onRectChanged: onRectChanged,
                  trendLineY: trendLineY,
                  trendLineLabel: trendLineLabel,
                  onTrendLineChanged: onTrendLineChanged,
                  onTrendLineChangeEnd: onTrendLineChangeEnd,
                ),
              ),
              if (recording)
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xB3D92D20),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0x33FFFFFF)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l.t('live.rec'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 12,
                bottom: 12,
                child: FreezeOverlayButton(state: state),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 设备重启确认流程：弹窗确认后下发重启命令、断开连接并回到连接页。
Future<void> confirmDeviceReboot(
  BuildContext context,
  AppState state, {
  VoidCallback? onDisconnect,
}) async {
  final l = AppLocaleScope.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(
        l.t('dlg.rebootTitle'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: Text(
        l.t('dlg.rebootBody'),
        style: const TextStyle(
          fontSize: 13.5,
          height: 1.5,
          color: AppColors.ink2,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            l.t('common.cancel'),
            style: const TextStyle(color: AppColors.ink2),
          ),
        ),
        TextButton(
          key: const ValueKey('reboot-confirm'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            l.t('common.restart'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  showAppToast(context, l.t('toast.reboot'));
  try {
    state.client.sendReboot();
  } catch (_) {}
  state.disconnect();
  onDisconnect?.call();
}
