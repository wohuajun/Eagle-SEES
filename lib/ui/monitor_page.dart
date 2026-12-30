import 'package:flutter/material.dart';

import '../protocol/edvia_protocol.dart';
import '../state/app_state.dart';
import 'common_widgets.dart';
import 'events_page.dart';
import 'i18n.dart';
import 'responsive.dart';
import 'theme.dart';

/// 将设备返回的完整版本号（如 mmA.8.2.4-xxxx）压缩成适合展示的 V8.2.4。
String shortVersionLabel(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '—';
  final cleaned = raw.trim().split(RegExp(r'[-_]')).first;
  final m = RegExp(r'\d+(?:\.\d+)+').firstMatch(cleaned);
  if (m != null) return 'V${m.group(0)}';
  return cleaned;
}

class MonitorPage extends StatelessWidget {
  final AppState state;

  const MonitorPage({super.key, required this.state});

  void _openEvents(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EventsPage(state: state)),
    );
  }

  static String _hms(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final link = state.linkStatus;
    final camera = state.cameraStatus;

    final linkOnline = link == LinkStatus.connected;
    final statusText = linkOnline
        ? l.t('monitor.stat.online')
        : link == LinkStatus.connecting
            ? l.t('monitor.stat.connecting')
            : l.t('monitor.stat.offline');
    final statusColor = linkOnline
        ? AppColors.green
        : link == LinkStatus.connecting
            ? AppColors.orange
            : AppColors.ink3;

    final cameraText = camera == CameraStatus.online
        ? l.t('monitor.stat.online')
        : camera == CameraStatus.offline
            ? l.t('monitor.stat.offline')
            : l.t('monitor.stat.checking');
    final cameraColor = camera == CameraStatus.online
        ? AppColors.green
        : camera == CameraStatus.offline
            ? AppColors.red
            : AppColors.ink3;

    final hotspot = (state.hostInfo['equName'] ?? '').trim();
    final recent = state.eventLog.reversed.take(3).toList();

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
                    eyebrow: l.t('monitor.eyebrow'),
                    title: l.t('monitor.title'),
                    subtitle: l.t('monitor.sub'),
                    trailing: CircleIconButton(
                      key: const ValueKey('monitor-events-btn'),
                      icon: Icons.notifications_none_rounded,
                      tooltip: l.t('events.title'),
                      onTap: () => _openEvents(context),
                    ),
                  ),
                  FriendlyErrorBanner(state: state),
                  if (state.autoLearning)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: NoticeBanner(
                        key: const ValueKey('monitor-learning'),
                        tone: NoticeBannerTone.info,
                        text: l.t('monitor.learning'),
                      ),
                    ),
                ],
              ),
            ),
            // 取景画面宽度撑满手机屏幕宽度
            LiveFeedCard(
              state: state,
              color: AppColors.green,
              label: '',
              enabled: false,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: layout.hPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: layout.gap),
                  GroupCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Stat(
                            key: const ValueKey('monitor-stat-device'),
                            label: l.t('monitor.stat.device'),
                            value: statusText,
                            color: statusColor,
                            dot: true,
                          ),
                        ),
                        const _VDivider(),
                        Expanded(
                          child: _Stat(
                            key: const ValueKey('monitor-stat-network'),
                            label: l.t('monitor.stat.network'),
                            value: hotspot.isEmpty ? 'Eagle-i' : hotspot,
                          ),
                        ),
                        const _VDivider(),
                        Expanded(
                          child: _Stat(
                            key: const ValueKey('monitor-stat-camera'),
                            label: l.t('monitor.stat.camera'),
                            value: cameraText,
                            color: cameraColor,
                            dot: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 18, 2, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.t('monitor.recent').toUpperCase(),
                            style: AppText.sectionLabel,
                          ),
                        ),
                        GestureDetector(
                          key: const ValueKey('monitor-all-events'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _openEvents(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 2),
                            child: Text(
                              l.t('monitor.all'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.blue,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 最近事件：纯文本输出，不做卡片与图标美化。
                  if (recent.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        l.t('monitor.noEvents'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.ink3,
                        ),
                      ),
                    )
                  else
                    for (final e in recent)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '${_hms(e.time)}  ${localizedEventName(l, e.code)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.ink2,
                            height: 1.4,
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
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  final bool dot;

  const _Stat({
    super.key,
    required this.label,
    required this.value,
    this.color,
    this.dot = false,
  });

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink3,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dot) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color ?? AppColors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color ?? AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
}

class _VDivider extends StatelessWidget {
  const _VDivider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 26, color: AppColors.line);
}
