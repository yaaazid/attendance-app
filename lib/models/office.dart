import 'dart:math';

/// Tempat dan jam kerja. Nama kolom coords dan radius sama dengan data versi lama.
class Office {
  const Office({
    required this.lat,
    required this.lng,
    this.radius = 100,
    this.name = 'Kantor',
    this.start = 480,
    this.end = 1020,
  });

  final double lat, lng;
  final String name;

  /// Radius dalam meter, jam dalam menit sejak tengah malam.
  final int radius, start, end;

  Office copyWith({double? lat, double? lng, int? radius, String? name, int? start, int? end}) => Office(
    lat: lat ?? this.lat,
    lng: lng ?? this.lng,
    radius: radius ?? this.radius,
    name: name ?? this.name,
    start: start ?? this.start,
    end: end ?? this.end,
  );

  /// Jarak dalam meter (haversine).
  double distanceTo(double la, double ln) {
    double r(double d) => d * pi / 180;
    final a = pow(sin(r(la - lat) / 2), 2) + cos(r(lat)) * cos(r(la)) * pow(sin(r(ln - lng) / 2), 2);
    return 2 * 6371000 * asin(min(1, sqrt(a)));
  }

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng, 'radius': radius, 'name': name, 'start': start, 'end': end};

  factory Office.fromJson(Map<String, dynamic> m) => Office(
    lat: (m['lat'] as num).toDouble(),
    lng: (m['lng'] as num).toDouble(),
    radius: (m['radius'] as num?)?.toInt() ?? 100,
    name: m['name'] as String? ?? 'Kantor',
    start: (m['start'] as num?)?.toInt() ?? 480,
    end: (m['end'] as num?)?.toInt() ?? 1020,
  );
}
