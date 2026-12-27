import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class Surah {
  Surah.fromJson(Map<String, dynamic> j)
    : number = j['n'],
      name = j['nama'],
      arabicName = j['ar'],
      meaning = j['arti'],
      english = j['en'],
      isMeccan = j['mekah'],
      ayahCount = j['ayat'];

  final int number, ayahCount;
  final String name, arabicName, meaning, english;
  final bool isMeccan;

  String get place => isMeccan ? 'Makkiyah' : 'Madaniyah';

  /// Al-Fatihah sudah memuat basmalah sebagai ayat 1, At-Taubah tidak diawali basmalah.
  bool get opensWithBasmalah => number != 1 && number != 9;
}

/// Alamat satu ayat, misalnya 2:255.
@immutable
class AyahRef implements Comparable<AyahRef> {
  const AyahRef(this.surah, this.ayah);

  static AyahRef? parse(String s) {
    final m = RegExp(r'^(\d+):(\d+)$').firstMatch(s);
    return m == null ? null : AyahRef(int.parse(m[1]!), int.parse(m[2]!));
  }

  final int surah, ayah;

  @override
  int compareTo(AyahRef other) => surah != other.surah ? surah - other.surah : ayah - other.ayah;

  @override
  bool operator ==(Object other) => other is AyahRef && other.surah == surah && other.ayah == ayah;

  @override
  int get hashCode => surah * 1000 + ayah;

  @override
  String toString() => '$surah:$ayah';
}

/// Satu potong halaman mushaf di dalam sebuah surah.
class PagePart {
  const PagePart(this.page, this.from, this.to);
  final int page, from, to;
}

/// Semua teks dibaca dari berkas di aplikasi, jadi tetap terbuka tanpa internet.
class Quran {
  Quran._(this.surahs, this.juz, this.pages, this._arabic, this._indonesian);

  final List<Surah> surahs;
  final List<AyahRef> juz, pages;
  final List<List<String>> _arabic, _indonesian;
  List<List<String>>? _english, _latin;

  static Future<Quran> load() async {
    final r = await Future.wait([
      rootBundle.loadString('assets/data/surah.json'),
      rootBundle.loadString('assets/data/arab.json'),
      rootBundle.loadString('assets/data/id.json'),
    ]);
    final meta = jsonDecode(r[0]) as Map<String, dynamic>;
    List<AyahRef> refs(String k) => [for (final e in meta[k] as List) AyahRef(e[0], e[1])];
    return Quran._(
      [for (final e in meta['surah'] as List) Surah.fromJson(e)],
      refs('juz'),
      refs('halaman'),
      _table(r[1]),
      _table(r[2]),
    );
  }

  static List<List<String>> _table(String s) => [for (final e in jsonDecode(s) as List) List<String>.from(e)];

  Future<void> loadEnglish() async => _english ??= _table(await rootBundle.loadString('assets/data/en.json'));
  Future<void> loadLatin() async => _latin ??= _table(await rootBundle.loadString('assets/data/latin.json'));

  Surah surah(int n) => surahs[n - 1];
  String arabic(AyahRef r) => _arabic[r.surah - 1][r.ayah - 1];
  String get basmalah => _arabic[0][0];
  String? latin(AyahRef r) => _latin?[r.surah - 1][r.ayah - 1];
  String? translation(AyahRef r, String lang) => switch (lang) {
    'id' => _indonesian[r.surah - 1][r.ayah - 1],
    'en' => _english?[r.surah - 1][r.ayah - 1],
    _ => null,
  };

  bool has(AyahRef r) => r.surah >= 1 && r.surah <= 114 && r.ayah >= 1 && r.ayah <= surah(r.surah).ayahCount;
  int juzOf(AyahRef r) => juz.lastIndexWhere((j) => j.compareTo(r) <= 0) + 1;
  int pageOf(AyahRef r) => pages.lastIndexWhere((p) => p.compareTo(r) <= 0) + 1;

  List<PagePart> partsOf(int number) {
    final n = surah(number).ayahCount, out = <PagePart>[];
    var from = 1;
    while (from <= n) {
      final page = pageOf(AyahRef(number, from));
      final next = page < pages.length ? pages[page] : const AyahRef(115, 1);
      final to = next.surah == number ? next.ayah - 1 : n;
      out.add(PagePart(page, from, to));
      from = to + 1;
    }
    return out;
  }

  /// Menyamakan ejaan supaya "albaqoroh", "Al Baqarah", dan "al-baqarah" ketemu surah yang sama.
  static String fold(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]'), '')
      .replaceAll('q', 'k')
      .replaceAll('oo', 'u')
      .replaceAll('o', 'a')
      .replaceAll(RegExp(r'sy|sh|ts|th'), 's')
      .replaceAll(RegExp(r'dz|dh|zh'), 'z')
      .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!)
      .replaceAll(RegExp(r'h$'), '');

  List<Surah> findSurahs(String q) {
    final f = fold(q), n = int.tryParse(q.trim()), low = q.trim().toLowerCase();
    if (f.isEmpty && n == null) return surahs;
    return [
      for (final s in surahs)
        if (n != null
            ? s.number == n
            : fold(s.name).contains(f) ||
                  s.meaning.toLowerCase().contains(low) ||
                  s.english.toLowerCase().contains(low))
          s,
    ];
  }

  /// "2:255", "2 255", atau "baqarah 255".
  AyahRef? findRef(String q) {
    final m = RegExp(r'^\s*(.+?)[\s:]+(\d+)\s*$').firstMatch(q);
    if (m == null) return null;
    final s = int.tryParse(m[1]!) ?? findSurahs(m[1]!).firstOrNull?.number;
    if (s == null) return null;
    final r = AyahRef(s, int.parse(m[2]!));
    return has(r) ? r : null;
  }

  List<AyahRef> findAyahs(String q, String lang, {int limit = 60}) {
    final low = q.trim().toLowerCase(), t = lang == 'en' && _english != null ? _english! : _indonesian;
    if (low.length < 3) return const [];
    final out = <AyahRef>[];
    for (var s = 0; s < 114; s++) {
      for (var a = 0; a < t[s].length; a++) {
        if (t[s][a].toLowerCase().contains(low)) {
          out.add(AyahRef(s + 1, a + 1));
          if (out.length == limit) return out;
        }
      }
    }
    return out;
  }
}

String arabicDigits(int n) => String.fromCharCodes('$n'.codeUnits.map((c) => c - 48 + 0x660));
