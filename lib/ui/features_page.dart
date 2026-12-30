import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'responsive.dart';

/// 底部“功能”Tab：集中管理所有检测功能与显示开关（含信号取反）。
class FeaturesPage extends StatelessWidget {
  final AppState state;

  const FeaturesPage({super.key, required this.state});

  static const List<
      ({
        String key,
        String apiKey,
        IconData icon,
        String color,
        String titleKey,
      })> _detectSwitches = [
    (
      key: 'trendOn',
      apiKey: 'trend_on',
      icon: Icons.show_chart_rounded,
      color: 'blue',
      titleKey: 'sw.trendOn',
    ),
    (
      key: 'stillOn',
      apiKey: 'still_on',
      icon: Icons.person_outline_rounded,
      color: 'purple',
      titleKey: 'sw.stillOn',
    ),
  ];

  static const List<
      ({
        String key,
        String apiKey,
        IconData icon,
        String color,
        String titleKey,
      })> _displaySwitches = [
    (
      key: 'isSound',
      apiKey: 'is_sound',
      icon: Icons.volume_up_rounded,
      color: 'indigo',
      titleKey: 'sw.isSound',
    ),
    (
      key: 'isDrawDect',
      apiKey: 'is_drawDect',
      icon: Icons.layers_outlined,
      color: 'green',
      titleKey: 'sw.isDrawDect',
    ),
    (
      key: 'isDrawTrack',
      apiKey: 'is_drawTrack',
      icon: Icons.track_changes_rounded,
      color: 'teal',
      titleKey: 'sw.isDrawTrack',
    ),
    (
      key: 'isRecord',
      apiKey: 'is_record',
      icon: Icons.sd_card_outlined,
      color: 'orange',
      titleKey: 'sw.isRecord',
    ),
    (
      key: 'isApOn',
      apiKey: 'is_apOn',
      icon: Icons.wifi_rounded,
      color: 'blue',
      titleKey: 'sw.isApOn',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final enabled = state.isConnected && !state.busy;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = AppLayout.resolve(context, constraints);
        final compact = layout.compact;
        final trendOn = state.sysConfig['trendOn'] == '1';
        final detectRows = <Widget>[];
        for (int i = 0; i < _detectSwitches.length; i++) {
          final item = _detectSwitches[i];
          if (i > 0) detectRows.add(const Hairline(indent: 46));
          detectRows.add(_switchRow(l, item, enabled, compact));
          // 趋势检测开启后，额外提供“趋势只检测人”开关（trend_type）。
          if (item.key == 'trendOn' && trendOn) {
            detectRows.add(const Hairline(indent: 46));
            detectRows.add(IosSwitchRow(
              key: const ValueKey('switch-trendType'),
              icon: Icons.people_outline_rounded,
              iconColor: 'blue',
              title: l.t('sw.trendType'),
              dense: compact,
              value: state.sysConfig['trendType'] == '1',
              onChanged: enabled
                  ? (v) => state.setConfig('trend_type', v ? '1' : '0')
                  : null,
            ));
          }
        }
        return ListView(
          padding: EdgeInsets.fromLTRB(
            layout.hPadding,
            0,
            layout.hPadding,
            layout.bottomInset,
          ),
          children: [
            PageHeader(
              compact: compact,
              eyebrow: l.t('features.eyebrow'),
              title: l.t('features.title'),
              subtitle: l.t('features.sub'),
            ),
            FriendlyErrorBanner(state: state),
            SectionLabel(l.t('features.detect'), compact: compact),
            GroupCard(
              child: Column(
                children: [
                  ...detectRows,
                  const Hairline(indent: 46),
                  IosSwitchRow(
                    key: const ValueKey('switch-doorOpen'),
                    icon: Icons.flip_rounded,
                    iconColor: 'orange',
                    title: l.t('sw.invertSignal'),
                    dense: compact,
                    value: state.sysConfig['doorOpen'] == '0',
                    onChanged: enabled
                        ? (v) =>
                            state.setConfig('door_open', v ? '0' : '1')
                        : null,
                  ),
                ],
              ),
            ),
            SectionLabel(l.t('features.display'), compact: compact),
            GroupCard(
              child: Column(
                children: [
                  for (int i = 0; i < _displaySwitches.length; i++) ...[
                    if (i > 0) const Hairline(indent: 46),
                    _switchRow(l, _displaySwitches[i], enabled, compact),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _switchRow(
    AppLocale l,
    ({
      String key,
      String apiKey,
      IconData icon,
      String color,
      String titleKey,
    }) item,
    bool enabled,
    bool dense,
  ) =>
      IosSwitchRow(
        key: ValueKey('switch-${item.key}'),
        icon: item.icon,
        iconColor: item.color,
        title: l.t(item.titleKey),
        dense: dense,
        value: state.sysConfig[item.key] == '1',
        onChanged: enabled
            ? (v) => state.setConfig(item.apiKey, v ? '1' : '0')
            : null,
      );
}
