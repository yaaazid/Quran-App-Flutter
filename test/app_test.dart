import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_2025/main.dart';
import 'package:quran_app_2025/models/quran.dart';
import 'package:quran_app_2025/services/app_state.dart';
import 'package:quran_app_2025/services/recitation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Membuka aplikasi pada ukuran layar tertentu.
Future<AppState> open(WidgetTester t, Size size, {Map<String, Object> saved = const {}}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  // tidak ada pemutar suara di lingkungan tes
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('com.ryanheise.just_audio.methods'),
    (_) async => <Object?, Object?>{},
  );
  SharedPreferences.setMockInitialValues(saved);
  final state = (await t.runAsync(AppState.load))!;
  await t.pumpWidget(QuranApp(state: state, audio: Recitation()));
  await t.pump(const Duration(seconds: 1));
  return state;
}

void main() {
  for (final size in const [Size(360, 640), Size(390, 844), Size(844, 390), Size(820, 1180), Size(1440, 900)]) {
    testWidgets('beranda dan halaman baca muat di ${size.width.round()}x${size.height.round()}', (t) async {
      await open(t, size, saved: {'terakhir': '2:255', 'latin': true});
      expect(find.text('Lanjut membaca'), findsOneWidget);
      await t.tap(find.text('Lanjut membaca'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Salin'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('simpan ayat, lalu muncul di tab Tersimpan', (t) async {
    final s = await open(t, const Size(1440, 900), saved: {'terakhir': '112:2'});
    await t.tap(find.text('Lanjut membaca'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Simpan'));
    await t.pump();
    expect(s.isSaved(const AyahRef(112, 2)), isTrue);
    await t.tap(find.text('Tersimpan').first);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Al-Ikhlas, ayat 2'), findsOneWidget);
  });
}
