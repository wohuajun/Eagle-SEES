import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';

import 'state/app_state.dart';
import 'services/language_store.dart';
import 'ui/connect_page.dart';
import 'ui/home_shell.dart';
import 'ui/i18n.dart';
import 'ui/splash_page.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const EdviaApp());
}

class EdviaApp extends StatefulWidget {
  /// 是否展示启动启屏页（测试中可关闭以直接进入连接页）。
  final bool showSplash;

  const EdviaApp({super.key, this.showSplash = true});

  @override
  State<EdviaApp> createState() => _EdviaAppState();
}

class _EdviaAppState extends State<EdviaApp> {
  static const Duration _splashDuration = Duration(milliseconds: 2000);

  final AppState state = AppState();
  final AppLocale locale = AppLocale(
    onLangChanged: (code) => unawaited(LanguageStore.save(code)),
  );
  bool _connected = false;
  late bool _splashing = widget.showSplash;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    state.client.linkStatus.addListener(_onLinkChanged);
    _restoreSavedLanguage();
    if (_splashing) {
      _splashTimer = Timer(_splashDuration, () {
        if (mounted) setState(() => _splashing = false);
      });
    }
  }

  Future<void> _restoreSavedLanguage() async {
    final saved = await LanguageStore.load();
    if (!mounted || saved == null) return;
    locale.restoreLang(saved);
  }

  void _onLinkChanged() {
    final now = state.isConnected;
    if (now != _connected && mounted) {
      setState(() => _connected = now);
    }
  }

  void _onDisconnect() {
    if (_connected && mounted) {
      setState(() => _connected = false);
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    state.client.linkStatus.removeListener(_onLinkChanged);
    state.dispose();
    locale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppLocaleScope(
      locale: locale,
      child: MaterialApp(
        title: '3rd Eye',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: _splashing
              ? const SplashPage(key: ValueKey('splash'))
              : _connected
                  ? HomeShell(
                      key: const ValueKey('home'),
                      state: state,
                      onDisconnect: _onDisconnect,
                    )
                  : ConnectPage(
                      key: const ValueKey('connect'),
                      state: state,
                    ),
        ),
      ),
    );
  }
}
