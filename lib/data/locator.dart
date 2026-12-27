import 'package:geolocator/geolocator.dart';

import 'backend.dart';

class Fix {
  const Fix(this.lat, this.lng, {this.accuracy = 10, this.mocked = false});
  final double lat, lng, accuracy;
  final bool mocked;
}

/// Lokasi perangkat, beserta alasannya kalau tidak bisa dibaca.
Future<Fix> locate() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const Failure('GPS-nya mati. Nyalakan lokasi di perangkatmu, lalu coba lagi.');
  }
  var p = await Geolocator.checkPermission();
  if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
    throw const Failure('Izin lokasinya belum diberikan. Izinkan lokasi untuk aplikasi ini, lalu coba lagi.');
  }
  try {
    final g = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, timeLimit: Duration(seconds: 20)),
    );
    return Fix(g.latitude, g.longitude, accuracy: g.accuracy, mocked: g.isMocked);
  } catch (_) {
    throw const Failure('Lokasimu belum ketemu. Coba pindah ke tempat yang lebih terbuka.');
  }
}
