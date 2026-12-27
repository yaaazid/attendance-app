import '../core/format.dart';
import 'office.dart';

enum ClockType {
  masuk('clock-in', 'Masuk'),
  pulang('clock-out', 'Pulang');

  const ClockType(this.code, this.label);

  /// Yang tertulis di database; "clock-in" sama dengan versi lama.
  final String code;
  final String label;

  static ClockType of(String? c) => c == pulang.code ? pulang : masuk;
}

class Attendance {
  const Attendance({
    required this.type,
    required this.time,
    required this.lat,
    required this.lng,
    required this.distance,
    this.sample = false,
  });

  final ClockType type;
  final DateTime time;
  final double lat, lng, distance;

  /// Riwayat contoh di mode coba.
  final bool sample;

  Map<String, dynamic> toJson() => {
    'type': type.code,
    'time': time.millisecondsSinceEpoch,
    'lat': lat,
    'lng': lng,
    'distance': distance,
    if (sample) 'sample': true,
  };

  factory Attendance.fromJson(Map<String, dynamic> m) => Attendance(
    type: ClockType.of(m['type'] as String?),
    time: DateTime.fromMillisecondsSinceEpoch(m['time'] as int),
    lat: (m['lat'] as num).toDouble(),
    lng: (m['lng'] as num).toDouble(),
    distance: (m['distance'] as num).toDouble(),
    sample: m['sample'] == true,
  );
}

/// Satu hari: masuk paling awal dan pulang paling akhir.
class WorkDay {
  WorkDay(this.date, this.clockIn, this.clockOut);

  final DateTime date;
  final Attendance? clockIn, clockOut;

  int minutes([DateTime? now]) {
    final a = clockIn?.time, b = clockOut?.time ?? (now != null && sameDay(now, date) ? now : null);
    return a == null || b == null ? 0 : b.difference(a).inMinutes.clamp(0, 1440);
  }

  /// Terlambat berapa menit. Lima menit pertama tidak dihitung.
  int late(Office o) {
    final a = clockIn;
    if (a == null) return 0;
    final m = minuteOf(a.time) - o.start;
    return m > 5 ? m : 0;
  }

  static Map<String, WorkDay> group(Iterable<Attendance> all) {
    final byDay = <String, List<Attendance>>{};
    for (final a in all) {
      (byDay[dateKey(a.time)] ??= []).add(a);
    }
    return byDay.map((k, l) {
      l.sort((a, b) => a.time.compareTo(b.time));
      final ins = l.where((a) => a.type == ClockType.masuk), outs = l.where((a) => a.type == ClockType.pulang);
      return MapEntry(k, WorkDay(dateOnly(l.first.time), ins.firstOrNull, outs.lastOrNull));
    });
  }
}
