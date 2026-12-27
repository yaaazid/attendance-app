import 'dart:math';

/// Satu kali pembacaan kamera.
class FaceReading {
  const FaceReading({this.count = 0, this.x = .5, this.y = .5, this.height = 0, this.turn = 0});

  /// Jumlah wajah, titik tengah dan tinggi wajah terbesar (0..1 dari gambar).
  final int count;
  final double x, y, height;

  /// -1..1, positif saat orangnya menoleh ke kirinya sendiri.
  final double turn;
}

enum LiveStep { cari, lurus, toleh, balik, kembali, selesai }

/// Membedakan orang di depan kamera dari foto: orangnya diminta menoleh ke dua arah
/// dengan urutan acak. Wajah di foto datar tidak berubah bentuk walau fotonya digerakkan.
class Liveness {
  Liveness({bool? leftFirst, this.knowsSide = true}) : leftFirst = leftFirst ?? Random().nextBool();

  final bool leftFirst;

  /// Sebagian kamera ponsel mencerminkan gambarnya. Untuk itu tolehan pertama boleh ke mana saja,
  /// tapi tolehan kedua tetap harus berlawanan.
  final bool knowsSide;

  static const turned = .33, straight = .15;

  LiveStep step = LiveStep.cari;
  int _steady = 0, _lost = 0;
  double _first = 0;

  /// Arah yang sedang diminta: 1 kiri, -1 kanan, 0 lurus.
  int get wanted => switch (step) {
    LiveStep.toleh => leftFirst ? 1 : -1,
    LiveStep.balik => leftFirst ? -1 : 1,
    _ => 0,
  };

  double get progress => step.index / LiveStep.selesai.index;

  String hint = 'Hadapkan wajahmu ke kamera';

  void _to(LiveStep s) {
    step = s;
    _steady = 0;
  }

  /// Mengembalikan true saat langkahnya maju.
  bool feed(FaceReading r) {
    if (step == LiveStep.selesai) return false;
    if (r.count != 1) {
      hint = r.count > 1 ? 'Cukup satu orang di depan kamera' : 'Hadapkan wajahmu ke kamera';
      // hilang sebentar saat menoleh masih wajar, tapi kalau lama atau berganti orang harus mengulang
      if (r.count > 1 || ++_lost > 6) _to(LiveStep.cari);
      return false;
    }
    _lost = 0;
    final before = step;
    switch (step) {
      case LiveStep.cari || LiveStep.lurus:
        final ok = r.height > .24 && r.height < .8 && (r.x - .5).abs() < .2 && (r.y - .5).abs() < .24;
        if (!ok) {
          step = LiveStep.cari;
          _steady = 0;
          hint = r.height <= .24
              ? 'Dekatkan wajahmu sedikit'
              : r.height >= .8
              ? 'Mundur sedikit'
              : 'Geser wajahmu ke tengah';
          break;
        }
        step = LiveStep.lurus;
        hint = 'Tahan, lihat lurus ke kamera';
        _steady = r.turn.abs() < straight ? _steady + 1 : 0;
        if (_steady >= 3) _to(LiveStep.toleh);
      case LiveStep.toleh:
        final hit = knowsSide ? r.turn * wanted > turned : r.turn.abs() > turned;
        if (hit) {
          _first = r.turn.sign;
          _to(LiveStep.balik);
        }
      case LiveStep.balik:
        if (r.turn * -_first > turned) _to(LiveStep.kembali);
      case LiveStep.kembali:
        _steady = r.turn.abs() < straight ? _steady + 1 : 0;
        if (_steady >= 2) _to(LiveStep.selesai);
      case LiveStep.selesai:
        break;
    }
    if (wanted != 0) {
      hint = knowsSide
          ? 'Toleh pelan ke ${wanted > 0 ? 'kiri' : 'kanan'}'
          : (step == LiveStep.toleh ? 'Toleh pelan ke satu sisi' : 'Sekarang ke sisi satunya');
    } else if (step == LiveStep.kembali) {
      hint = 'Kembali lihat ke depan';
    } else if (step == LiveStep.selesai) {
      hint = 'Pas, tahan sebentar';
    }
    return step.index > before.index;
  }
}

/// Jarak dua ciri wajah. Makin kecil makin mirip.
double faceDistance(List<double> a, List<double> b) {
  if (a.length != b.length || a.isEmpty) return double.infinity;
  var s = 0.0;
  for (var i = 0; i < a.length; i++) {
    s += (a[i] - b[i]) * (a[i] - b[i]);
  }
  return sqrt(s);
}
