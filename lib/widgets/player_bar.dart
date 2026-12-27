import 'package:flutter/material.dart';

import '../core/scope.dart';
import '../core/theme.dart';
import '../services/recitation.dart';
import 'glass.dart';
import 'sheets.dart';

/// Pemutar melayang. Muncul hanya saat ada murottal yang dibuka.
class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key, this.onOpen});

  /// Dipanggil saat judulnya diketuk, untuk kembali ke ayat yang sedang dibaca.
  final void Function(int surah, int ayah)? onOpen;

  @override
  Widget build(BuildContext context) {
    final a = context.audio, s = a.surah;
    return AnimatedSwitcher(
      duration: Duration(milliseconds: context.calm ? 0 : 460),
      // Kurva yang melewati 1 tidak boleh jadi induk kurva lain, jadi keduanya langsung dari animasi asal.
      transitionBuilder: (w, t) => FadeTransition(
        opacity: CurvedAnimation(parent: t, curve: Curves.easeOut),
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .6),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: t, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn)),
          child: w,
        ),
      ),
      child: s == null
          ? const SizedBox.shrink()
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Glass(
                  radius: 36,
                  tint: const Color(0xB30A2A20),
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      _PlayButton(audio: a),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onOpen?.call(s.number, a.ayah == 0 ? 1 : a.ayah),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.failed
                                    ? 'Suaranya tidak bisa dimuat'
                                    : '${s.name}, ${a.ayah == 0 ? 'basmalah' : 'ayat ${a.ayah}'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ui(15, w: 680, color: Colors.white),
                              ),
                              Text(
                                a.failed ? 'Cek internet, lalu tekan ulang' : reciters[context.app.reciter]!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ui(13, w: 480, color: const Color(0xD9FFFFFF)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _icon(Icons.skip_previous_rounded, 'Ayat sebelumnya', a.previous),
                      _icon(Icons.skip_next_rounded, 'Ayat berikutnya', a.next),
                      _icon(Icons.tune_rounded, 'Pengaturan suara', () => showAudioSheet(context)),
                      _icon(Icons.close_rounded, 'Tutup pemutar', a.stop),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _icon(IconData i, String label, VoidCallback f) => IconButton(
    onPressed: f,
    tooltip: label,
    icon: Icon(i, color: Colors.white, size: 24),
    constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
    padding: EdgeInsets.zero,
  );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.audio});
  final Recitation audio;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 54,
    child: Stack(
      fit: StackFit.expand,
      children: [
        StreamBuilder(
          stream: audio.position,
          builder: (_, _) => CircularProgressIndicator(
            value: audio.loading ? null : audio.progress,
            strokeWidth: 3,
            strokeCap: StrokeCap.round,
            color: const Color(0xFFF0CE86),
            backgroundColor: const Color(0x33FFFFFF),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(6),
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              tooltip: audio.playing ? 'Jeda' : 'Putar',
              onPressed: audio.toggle,
              padding: EdgeInsets.zero,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (w, t) => ScaleTransition(scale: t, child: w),
                child: Icon(
                  audio.failed
                      ? Icons.refresh_rounded
                      : audio.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  key: ValueKey((audio.failed, audio.playing)),
                  color: const Color(0xFF0B4A38),
                  size: 28,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
