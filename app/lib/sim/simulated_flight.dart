import 'dart:math' as math;

import '../openrocket/projection.dart';
import '../protocol/packet.dart';

/// A pretend tracker flight built from an OpenRocket simulation, one packet a
/// second, shaped like the real tracker's: pad packets, boost with the GPS
/// dropout, coast, apogee, descent, then landed. For the Dev tools page only;
/// the app plays it like a replay and never saves it.
List<GroundFrame> simulateFromProjection(
  Projection p, {
  required double padLat,
  required double padLon,
  double padAltM = 87,
  int rocketId = 1,
  int padSeconds = 10,
  int landedPackets = 6,
}) {
  if (p.t.isEmpty || !(p.groundHitT > 0)) {
    throw const FormatException('This simulation has no flight to play (no ground hit).');
  }
  final burnoutT = p.burnoutT ?? _timeOfMax(p.t, p.vvel);
  // Matches the reference simulator: no fix from ignition to 1.5 s after burnout.
  final gpsBackT = burnoutT + 1.5;
  final lastT = p.groundHitT.ceil() + landedPackets;
  // OpenRocket only gives where it lands, so the rocket moves there steadily.
  final dirRad = (p.driftDirDeg ?? 0) * math.pi / 180;
  final driftM = p.driftM ?? 0;

  final frames = <GroundFrame>[];
  var lat = padLat, lon = padLon;
  var apogeeSent = false;
  var seq = 0;
  for (var t = -padSeconds; t <= lastT; t++) {
    final Phase phase;
    if (t < 0) {
      phase = Phase.pad;
    } else if (t >= p.groundHitT) {
      phase = Phase.landed;
    } else if (t < burnoutT) {
      phase = Phase.boost;
    } else if (t < p.apogeeT) {
      phase = Phase.coast;
    } else if (!apogeeSent) {
      phase = Phase.apogee;
      apogeeSent = true;
    } else {
      phase = Phase.descent;
    }

    final flying = t >= 0 && t < p.groundHitT;
    final altM = flying ? _orZero(interpolate(p.t, p.alt, t.toDouble())).clamp(0.0, 1e6) : 0.0;
    final vvelMs = flying ? _orZero(interpolate(p.t, p.vvel, t.toDouble())) : 0.0;
    final f = t <= 0 ? 0.0 : math.min(1.0, t / p.groundHitT);
    final eastM = driftM * f * math.sin(dirRad), northM = driftM * f * math.cos(dirRad);

    final noFix = t >= 0 && t < gpsBackT;
    if (!noFix) {
      // Without a fix the tracker repeats its last position, so only update with one.
      lat = padLat + northM / _earthR * 180 / math.pi;
      lon = padLon + eastM / (_earthR * math.cos(padLat * math.pi / 180)) * 180 / math.pi;
    }
    final distM = math.sqrt(eastM * eastM + northM * northM + altM * altM);
    final rssi = (-50 - 20 * math.log(math.max(distM, 10) / 10) / math.ln10).round().clamp(-120, -30);

    frames.add(GroundFrame(
      Packet(
        rocketId: rocketId,
        seq: seq++ & 0xFFFF,
        timeMs: 60000 + (t + padSeconds) * 1000,
        latE7: (lat * 1e7).round(),
        lonE7: (lon * 1e7).round(),
        gpsAltCm: ((padAltM + altM) * 100).round(),
        baroAltCm: (altM * 100).round(),
        vspeedCms: (vvelMs * 100).round().clamp(-32768, 32767),
        batteryMv: 4100 - (t + padSeconds) ~/ 30,
        sats: noFix ? 0 : 10,
        fixType: noFix ? fixNone : fix3d,
        phase: phase,
        flags: 0x01,
      ),
      rssi,
      (12 - distM / 500).round().clamp(-10, 12),
    ));
  }
  return frames;
}

const double _earthR = 6371000.0;

double _orZero(double v) => v.isNaN ? 0 : v;

double _timeOfMax(List<double> t, List<double> y) {
  var best = 0;
  for (var i = 1; i < y.length; i++) {
    if (!y[i].isNaN && (y[best].isNaN || y[i] > y[best])) best = i;
  }
  return t[best];
}
