import 'dart:math';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/scope.dart';
import '../core/theme.dart';
import '../data/backend.dart';
import '../models/office.dart';
import '../state/app_state.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/radar.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key, required this.top, required this.bottom});
  final double top, bottom;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  (double, double)? _real;
  bool _busy = false;

  Future<void> _try(Future<void> Function() f, [String? done]) async {
    setState(() => _busy = true);
    try {
      await f();
      if (mounted && done != null) toast(context, done);
    } on Failure catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _locate(AppState app) => _try(() async {
    app.simulate(null);
    final p = await app.checkPlace();
    _real = ((p.fix.lng - p.office.lng) * 111320 * cos(p.office.lat * pi / 180), (p.fix.lat - p.office.lat) * 111320);
  });

  Future<void> _moveOffice(AppState app) => _try(() async {
    app.simulate(null);
    final f = await app.whereAmI();
    await app.saveOffice(app.office!.copyWith(lat: f.lat, lng: f.lng, name: 'Kantor'));
    _real = (0, 0);
  }, 'Kantornya sekarang di posisimu');

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, p = app.profile!, o = app.office;
    final at = app.isDemo && app.simulated != null ? app.simulated : _real;
    final d = at == null ? null : sqrt(at.$1 * at.$1 + at.$2 * at.$2);
    void office(Office v) => _try(() => app.saveOffice(v));
    Widget title(String s) => Padding(
      padding: const EdgeInsets.only(top: 34, bottom: 12),
      child: Text(s, style: ui(21, w: 620, color: c.ink, ls: -.3)),
    );
    return ColoredBox(
      color: c.paper,
      child: ListView(
        padding: EdgeInsets.fromLTRB(0, widget.top, 0, widget.bottom),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width >= 980 ? 40 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ui(36, w: 640, color: c.ink, ls: -1),
                    ),
                    Text(
                      app.isDemo ? 'Mode coba, tersimpan di perangkat ini' : p.email,
                      style: ui(16.5, color: c.soft),
                    ),
                    title('Tempat kerja'),
                    if (o == null)
                      Text('Lokasi kantornya belum diatur oleh admin.', style: ui(16.5, color: c.soft))
                    else ...[
                      Container(
                        height: 250,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(30)),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Radar(office: o, at: at, onDrag: app.isDemo && app.simulated != null ? app.simulate : null),
                            Positioned(
                              left: 20,
                              top: 16,
                              right: 20,
                              child: Text(
                                d == null
                                    ? o.name
                                    : '${metres(d)} dari ${o.name}, ${d <= o.radius ? 'di dalam area' : 'di luar area'}',
                                style: ui(16.5, w: 560, color: d != null && d > o.radius ? c.warn : c.ink),
                              ),
                            ),
                            if (app.isDemo && app.simulated != null)
                              Positioned(
                                left: 20,
                                bottom: 14,
                                child: Text('Geser titiknya untuk mencoba', style: ui(15, color: c.soft)),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          PillButton(
                            'Cek posisiku',
                            _busy ? null : () => _locate(app),
                            icon: Icons.my_location_rounded,
                            color: c.card,
                            height: 48,
                          ),
                          if (app.isDemo && app.simulated == null)
                            PillButton('Posisi simulasi', () => app.simulate((31, 22)), color: c.card, height: 48),
                          if (app.canManage)
                            PillButton(
                              'Jadikan ini kantornya',
                              _busy ? null : () => _moveOffice(app),
                              color: c.card,
                              height: 48,
                            ),
                        ],
                      ),
                      if (app.canManage) ...[
                        const SizedBox(height: 14),
                        Stepper2(
                          'Batas jarak',
                          '${o.radius} m',
                          o.radius <= 25 ? null : () => office(o.copyWith(radius: o.radius - 25)),
                          o.radius >= 1000 ? null : () => office(o.copyWith(radius: o.radius + 25)),
                        ),
                        const SizedBox(height: 8),
                        Stepper2(
                          'Jam masuk',
                          clockOf(o.start),
                          o.start < 30 ? null : () => office(o.copyWith(start: o.start - 30)),
                          o.start + 90 > o.end ? null : () => office(o.copyWith(start: o.start + 30)),
                        ),
                        const SizedBox(height: 8),
                        Stepper2(
                          'Jam pulang',
                          clockOf(o.end),
                          o.end - 90 < o.start ? null : () => office(o.copyWith(end: o.end - 30)),
                          o.end > 1380 ? null : () => office(o.copyWith(end: o.end + 30)),
                        ),
                      ] else
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'Jam kerja ${clockOf(o.start)} sampai ${clockOf(o.end)}, batas ${o.radius} m.',
                            style: ui(16.5, color: c.soft),
                          ),
                        ),
                    ],
                    title('Wajah'),
                    Text(
                      p.faces.isEmpty
                          ? 'Belum ada yang terdaftar. Wajahmu didaftarkan saat absen pertama.'
                          : 'Sudah terdaftar. Yang disimpan hanya deretan angka cirinya, bukan foto.',
                      style: ui(16.5, color: c.soft, h: 1.5),
                    ),
                    if (p.faces.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      PillButton(
                        'Hapus data wajah',
                        _busy ? null : () => _try(app.forgetFaces, 'Data wajahmu sudah dihapus'),
                        icon: Icons.delete_outline_rounded,
                        color: c.card,
                        ink: c.warn,
                        height: 48,
                      ),
                    ],
                    title('Tampilan'),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Segmented(
                        items: const {
                          ThemeMode.system: 'Ikut perangkat',
                          ThemeMode.light: 'Terang',
                          ThemeMode.dark: 'Gelap',
                        },
                        value: app.mode,
                        onChanged: app.setMode,
                      ),
                    ),
                    const SizedBox(height: 34),
                    PillButton(
                      app.isDemo ? 'Keluar dan hapus data coba' : 'Keluar',
                      () => app.signOut(),
                      icon: Icons.logout_rounded,
                      color: c.card,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
