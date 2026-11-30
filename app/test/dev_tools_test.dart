import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector/link/replay_link.dart';
import 'package:vector/main.dart';
import 'package:vector/maps/map_pack.dart';
import 'package:vector/openrocket/projection.dart';
import 'package:vector/protocol/flight_stats.dart';
import 'package:vector/protocol/navigation.dart';
import 'package:vector/protocol/packet.dart';
import 'package:vector/screens/dev_tools_screen.dart';
import 'package:vector/sim/simulated_flight.dart';
import 'package:vector/theme.dart';

import 'app_test.dart' show testServices;

class FakeBundle extends CachingAssetBundle {
  final Map<String, String> files;
  FakeBundle(this.files);
  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}

void main() {
  final csv = File('test/fixtures/openrocket_real.csv').readAsBytesSync();
  final proj = parseOpenRocketCsv(csv, name: 'Journey 75');

  test('the bundled sample flight is the contract file, byte for byte', () {
    expect(File('assets/sim/sample_flight.hex').readAsStringSync(),
        File('../protocol/sample_flight.hex').readAsStringSync());
  });

  test('a simulated flight follows the OpenRocket file', () {
    final frames = simulateFromProjection(proj, padLat: hearneLat, padLon: hearneLon);
    final packets = [for (final f in frames) f.packet];
    // 10 pad seconds, 0..81 s of flight and landing, 6 more landed packets.
    expect(packets.length, 10 + 81 + 6 + 1);
    for (var i = 1; i < packets.length; i++) {
      expect(packets[i].seq, packets[i - 1].seq + 1);
      expect(packets[i].timeMs - packets[i - 1].timeMs, 1000);
      expect(packets[i].phase.index, greaterThanOrEqualTo(packets[i - 1].phase.index), reason: 'phase went back');
    }
    expect({for (final p in packets) p.phase}, Phase.values.toSet());
    expect(packets.where((p) => p.phase == Phase.apogee).length, 1);

    final stats = computeStats(packets);
    expect(stats.apogeeM, closeTo(852.6, 2)); // sampled once a second, apogee at 10.841 s
    expect(stats.timeToApogeeS, 11);

    // No fix from ignition to 1.5 s after burnout (2.398 s): the last position is repeated.
    final launch = packets.indexWhere((p) => p.phase == Phase.boost);
    for (var i = launch; i <= launch + 3; i++) {
      expect(packets[i].fixType, fixNone);
      expect(packets[i].sats, 0);
      expect(packets[i].latE7, packets[launch - 1].latE7);
    }
    expect(packets[launch + 4].fixType, fix3d);

    // Lands where OpenRocket says: 160.7 m toward the west.
    final last = packets.last;
    expect(haversineM(hearneLat, hearneLon, last.latDeg, last.lonDeg), closeTo(160.7, 1));
    expect(bearingDeg(hearneLat, hearneLon, last.latDeg, last.lonDeg), closeTo(270, 1));
    expect(packets.first.latDeg, closeTo(hearneLat, 1e-6));
  });

  testWidgets('Dev tools starts the sample flight and an OpenRocket simulation, marked as simulations',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1400));
    final played = <ReplayLink>[];
    List<int>? pick = csv;
    await tester.pumpWidget(MaterialApp(
      theme: buildVectorTheme(),
      home: DevToolsScreen(
        onPlay: (s) async => played.add(s),
        pickFile: () async => pick == null ? null : (pick, 'journey.csv'),
        bundle: FakeBundle({'assets/sim/sample_flight.hex': File('../protocol/sample_flight.hex').readAsStringSync()}),
      ),
    ));
    await tester.tap(find.byKey(const Key('startSample')));
    await tester.pump();
    expect(played.single.simulated, isTrue);
    expect(played.single.isReplay, isTrue); // never recorded
    expect(played.single.length, 178);

    await tester.tap(find.byKey(const Key('simulateCsv')));
    await tester.pump();
    expect(played.last.name, 'journey.csv');
    expect(played.last.projection, isNotNull);
    expect(played.last.simulated, isTrue);

    pick = utf8.encode('not,an,openrocket,file\n1,2,3,4\n');
    await tester.tap(find.byKey(const Key('simulateCsv')));
    await tester.pump();
    expect(played.length, 2);
    expect(find.byKey(const Key('devError')), findsOneWidget);
  });

  testWidgets('from Pre-flight, a simulation plays on the HUD under a SIMULATION bar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 4000));
    final s = testServices();
    await tester.pumpWidget(VectorApp(services: s));
    await tester.tap(find.text('Pre-flight'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('openDevTools')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('startSample')));
    // The real asset load: wait until the simulation is playing (up to 10 s).
    for (var i = 0; i < 200 && !s.link.isActive; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pump();
    expect(find.text('SIMULATION: Sample flight'), findsOneWidget);
    expect(find.text('Stop simulation'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(s.link.monitor.frameCount, greaterThan(0));
    expect(s.recorder.recording, isFalse);
    await tester.tap(find.text('Stop simulation'));
    for (var i = 0; i < 200 && s.link.isActive; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50))); // let the stop finish
    }
    await tester.pump();
    expect(s.link.isActive, isFalse);
    expect(find.text('SIMULATION: Sample flight'), findsNothing);
    s.link.dispose();
  });
}
