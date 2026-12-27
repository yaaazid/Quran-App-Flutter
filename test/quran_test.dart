import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_2025/models/quran.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Quran q;
  setUpAll(() async {
    q = await Quran.load();
    await q.loadEnglish();
    await q.loadLatin();
  });

  test('114 surah dan 6236 ayat, semuanya punya teks dan terjemahan', () {
    expect(q.surahs.length, 114);
    var n = 0;
    for (final s in q.surahs) {
      for (var a = 1; a <= s.ayahCount; a++) {
        final r = AyahRef(s.number, a);
        for (final t in [q.arabic(r), q.translation(r, 'id'), q.translation(r, 'en'), q.latin(r)]) {
          expect(t, isNotNull, reason: '$r');
          expect(t!.trim(), isNotEmpty, reason: '$r');
        }
        n++;
      }
    }
    expect(n, 6236);
  });

  test('juz dan halaman mushaf', () {
    expect(q.juz.length, 30);
    expect(q.pages.length, 604);
    expect(q.juzOf(const AyahRef(1, 1)), 1);
    expect(q.juzOf(const AyahRef(2, 141)), 1);
    expect(q.juzOf(const AyahRef(2, 142)), 2);
    expect(q.juzOf(const AyahRef(114, 6)), 30);
    expect(q.pageOf(const AyahRef(2, 255)), 42);
    for (final s in q.surahs) {
      final p = q.partsOf(s.number);
      expect(p.first.from, 1);
      expect(p.last.to, s.ayahCount);
      for (var i = 1; i < p.length; i++) {
        expect(p[i].from, p[i - 1].to + 1);
      }
    }
  });

  test('pencarian memaklumi ejaan yang berbeda', () {
    for (final t in ['Al-Baqarah', 'albaqoroh', 'al baqarah', 'sapi betina', 'the cow']) {
      expect(q.findSurahs(t).first.number, 2, reason: t);
    }
    expect(q.findSurahs('yasin').first.number, 36);
    expect(q.findSurahs('36').single.number, 36);
    expect(q.findRef('2:255'), const AyahRef(2, 255));
    expect(q.findRef('baqarah 255'), const AyahRef(2, 255));
    expect(q.findRef('2:900'), isNull);
    expect(q.findAyahs('sabar', 'id'), contains(const AyahRef(2, 153)));
  });
}
