import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/quran.dart';

enum Scene { subuh, siang, senja, malam }

/// Pengaturan, tanda baca, dan ayat tersimpan. Semuanya tinggal di perangkat.
class AppState extends ChangeNotifier {
  AppState(this.quran, this._p)
    : mode = ThemeMode.values[_p.getInt('mode') ?? 0],
      arabicSize = _p.getDouble('arab') ?? 30,
      textSize = _p.getDouble('teks') ?? 16,
      lang = _p.getString('bahasa') ?? 'id',
      latin = _p.getBool('latin') ?? false,
      mushaf = _p.getBool('mushaf') ?? false,
      reciter = _p.getInt('qari') ?? 1,
      _scene = _p.getInt('suasana') ?? -1,
      last = AyahRef.parse(_p.getString('terakhir') ?? ''),
      _saved = [for (final s in _p.getStringList('simpan') ?? const <String>[]) ?AyahRef.parse(s)];

  static Future<AppState> load() async {
    final r = await Future.wait([Quran.load(), SharedPreferences.getInstance()]);
    final s = AppState(r[0] as Quran, r[1] as SharedPreferences);
    if (s.lang == 'en') await s.quran.loadEnglish();
    if (s.latin) await s.quran.loadLatin();
    return s;
  }

  final Quran quran;
  final SharedPreferences _p;

  ThemeMode mode;
  double arabicSize, textSize;
  String lang;
  bool latin, mushaf;
  int reciter, _scene;
  AyahRef? last;
  final List<AyahRef> _saved;

  List<AyahRef> get saved => List.unmodifiable(_saved.reversed);
  bool isSaved(AyahRef r) => _saved.contains(r);

  /// -1 berarti mengikuti jam di perangkat.
  int get sceneSetting => _scene;
  Scene get scene => _scene >= 0 ? Scene.values[_scene] : sceneAt(DateTime.now());

  static Scene sceneAt(DateTime t) => switch (t.hour) {
    >= 4 && < 7 => Scene.subuh,
    >= 7 && < 15 => Scene.siang,
    >= 15 && < 18 => Scene.senja,
    _ => Scene.malam,
  };

  void toggleSaved(AyahRef r) {
    _saved.contains(r) ? _saved.remove(r) : _saved.add(r);
    _p.setStringList('simpan', [for (final e in _saved) '$e']);
    notifyListeners();
  }

  /// Dipanggil saat menggulir, jadi tidak memberi tahu pendengar kecuali halamannya ditutup.
  void markRead(AyahRef r) {
    if (r == last) return;
    last = r;
    _p.setString('terakhir', '$r');
  }

  void refresh() => notifyListeners();

  void setMode(ThemeMode v) => _set(() => mode = v, () => _p.setInt('mode', v.index));
  void setArabicSize(double v) => _set(() => arabicSize = v, () => _p.setDouble('arab', v));
  void setTextSize(double v) => _set(() => textSize = v, () => _p.setDouble('teks', v));
  void setMushaf(bool v) => _set(() => mushaf = v, () => _p.setBool('mushaf', v));
  void setReciter(int v) => _set(() => reciter = v, () => _p.setInt('qari', v));
  void setScene(int v) => _set(() => _scene = v, () => _p.setInt('suasana', v));

  Future<void> setLang(String v) async {
    if (v == 'en') await quran.loadEnglish();
    _set(() => lang = v, () => _p.setString('bahasa', v));
  }

  Future<void> setLatin(bool v) async {
    if (v) await quran.loadLatin();
    _set(() => latin = v, () => _p.setBool('latin', v));
  }

  void _set(VoidCallback change, FutureOr<void> Function() save) {
    change();
    save();
    notifyListeners();
  }
}
