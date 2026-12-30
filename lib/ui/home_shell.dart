import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'dikan_page.dart';
import 'features_page.dart';
import 'i18n.dart';
import 'monitor_page.dart';
import 'settings_page.dart';
import 'still_page.dart';
import 'theme.dart';

class HomeShell extends StatefulWidget {
  final AppState state;
  final VoidCallback onDisconnect;

  const HomeShell({
    super.key,
    required this.state,
    required this.onDisconnect,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: ListenableBuilder(
              listenable: widget.state,
              builder: (context, _) => IndexedStack(
                index: _index,
                children: [
                  MonitorPage(state: widget.state),
                  DikanPage(
                    state: widget.state,
                    onDisconnect: widget.onDisconnect,
                  ),
                  StillPage(state: widget.state),
                  FeaturesPage(state: widget.state),
                  SettingsPage(
                    state: widget.state,
                    onDisconnect: widget.onDisconnect,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _FloatingTabBar(
              index: _index,
              onSelect: _select,
              items: [
                (
                  key: 'monitor',
                  icon: Icons.personal_video_outlined,
                  label: l.t('tab.monitor'),
                ),
                (
                  key: 'sill',
                  icon: Icons.crop_free_rounded,
                  label: l.t('tab.sill'),
                ),
                (
                  key: 'still',
                  icon: Icons.select_all_rounded,
                  label: l.t('tab.still'),
                ),
                (
                  key: 'features',
                  icon: Icons.layers_rounded,
                  label: l.t('tab.features'),
                ),
                (
                  key: 'settings',
                  icon: Icons.tune_rounded,
                  label: l.t('tab.settings'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingTabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<({String key, IconData icon, String label})> items;

  const _FloatingTabBar({
    required this.index,
    required this.onSelect,
    required this.items,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x290F172A),
                  blurRadius: 34,
                  offset: Offset(0, 14),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xD1FFFFFF),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: const Color(0xBFFFFFFF)),
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < items.length; i++)
                        Expanded(
                          child: _TabItem(
                            key: ValueKey('tab-${items[i].key}'),
                            icon: items[i].icon,
                            label: items[i].label,
                            active: i == index,
                            onTap: () => onSelect(i),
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

class _TabItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabItem({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 23,
              color: active ? AppColors.blue : AppColors.ink3,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                height: 1.1,
                color: active ? AppColors.blue : AppColors.ink3,
              ),
            ),
          ],
        ),
      );
}
