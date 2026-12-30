import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'common_widgets.dart';
import 'device_page.dart';
import 'events_page.dart';
import 'i18n.dart';
import 'responsive.dart';
import 'theme.dart';
import 'wifi_page.dart';

class SettingsPage extends StatelessWidget {
  final AppState state;
  final VoidCallback onDisconnect;

  const SettingsPage({
    super.key,
    required this.state,
    required this.onDisconnect,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final locale = AppLocaleScope.of(context);
    final enabled = state.isConnected && !state.busy;

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = AppLayout.resolve(context, constraints);
        final compact = layout.compact;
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
          eyebrow: l.t('settings.eyebrow'),
          title: l.t('settings.title'),
          subtitle: l.t('settings.sub'),
        ),
        FriendlyErrorBanner(state: state),
        SectionLabel(l.t('settings.general'), compact: compact),
        GroupCard(
          child: ListRow(
            key: const ValueKey('settings-language'),
            icon: Icons.language_rounded,
            iconColor: 'indigo',
            title: l.t('settings.language'),
            subtitle: l.t('settings.languageSub'),
            dense: compact,
            showChevron: true,
            onTap: () => _openLanguageMenu(context, locale),
            trailing: Text(
              locale.nativeName,
              key: const ValueKey('settings-language-value'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink2,
              ),
            ),
          ),
        ),
        SectionLabel(l.t('settings.connection'), compact: compact),
        GroupCard(
          child: Column(
            children: [
              ListRow(
                key: const ValueKey('settings-device'),
                icon: Icons.info_outline_rounded,
                iconColor: 'graphite',
                title: l.t('row.device'),
                subtitle: l.t('row.deviceSub'),
                dense: compact,
                showChevron: true,
                onTap: () => _openDevice(context),
              ),
              const Hairline(indent: 46),
              ListRow(
                key: const ValueKey('settings-wifi'),
                icon: Icons.wifi_rounded,
                iconColor: 'teal',
                title: l.t('row.wifi'),
                subtitle: l.t('row.wifiSub'),
                dense: compact,
                showChevron: true,
                onTap: () => _openWifi(context),
              ),
              const Hairline(indent: 46),
              ListRow(
                key: const ValueKey('settings-events'),
                icon: Icons.notifications_none_rounded,
                iconColor: 'blue',
                title: l.t('row.events'),
                subtitle: l.t('row.eventsSub'),
                dense: compact,
                showChevron: true,
                onTap: () => _openEvents(context),
              ),
              const Hairline(indent: 46),
              ListRow(
                key: const ValueKey('settings-reboot'),
                icon: Icons.restart_alt_rounded,
                iconColor: 'orange',
                title: l.t('row.reboot'),
                subtitle: l.t('row.rebootSub'),
                dense: compact,
                showChevron: true,
                onTap: enabled
                    ? () => confirmDeviceReboot(
                          context,
                          state,
                          onDisconnect: onDisconnect,
                        )
                    : null,
              ),
              const Hairline(indent: 46),
              ListRow(
                key: const ValueKey('settings-disconnect'),
                icon: Icons.link_off_rounded,
                iconColor: 'red',
                title: l.t('row.disconnect'),
                subtitle: l.t('row.disconnectSub'),
                dense: compact,
                showChevron: true,
                onTap: () => _disconnect(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            l.t('settings.foot'),
            style: const TextStyle(fontSize: 10.5, color: AppColors.ink3),
          ),
        ),
      ],
        );
      },
    );
  }

  Future<void> _openLanguageMenu(
    BuildContext context,
    AppLocale locale,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final current = AppLocaleScope.of(sheetContext);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Container(
              key: const ValueKey('language-sheet'),
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      current.t('settings.language'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink2,
                      ),
                    ),
                  ),
                  for (final lang in kAppLanguages)
                    _LanguageOption(
                      key: ValueKey('lang-${lang.code}'),
                      language: lang,
                      selected: current.lang == lang.code,
                      onTap: () {
                        locale.setLang(lang.code);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openDevice(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DevicePage(state: state)),
    );
  }

  void _openWifi(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WifiPage(state: state)),
    );
  }

  void _openEvents(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EventsPage(state: state)),
    );
  }

  void _disconnect(BuildContext context) {
    final l = AppLocaleScope.of(context);
    showAppToast(context, l.t('toast.disconnected'));
    state.disconnect();
    onDisconnect();
  }
}

class _LanguageOption extends StatelessWidget {
  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOption({
    super.key,
    required this.language,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListRow(
        title: language.nativeName,
        trailing: selected
            ? const Icon(Icons.check_rounded, size: 20, color: AppColors.blue)
            : const SizedBox(width: 20),
        onTap: onTap,
      );
}
