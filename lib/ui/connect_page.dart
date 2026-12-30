import 'package:flutter/material.dart';

import '../services/system_launcher.dart';
import '../state/app_state.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'theme.dart';

class ConnectPage extends StatelessWidget {
  final AppState state;

  const ConnectPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final locale = AppLocaleScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final l = AppLocaleScope.of(context);
            final busy = state.busy;
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.t('connect.eyebrow').toUpperCase(),
                        style: AppText.eyebrow,
                      ),
                    ),
                    SegmentedControl<String>(
                      keyPrefix: 'lang',
                      compact: true,
                      value: locale.lang,
                      options: const [
                        SegmentOption(value: 'zh', label: '中文'),
                        SegmentOption(value: 'en', label: 'English'),
                      ],
                      onChanged: (v) => locale.setLang(v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(l.t('connect.title'), style: AppText.pageTitle),
                const SizedBox(height: 5),
                Text(l.t('connect.sub'), style: AppText.pageSub),
                const SizedBox(height: 16),
                const _HotspotCard(),
                const SizedBox(height: 14),
                GroupCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(
                    children: [
                      _StepRow(
                        step: '1',
                        title: l.t('connect.step1'),
                        subtitle: l.t('connect.step1Sub'),
                      ),
                      const Hairline(),
                      _StepRow(
                        step: '2',
                        title: l.t('connect.step2'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  key: const ValueKey('connect-btn'),
                  label: l.t(busy ? 'connect.connecting' : 'connect.button'),
                  icon: Icons.link_rounded,
                  busy: busy,
                  onPressed: busy ? null : () => state.connect(),
                ),
                const SizedBox(height: 12),
                FriendlyErrorBanner(state: state),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    l.t('connect.tip'),
                    textAlign: TextAlign.center,
                    style: AppText.rowSub,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HotspotCard extends StatelessWidget {
  const _HotspotCard();

  Future<void> _openSystemWifi(BuildContext context) async {
    final l = AppLocaleScope.of(context);
    final ok = await openWifiSettings();
    if (!ok && context.mounted) {
      showAppToast(context, l.t('connect.wifiFail'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF16243C), Color(0xFF0B1220)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x330B1220),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('hotspot-card'),
            onTap: () => _openSystemWifi(context),
            splashColor: Colors.white.withValues(alpha: 0.08),
            highlightColor: Colors.white.withValues(alpha: 0.04),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 128,
                    height: 128,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        _ring(128, 0.16),
                        _ring(96, 0.26),
                        _ring(64, 0.4),
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppGradients.blue,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x730A84FF),
                                blurRadius: 20,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.wifi_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _bar(5, const Color(0x55FFFFFF)),
                      _bar(8, const Color(0x55FFFFFF)),
                      _bar(11, const Color(0x55FFFFFF)),
                      _bar(14, AppColors.green),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.t('connect.openWifi'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ],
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

  static Widget _ring(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: alpha),
          ),
        ),
      );

  static Widget _bar(double height, Color color) => Container(
        width: 3,
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      );
}

class _StepRow extends StatelessWidget {
  final String step;
  final String title;
  final String? subtitle;

  const _StepRow({
    required this.step,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.blueTint,
                shape: BoxShape.circle,
              ),
              child: Text(
                step,
                style: const TextStyle(
                  color: AppColors.blue,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.rowTitle),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(subtitle!, style: AppText.rowSub),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}
