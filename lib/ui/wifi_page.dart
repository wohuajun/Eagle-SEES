import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'theme.dart';

/// WiFi 修改页：从参数页的独立入口进入，修改设备热点名称与密码。
/// 保存后下发修改命令，设备会重启并断开当前连接。
class WifiPage extends StatelessWidget {
  final AppState state;

  const WifiPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final l = AppLocaleScope.of(context);
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
              children: [
                DetailNav(title: l.t('wifi.title')),
                const SizedBox(height: 14),
                GroupCard(
                  padding: const EdgeInsets.all(14),
                  child: _HotspotForm(state: state),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HotspotForm extends StatefulWidget {
  final AppState state;

  const _HotspotForm({required this.state});

  @override
  State<_HotspotForm> createState() => _HotspotFormState();
}

class _HotspotFormState extends State<_HotspotForm> {
  late final TextEditingController _ssid;
  late final TextEditingController _pwd;

  @override
  void initState() {
    super.initState();
    final info = widget.state.hostInfo;
    _ssid = TextEditingController(text: info['equName'] ?? 'Eagle-i');
    _pwd = TextEditingController(text: info['equPassWd'] ?? '12345678');
  }

  @override
  void dispose() {
    _ssid.dispose();
    _pwd.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final l = AppLocaleScope.of(context);
    final state = widget.state;
    final ssid = _ssid.text.trim();
    final pwd = _pwd.text.trim();
    if (ssid.isEmpty || pwd.length < 8) {
      showAppToast(context, l.t('err.wifi'));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          l.t('dlg.wifiTitle'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          l.t('dlg.wifiBody'),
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
            key: const ValueKey('wifi-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.t('common.confirm'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    try {
      state.client.sendWifi(ssid, pwd);
    } catch (_) {}
    showAppToast(context, l.t('toast.wifiSent'));
    navigator.popUntil((route) => route.isFirst);
    state.disconnect();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final enabled = widget.state.isConnected && !widget.state.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FilledField(
          controller: _ssid,
          label: l.t('device.ssidField'),
          enabled: enabled,
        ),
        const SizedBox(height: 10),
        _FilledField(
          controller: _pwd,
          label: l.t('device.pwdField'),
          enabled: enabled,
        ),
        const SizedBox(height: 10),
        Text(l.t('device.wifiHint'), style: AppText.rowSub),
        const SizedBox(height: 12),
        PrimaryButton(
          key: const ValueKey('wifi-save'),
          label: l.t('device.wifiSave'),
          icon: Icons.wifi_password_rounded,
          height: 48,
          onPressed: enabled ? _apply : null,
        ),
      ],
    );
  }
}

class _FilledField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool enabled;

  const _FilledField({
    required this.controller,
    required this.label,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        enabled: enabled,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 13, color: AppColors.ink3),
          filled: true,
          fillColor: AppColors.fieldBg,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0x0D3C3C43)),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0x0D3C3C43)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.blue, width: 1.4),
          ),
        ),
      );
}
