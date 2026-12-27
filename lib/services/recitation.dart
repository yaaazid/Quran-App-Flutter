import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/quran.dart';

const reciters = {
  1: 'Mishary Rashid Al-Afasy',
  2: 'Abu Bakr Al-Shatri',
  3: 'Nasser Al-Qatami',
  4: 'Yasser Al-Dosari',
  5: 'Hani Ar-Rifai',
};

/// Murottal per ayat. Tiap ayat satu berkas, disusun jadi daftar putar supaya ayat yang dibaca bisa ditandai.
class Recitation extends ChangeNotifier {
  Recitation() {
    _subs = [
      _player.currentIndexStream.listen((i) {
        if (i == null || _surah == null) return;
        _setAyah(i + _first);
      }),
      _player.playerStateStream.listen((s) {
        if (s.processingState == ProcessingState.completed) {
          stop();
        } else {
          notifyListeners();
        }
      }),
    ];
  }

  static const _base = 'https://the-quran-project.github.io/Quran-Audio/Data';

  final AudioPlayer _player = AudioPlayer();
  late final List<StreamSubscription<Object?>> _subs;
  Surah? _surah;
  int _first = 1, _ayah = 0, _ticket = 0;
  int _reciter = 1;
  bool failed = false, repeat = false, _loading = false;
  double speed = 1;

  Surah? get surah => _surah;

  /// 0 berarti basmalah pembuka sedang dibaca.
  int get ayah => _ayah;
  bool get active => _surah != null;
  bool get playing => _player.playing && !failed;
  bool get loading =>
      _loading ||
      (_player.playing &&
          (_player.processingState == ProcessingState.loading || _player.processingState == ProcessingState.buffering));
  late final Stream<Duration> position = _player
      .createPositionStream(
        steps: 60,
        minPeriod: const Duration(milliseconds: 200),
        maxPeriod: const Duration(seconds: 1),
      )
      .asBroadcastStream();
  double get progress {
    final d = _player.duration?.inMilliseconds ?? 0;
    return d == 0 ? 0 : (_player.position.inMilliseconds / d).clamp(0, 1).toDouble();
  }

  bool isAt(AyahRef r) => _surah?.number == r.surah && _ayah == r.ayah;

  void _setAyah(int a) {
    if (a == _ayah) return;
    _ayah = a;
    notifyListeners();
  }

  Future<void> play(Surah s, int ayah, int reciter) async {
    final t = ++_ticket;
    failed = false;
    _loading = true;
    _surah = s;
    _reciter = reciter;
    _first = s.opensWithBasmalah ? 0 : 1;
    // dari awal surah, basmalah dibaca dulu
    _ayah = ayah == 1 ? _first : ayah;
    notifyListeners();
    try {
      await _player.setAudioSources(
        [
          for (var a = _first; a <= s.ayahCount; a++)
            AudioSource.uri(Uri.parse(a == 0 ? '$_base/$reciter/1_1.mp3' : '$_base/$reciter/${s.number}_$a.mp3')),
        ],
        initialIndex: _ayah - _first,
        initialPosition: Duration.zero,
      );
      if (t != _ticket) return;
      await _player.setSpeed(speed);
      await _player.setLoopMode(repeat ? LoopMode.one : LoopMode.off);
      _loading = false;
      unawaited(_player.play());
    } on PlayerInterruptedException {
      return;
    } catch (_) {
      if (t != _ticket) return;
      failed = true;
      _loading = false;
    }
    notifyListeners();
  }

  Future<void> toggle() async {
    if (failed) return play(_surah!, _ayah == 0 ? 1 : _ayah, _reciter);
    _player.playing ? await _player.pause() : unawaited(_player.play());
  }

  Future<void> next() async => _player.hasNext ? _player.seekToNext() : stop();
  Future<void> previous() async => _player.hasPrevious ? _player.seekToPrevious() : _player.seek(Duration.zero);

  Future<void> changeReciter(int r) async {
    if (active) await play(_surah!, _ayah == 0 ? 1 : _ayah, r);
  }

  Future<void> setRepeat(bool v) async {
    repeat = v;
    notifyListeners();
    await _player.setLoopMode(v ? LoopMode.one : LoopMode.off);
  }

  Future<void> setSpeed(double v) async {
    speed = v;
    notifyListeners();
    await _player.setSpeed(v);
  }

  Future<void> stop() async {
    _ticket++;
    _surah = null;
    _ayah = 0;
    failed = _loading = false;
    notifyListeners();
    await _player.stop();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
