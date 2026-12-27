import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/scope.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'widgets/backdrop.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Outfit'], await rootBundle.loadString('assets/fonts/OFL-Outfit.txt'));
  });
  final state = AppState(await SharedPreferences.getInstance());
  runApp(HadirinApp(state: state));
  await state.restore();
}

class HadirinApp extends StatelessWidget {
  const HadirinApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: Builder(
      builder: (context) => MaterialApp(
        title: 'Hadirin',
        debugShowCheckedModeBanner: false,
        themeMode: context.app.mode,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const _Root(),
      ),
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return AnimatedSwitcher(
      duration: context.ms(600),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: !app.ready
          ? const Scaffold(body: Backdrop(child: SizedBox.expand()))
          : app.profile == null
          ? const WelcomeScreen()
          : const HomeScreen(),
    );
  }
}
