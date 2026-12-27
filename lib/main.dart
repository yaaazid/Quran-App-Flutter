import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/scope.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/reader_screen.dart';
import 'services/app_state.dart';
import 'services/recitation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final f in ['ScheherazadeNew', 'PlusJakartaSans']) {
      yield LicenseEntryWithLineBreaks([f], await rootBundle.loadString('assets/fonts/OFL-$f.txt'));
    }
  });
  runApp(QuranApp(state: await AppState.load(), audio: Recitation()));
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key, required this.state, required this.audio});

  final AppState state;
  final Recitation audio;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: AudioScope(
      audio: audio,
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'Al-Quran',
          debugShowCheckedModeBanner: false,
          themeMode: context.app.mode,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          onGenerateRoute: (s) {
            final n = int.tryParse(RegExp(r'^/surah-(\d+)$').firstMatch(s.name ?? '')?[1] ?? '');
            if (n != null && n >= 1 && n <= 114) {
              return ReaderRoute(surah: n, ayah: s.arguments as int? ?? 1, settings: s);
            }
            return MaterialPageRoute(settings: s, builder: (_) => const HomeScreen());
          },
        ),
      ),
    ),
  );
}
