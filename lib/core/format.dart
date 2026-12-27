const dayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const monthNames = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String _pad(int n) => '$n'.padLeft(2, '0');

String clock(DateTime t) => '${_pad(t.hour)}.${_pad(t.minute)}';
String clockOf(int minutes) => '${_pad(minutes ~/ 60)}.${_pad(minutes % 60)}';
int minuteOf(DateTime t) => t.hour * 60 + t.minute;

DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);
String dateKey(DateTime t) => '${t.year}${_pad(t.month)}${_pad(t.day)}';
bool sameDay(DateTime a, DateTime b) => dateKey(a) == dateKey(b);
String longDate(DateTime t) => '${dayNames[t.weekday - 1]}, ${t.day} ${monthNames[t.month - 1]}';

/// "8 jam 5 menit"
String span(int m) => m < 60 ? '$m menit' : '${m ~/ 60} jam${m % 60 == 0 ? '' : ' ${m % 60} menit'}';

/// "24 m" atau "12,4 km"
String metres(double m) => m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
