import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/scope.dart';
import '../core/theme.dart';
import '../models/quran.dart';
import '../services/recitation.dart';
import 'glass.dart';

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder body) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: context.c.paper,
  constraints: const BoxConstraints(maxWidth: 560),
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
  builder: (c) => SafeArea(
    top: false,
    child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 22, 22, 26), child: body(c)),
  ),
);

class _Label extends StatelessWidget {
  const _Label(this.text, {this.value});
  final String text;
  final String? value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: ui(15, w: 660, color: context.c.ink)),
        ),
        if (value != null) Text(value!, style: ui(14, w: 560, color: context.c.soft)),
      ],
    ),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle(this.title, this.note, this.value, this.onChanged);
  final String title, note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    value: value,
    onChanged: onChanged,
    activeTrackColor: context.c.accent,
    title: Text(title, style: ui(15, w: 660, color: context.c.ink)),
    subtitle: Text(note, style: ui(13.5, color: context.c.soft)),
  );
}

void showReadingSheet(BuildContext context) => _sheet(context, (context) {
  final a = context.app, c = context.c;
  const sample = AyahRef(94, 5);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Tampilan baca', style: ui(24, w: 720, color: c.ink, ls: -.6)),
      const SizedBox(height: 14),
      AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
        decoration: BoxDecoration(color: c.glow, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${a.quran.arabic(sample)}\u00A0'),
                  ayahMark(context, 5, a.arabicSize),
                ],
              ),
              textDirection: TextDirection.rtl,
              style: arabic(a.arabicSize, color: c.ink),
            ),
            if (a.latin) Text(a.quran.latin(sample) ?? '', style: ui(a.textSize - 1, color: c.brass, h: 1.5)),
            if (a.lang != 'none')
              Text(a.quran.translation(sample, a.lang) ?? '', style: ui(a.textSize, color: c.soft, h: 1.55)),
          ],
        ),
      ),
      _Label('Ukuran huruf Arab', value: '${a.arabicSize.round()}'),
      Slider(
        value: a.arabicSize,
        min: 22,
        max: 52,
        semanticFormatterCallback: (v) => '${v.round()}',
        onChanged: a.setArabicSize,
      ),
      _Label('Ukuran terjemahan', value: '${a.textSize.round()}'),
      Slider(value: a.textSize, min: 13, max: 26, onChanged: a.setTextSize),
      const _Label('Susunan'),
      Segmented(items: const {false: 'Per ayat', true: 'Seperti mushaf'}, value: a.mushaf, onChanged: a.setMushaf),
      const _Label('Terjemahan'),
      Segmented(
        items: const {'id': 'Indonesia', 'en': 'Inggris', 'none': 'Tanpa'},
        value: a.lang,
        onChanged: a.setLang,
      ),
      const SizedBox(height: 10),
      _Toggle('Tulisan Latin', 'Bantuan cara baca di bawah ayat', a.latin, a.setLatin),
      const _Label('Warna layar'),
      Segmented(
        items: const {ThemeMode.system: 'Ikut HP', ThemeMode.light: 'Terang', ThemeMode.dark: 'Gelap'},
        value: a.mode,
        onChanged: a.setMode,
      ),
      const _Label('Suasana serambi'),
      Segmented(
        items: const {-1: 'Ikut jam', 0: 'Subuh', 1: 'Siang', 2: 'Senja', 3: 'Malam'},
        value: a.sceneSetting,
        onChanged: a.setScene,
      ),
      const SizedBox(height: 22),
      Text(
        'Teks Arab dari The Quran Project, sudah dicocokkan dengan teks Quran Encyclopedia. Terjemahan Indonesia: Kementerian Agama RI. Terjemahan Inggris: The Quran Project. Tulisan Latin: Tanzil.',
        style: ui(13, color: c.soft, h: 1.5),
      ),
    ],
  );
});

