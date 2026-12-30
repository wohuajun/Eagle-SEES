import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'theme.dart';

class DevicePage extends StatelessWidget {
  final AppState state;

  const DevicePage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final l = AppLocaleScope.of(context);
            final info = state.hostInfo;
            final unknown = l.t('device.unknown');
            final rows = <(String, String)>[
              (l.t('device.fw'), _or(info['equVersion'], unknown)),
              (l.t('device.model'), _or(info['equType'], 'Eagle-i')),
              (l.t('device.mac'), _or(info['equMac'], unknown)),
              (l.t('device.ssid'), _or(info['equName'], 'Eagle-i')),
              (l.t('device.pwd'), _or(info['equPassWd'], '12345678')),
            ];
            final fps = state.sysConfig['camFps'];
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
              children: [
                DetailNav(title: l.t('device.title')),
                const SizedBox(height: 14),
                GroupCard(
                  child: Column(
                    children: [
                      for (int i = 0; i < rows.length; i++) ...[
                        if (i > 0) const Hairline(),
                        _InfoRow(label: rows[i].$1, value: rows[i].$2),
                      ],
                    ],
                  ),
                ),
                SectionLabel(l.t('device.videoTitle')),
                GroupCard(
                  child: Column(
                    children: [
                      _InfoRow(
                        label: l.t('device.output'),
                        value: '${state.frameWidth} × ${state.frameHeight}',
                      ),
                      const Hairline(),
                      _InfoRow(
                        label: l.t('device.fps'),
                        value: '${(fps == null || fps.isEmpty) ? '15' : fps} fps',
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

  static String _or(String? v, String fallback) =>
      (v == null || v.trim().isEmpty) ? fallback : v.trim();
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.ink2,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      );
}
