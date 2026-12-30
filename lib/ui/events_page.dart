import 'package:flutter/material.dart';

import '../protocol/edvia_protocol.dart';
import '../state/app_state.dart';
import 'common_widgets.dart';
import 'i18n.dart';
import 'theme.dart';

String localizedEventName(AppLocale l, int code) {
  final key = 'evt.$code';
  final text = l.t(key);
  return text == key ? EdviaEvent.name(code) : text;
}

String eventCodeLabel(int code) => switch (code) {
      EdviaEvent.camOff => 'CAMOFF',
      EdviaEvent.calibrating => 'CALIBRATING',
      EdviaEvent.calibSuccess => 'CALIBRATSUCCESS',
      EdviaEvent.calibFailed => 'CALIBRATFAILED',
      EdviaEvent.learning => 'LEARNING',
      EdviaEvent.learnSuccess => 'LEARNSUCCESS',
      EdviaEvent.learnFailed => 'LEARNFAILED',
      EdviaEvent.bigDetect => 'BIGDETECT',
      EdviaEvent.smallDetect => 'SMALLDETECT',
      EdviaEvent.trendDetect => 'TRENDDETECT',
      EdviaEvent.out3dDetect => 'OUT3DDETECT',
      EdviaEvent.ebikeDetect => 'EBIKEDETECT',
      EdviaEvent.childDetect => 'CHILDDETECT',
      EdviaEvent.stillDetect => 'STILLDETECT',
      _ => '#$code',
    };

({IconData icon, String color}) eventStyle(int code) => switch (code) {
      EdviaEvent.camOff => (icon: Icons.videocam_off_outlined, color: 'red'),
      EdviaEvent.calibrating => (icon: Icons.tune_rounded, color: 'orange'),
      EdviaEvent.calibSuccess =>
        (icon: Icons.verified_user_outlined, color: 'green'),
      EdviaEvent.calibFailed => (icon: Icons.error_outline_rounded, color: 'red'),
      EdviaEvent.learning => (icon: Icons.hourglass_top_rounded, color: 'teal'),
      EdviaEvent.learnSuccess => (icon: Icons.auto_awesome, color: 'teal'),
      EdviaEvent.learnFailed => (icon: Icons.error_outline_rounded, color: 'red'),
      EdviaEvent.bigDetect => (icon: Icons.crop_square_rounded, color: 'orange'),
      EdviaEvent.smallDetect => (icon: Icons.reorder_rounded, color: 'purple'),
      EdviaEvent.trendDetect => (icon: Icons.show_chart_rounded, color: 'blue'),
      EdviaEvent.out3dDetect => (icon: Icons.layers_outlined, color: 'indigo'),
      EdviaEvent.ebikeDetect => (icon: Icons.bolt_rounded, color: 'red'),
      EdviaEvent.childDetect => (icon: Icons.child_care_rounded, color: 'pink'),
      EdviaEvent.stillDetect =>
        (icon: Icons.person_outline_rounded, color: 'purple'),
      _ => (icon: Icons.notifications_none_rounded, color: 'graphite'),
    };

class EventTile extends StatelessWidget {
  final DeviceEvent event;

  const EventTile({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final l = AppLocaleScope.of(context);
    final style = eventStyle(event.code);
    final t = event.time;
    final timeText =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 11),
      child: Row(
        children: [
          RowIcon(icon: style.icon, color: style.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizedEventName(l, event.code),
                  style: AppText.rowTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(eventCodeLabel(event.code), style: AppText.rowSub),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            timeText,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.ink3,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class EventsPage extends StatelessWidget {
  final AppState state;

  const EventsPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final l = AppLocaleScope.of(context);
            final events = state.eventLog.reversed.toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
              children: [
                DetailNav(title: l.t('events.title')),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
                  child: Text(l.t('events.sub'), style: AppText.pageSub),
                ),
                if (events.isEmpty)
                  GroupCard(
                    padding: const EdgeInsets.symmetric(vertical: 34),
                    child: Center(
                      child: Text(
                        l.t('events.empty'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.ink3,
                        ),
                      ),
                    ),
                  )
                else
                  GroupCard(
                    child: Column(
                      children: [
                        for (int i = 0; i < events.length; i++) ...[
                          if (i > 0) const Hairline(indent: 46),
                          EventTile(event: events[i]),
                        ],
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
}