void showAudioSheet(BuildContext context) => _sheet(context, (context) {
  final app = context.app, a = context.audio, c = context.c;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Murottal', style: ui(24, w: 720, color: c.ink, ls: -.6)),
      const _Label('Qari'),
      for (final e in reciters.entries)
        Material(
          type: MaterialType.transparency,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            selected: e.key == app.reciter,
            selectedTileColor: c.glow,
            title: Text(
              e.value,
              style: ui(15.5, w: e.key == app.reciter ? 700 : 520, color: c.ink),
            ),
            trailing: e.key == app.reciter ? Icon(Icons.check_rounded, color: c.accent) : null,
            onTap: () {
              app.setReciter(e.key);
              a.changeReciter(e.key);
            },
          ),
        ),
      const _Label('Kecepatan'),
      Segmented(items: {.75: '0,75x', 1.0: 'Biasa', 1.25: '1,25x', 1.5: '1,5x'}, value: a.speed, onChanged: a.setSpeed),
      const SizedBox(height: 10),
      _Toggle('Ulangi satu ayat', 'Untuk menghafal, ayatnya diputar terus', a.repeat, a.setRepeat),
    ],
  );
});

/// Dipakai di susunan mushaf: ketuk satu ayat untuk melihat arti dan aksinya.
void showAyahSheet(BuildContext context, AyahRef r) => _sheet(context, (context) {
  final a = context.app, c = context.c, q = a.quran, lang = a.lang == 'none' ? 'id' : a.lang;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('${q.surah(r.surah).name}, ayat ${r.ayah}', style: ui(21, w: 720, color: c.ink, ls: -.4)),
      Text('Juz ${q.juzOf(r)}, halaman ${q.pageOf(r)}', style: ui(14, color: c.soft)),
      const SizedBox(height: 10),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${q.arabic(r)}\u00A0'),
            ayahMark(context, r.ayah, a.arabicSize),
          ],
        ),
        textDirection: TextDirection.rtl,
        style: arabic(a.arabicSize, color: c.ink),
      ),
      if (a.latin) Text(q.latin(r) ?? '', style: ui(a.textSize - 1, color: c.brass, h: 1.5)),
      const SizedBox(height: 6),
      Text(q.translation(r, lang) ?? '', style: ui(a.textSize, color: c.soft, h: 1.6)),
      const SizedBox(height: 14),
      AyahActions(r, onDone: () => Navigator.pop(context)),
    ],
  );
});

class AyahActions extends StatelessWidget {
  const AyahActions(this.r, {super.key, this.onDone});
  final AyahRef r;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final app = context.app, audio = context.audio, saved = app.isSaved(r), here = audio.isAt(r);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(
          here && audio.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          here && audio.playing ? 'Jeda' : 'Dengarkan',
          () {
            here ? audio.toggle() : audio.play(app.quran.surah(r.surah), r.ayah, app.reciter);
            onDone?.call();
          },
          filled: true,
        ),
        _Chip(
          saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
          saved ? 'Tersimpan' : 'Simpan',
          () => app.toggleSaved(r),
        ),
        _Chip(Icons.copy_rounded, 'Salin', () async {
          final t = app.quran.translation(r, app.lang == 'none' ? 'id' : app.lang);
          final m = ScaffoldMessenger.of(context), s = app.quran.surah(r.surah).name;
          await Clipboard.setData(ClipboardData(text: '${app.quran.arabic(r)}\n\n$t\n\n(QS. $s: ${r.ayah})'));
          onDone?.call();
          m
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('$s ayat ${r.ayah} tersalin', style: ui(14.5, w: 600)),
                behavior: SnackBarBehavior.floating,
                width: 320,
                duration: const Duration(seconds: 2),
                shape: const StadiumBorder(),
              ),
            );
        }),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.text, this.onTap, {this.filled = false});
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.c, fg = filled ? c.paper : c.ink;
    return Bouncy(
      onTap: onTap,
      child: Ink(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 17),
        decoration: BoxDecoration(color: filled ? c.accent : c.line, borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: fg),
            const SizedBox(width: 7),
            Text(text, style: ui(14.5, w: 640, color: fg)),
          ],
        ),
      ),
    );
  }
}
