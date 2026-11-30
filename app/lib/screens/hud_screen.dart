import 'package:material_ui/material_ui.dart';

import '../link/link_controller.dart';
import '../link/link_monitor.dart';
import '../openrocket/projection_store.dart';
import '../protocol/packet.dart';
import '../settings.dart';
import '../theme.dart';
import 'format.dart';
import 'projection_widgets.dart';

String phaseWord(Phase p) => p.name.toUpperCase();

Color phaseColor(VxTheme t, Phase p) => switch (p) {
      Phase.pad => t.dim,
      Phase.boost => t.danger,
      Phase.coast => t.warning,
      Phase.apogee => t.accent,
      Phase.descent => t.ok,
      Phase.landed => t.text,
    };

/// After this long without a packet the banner can be dismissed (or hides by
/// itself if the setting is on). The STALE and LOST thresholds do not change.
const int warningHideAfterMs = 20000;

/// Full-width STALE / LOST banner. Shown on every screen that shows live data.
/// Once dismissed or auto-hidden, a small "No link" chip stays in its place
/// until packets come back; the next outage shows the full banner again.
class StaleBanner extends StatelessWidget {
  final LinkController link;
  final AppSettings settings;
  const StaleBanner({super.key, required this.link, required this.settings});

  @override
  Widget build(BuildContext context) {
    final m = link.monitor;
    final status = m.status;
    if (status != LinkStatus.stale && status != LinkStatus.lost) return const SizedBox.shrink();
    final lost = status == LinkStatus.lost;
    final sinceMs = m.sinceLastMs ?? 0;
    final seconds = (sinceMs / 1000).floor();
    final color = lost ? VxColors.danger : VxColors.warning;
    final canHide = sinceMs >= warningHideAfterMs;

    if (canHide && (link.warningDismissed || settings.autoHideWarning)) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
          child: Text(
            'No link ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.black),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      color: color,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(children: [
        Expanded(
          child: Text(
            '${lost ? 'LOST' : 'STALE'}: no packet for $seconds s',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.black),
          ),
        ),
        if (canHide)
          TextButton.icon(
            key: const Key('dismissWarning'),
            onPressed: link.dismissWarning,
            icon: const Icon(Icons.close, color: Colors.black),
            label: const Text('Dismiss', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }
}

class HudPanel extends StatelessWidget {
  final LinkController link;
  final AppSettings settings;
  final Projections? projections;
  const HudPanel({super.key, required this.link, required this.settings, this.projections});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([link, settings, projections]),
      builder: (context, _) {
        final frame = link.monitor.latest;
        if (frame == null) {
          final text = Theme.of(context).textTheme;
          final vx = context.vx;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Icon(Icons.rocket_launch, size: 72, color: vx.accent),
              const SizedBox(height: 12),
              Text('Waiting for a rocket', style: text.headlineMedium),
              const SizedBox(height: 12),
              Text(
                '1. At the field, join the ground node\'s Wi-Fi. To practise, run the simulator.\n'
                '2. Pick Ground node or Simulator in the Connection box.\n'
                '3. Press Connect. Live numbers appear here within a second of each packet.',
                style: text.bodyLarge?.copyWith(color: vx.secondary),
              ),
            ]),
          );
        }
        final p = frame.packet;
        final status = link.monitor.status;
        final old = status != LinkStatus.live;
        final feet = settings.useFeet;
        String alt(double m) => feet ? '${(m * feetPerMeter).toStringAsFixed(0)} ft' : '${m.toStringAsFixed(1)} m';
        String altSmall(double m) =>
            feet ? '${m.toStringAsFixed(1)} m' : '${(m * feetPerMeter).toStringAsFixed(0)} ft';
        final noFix = p.fixType == fixNone;
        final fixWord = switch (p.fixType) { 1 => '2D', 2 => '3D', 3 => '3D+', _ => 'NONE' };

        final tiles = <Widget>[
          _Tile(label: 'ALTITUDE (above pad)', value: alt(p.baroAltM), sub: altSmall(p.baroAltM), old: old),
          _Tile(label: 'MAX ALTITUDE', value: alt(link.maxAltM), sub: altSmall(link.maxAltM), old: old),
          _Tile(label: 'VERTICAL SPEED', value: '${p.vspeedMs.toStringAsFixed(1)} m/s', old: old),
          _Tile(label: 'PHASE', value: phaseWord(p.phase), borderColor: phaseColor(context.vx, p.phase), old: old),
          _Tile(
            label: 'GPS',
            value: noFix ? 'NO GPS FIX' : '$fixWord fix',
            sub: '${p.sats} satellites',
            alertColor: noFix ? VxColors.warning : null,
            old: old,
          ),
          _Tile(
            label: 'BATTERY',
            value: '${p.batteryV.toStringAsFixed(2)} V',
            sub: p.lowBattery ? 'LOW BATTERY' : null,
            alertColor: p.lowBattery ? VxColors.warning : null,
            old: old,
          ),
          _Tile(label: 'SIGNAL', value: '${frame.rssiDbm} dBm', sub: 'SNR ${frame.snrDb} dB', old: old),
          _Tile(
            label: 'SINCE LAST PACKET',
            value: formatAge(link.monitor.sinceLastMs),
            alertColor: switch (status) {
              LinkStatus.stale => VxColors.warning,
              LinkStatus.lost => VxColors.danger,
              _ => null,
            },
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const Spacer(),
              Text('Feet', style: Theme.of(context).textTheme.bodyMedium),
              Switch(key: const Key('feet'), value: feet, onChanged: (v) => settings.useFeet = v),
            ]),
            LayoutBuilder(builder: (context, c) {
              final columns = c.maxWidth >= 560 ? 2 : 1;
              final w = (c.maxWidth - 12 * (columns - 1)) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [for (final t in tiles) SizedBox(width: w, child: t)],
              );
            }),
            if (projections != null) LiveProjectionPanel(link: link, projections: projections!),
          ],
        );
      },
    );
  }
}

/// One HUD number. Old ("last known") and alert tiles use the fixed safety
/// look (dark panel, amber or red) so they read the same in every theme; the big
/// live numbers use the theme's main text colour.
class _Tile extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;

  /// A fixed safety colour (NO GPS FIX, LOW BATTERY, stale or lost link).
  final Color? alertColor;

  /// A theme colour for the border (the phase).
  final Color? borderColor;
  final bool old;
  const _Tile({required this.label, required this.value, this.sub, this.alertColor, this.borderColor, this.old = false});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vx = context.vx;
    final fixed = old || alertColor != null;
    final valueColor = old ? VxColors.staleText : (alertColor ?? vx.text);
    final subColor = old ? VxColors.staleText : (alertColor ?? vx.secondary);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fixed ? VxColors.alertSurface : vx.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: old ? VxColors.warning : (alertColor ?? borderColor ?? vx.outline), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Text(label, style: text.bodyMedium?.copyWith(color: fixed ? VxColors.staleText : vx.secondary))),
            if (old)
              Text('last known', style: text.bodyMedium?.copyWith(color: VxColors.warning)),
          ]),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: text.displayMedium?.copyWith(color: valueColor)),
          ),
          if (sub != null) Text(sub!, style: text.bodyLarge?.copyWith(color: subColor)),
        ],
      ),
    );
  }
}
