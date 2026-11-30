import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../link/replay_link.dart';
import '../maps/map_pack.dart';
import '../openrocket/projection.dart';
import '../openrocket/projection_store.dart';
import '../protocol/flight_file.dart';
import '../sim/simulated_flight.dart';
import '../theme.dart';
import 'projection_widgets.dart';

/// Settings, Dev tools: start a pretend flight inside the app, from the
/// built-in sample or from an OpenRocket CSV. It plays through the same screens
/// as a real flight, marked SIMULATION, and is never saved.
class DevToolsScreen extends StatefulWidget {
  final Projections? projections;
  final Future<void> Function(ReplayLink source) onPlay;

  /// Tests pass a fake file picker and asset bundle.
  final Future<(List<int>, String)?> Function()? pickFile;
  final AssetBundle? bundle;
  const DevToolsScreen({super.key, required this.onPlay, this.projections, this.pickFile, this.bundle});

  @override
  State<DevToolsScreen> createState() => _DevToolsScreenState();
}

class _DevToolsScreenState extends State<DevToolsScreen> {
  String? _error;

  Future<void> _sample() async {
    try {
      final hex = await (widget.bundle ?? rootBundle).loadString('assets/sim/sample_flight.hex');
      await widget.onPlay(ReplayLink(parseHexFlight(hex), name: 'Sample flight', speed: 5, simulated: true));
    } catch (e) {
      setState(() => _error = 'Could not load the sample flight: $e');
    }
  }

  Future<void> _fromProjection(Projection p) async {
    try {
      final frames = simulateFromProjection(p, padLat: hearneLat, padLon: hearneLon);
      await widget.onPlay(ReplayLink(frames, name: p.name, speed: 5, simulated: true, projection: p));
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _fromCsv() async {
    try {
      final picked = await (widget.pickFile ?? ProjectionCard.systemPicker)();
      if (picked == null) return;
      await _fromProjection(parseOpenRocketCsv(picked.$1, name: picked.$2));
    } on OpenRocketFormatException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not open that file: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vx = context.vx;
    final dim = text.bodyMedium?.copyWith(color: vx.secondary);
    final imported = widget.projections?.items ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Dev tools')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Practice and testing. A simulation plays on every screen like a real flight, marked SIMULATION at the '
            'top. It is not saved to History and nothing is sent anywhere.', style: text.bodyLarge),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, key: const Key('devError'), style: text.bodyLarge?.copyWith(color: vx.warning)),
          ),
        const SizedBox(height: 16),
        Card(
          color: vx.surface,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Sample flight', style: text.titleLarge),
              Text('The standard test flight: about 950 m up, lands about 620 m east-northeast of the pad. The same '
                  'flight the Python simulator sends.', style: dim),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const Key('startSample'),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start sample flight'),
                  onPressed: _sample,
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: vx.surface,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('From an OpenRocket simulation', style: text.titleLarge),
              Text('Pick an OpenRocket CSV export and watch that flight as if a tracker were sending it: launched from '
                  "Hearne airport, GPS lost during the motor burn, drifting to OpenRocket's landing spot. The HUD "
                  'compares it with the same simulation, so it stays ON PREDICTION.', style: dim),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const Key('simulateCsv'),
                  icon: const Icon(Icons.file_open),
                  label: const Text('Choose a CSV and start'),
                  onPressed: _fromCsv,
                ),
              ),
              if (imported.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Or one you already imported:', style: dim),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in imported)
                    OutlinedButton(onPressed: () => _fromProjection(s.projection), child: Text(s.name)),
                ]),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Text('To test the real Wi-Fi connection on a computer instead, run the Python simulator from the Vector folder '
            '(python sim/simulate.py --speed 10) and press Connect with Simulator picked.', style: dim),
      ]),
    );
  }
}
