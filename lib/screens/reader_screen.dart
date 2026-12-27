import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../core/scope.dart';
import '../core/theme.dart';
import '../models/quran.dart';
import '../services/recitation.dart';
import '../widgets/glass.dart';
import '../widgets/player_bar.dart';
import '../widgets/scene_backdrop.dart';
import '../widgets/sheets.dart';

/// Halaman baca di ponsel: naik dari bawah sambil memudar masuk.
class ReaderRoute extends PageRouteBuilder<void> {
  ReaderRoute({required int surah, required int ayah, super.settings})
    : super(
        transitionDuration: const Duration(milliseconds: 460),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => _ReaderPage(surah, ayah),
        transitionsBuilder: (context, a, _, child) {
          if (context.calm) return child;
          final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
          return FadeTransition(
            opacity: t,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, .07), end: Offset.zero).animate(t),
              child: child,
            ),
          );
        },
      );
}

class _ReaderPage extends StatelessWidget {
  const _ReaderPage(this.surah, this.ayah);
  final int surah, ayah;

  @override
  Widget build(BuildContext context) {
    void open(int s, [int a = 1]) => Navigator.pushReplacementNamed(context, '/surah-$s', arguments: a);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Reader(surah: surah, ayah: ayah, onClose: () => Navigator.maybePop(context), onOpen: open),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom + 14,
            child: Center(child: PlayerBar(onOpen: (s, a) => s == surah ? _ReaderState.current?.jump(a) : open(s, a))),
          ),
        ],
      ),
    );
  }
}

class Reader extends StatefulWidget {
  const Reader({super.key, required this.surah, required this.ayah, required this.onClose, required this.onOpen});

  final int surah, ayah;
  final VoidCallback onClose;
  final void Function(int surah, [int ayah]) onOpen;

  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  static _ReaderState? current;

  final _list = ItemScrollController(), _seen = ItemPositionsListener.create();
  final _top = ValueNotifier<(double, int)>((0, 1));
  late final Recitation _audio = context.readAudio;
  late int _at = widget.ayah;
  late List<PagePart> _parts = const [];
  int? _picked;
  int _heard = -1;

  @override
  void initState() {
    super.initState();
    current = this;
    _parts = context.readApp.quran.partsOf(widget.surah);
    if (widget.ayah > 1) _picked = widget.ayah;
    _seen.itemPositions.addListener(_onScroll);
    _audio.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => context.readApp.markRead(AyahRef(widget.surah, widget.ayah)));
  }

  @override
  void dispose() {
    if (current == this) current = null;
    _audio.removeListener(_follow);
    _top.dispose();
    super.dispose();
  }

  bool get _mushaf => context.readApp.mushaf;

  /// Nomor baris di daftar untuk satu ayat. Baris 0 adalah kepala surah.
  int _row(int ayah) => _mushaf ? _parts.indexWhere((p) => ayah <= p.to) + 1 : ayah;

  void _onScroll() {
    final p = _seen.itemPositions.value;
    if (p.isEmpty) return;
    final sorted = p.toList()..sort((a, b) => a.index - b.index);
    final head = sorted.first.index == 0 ? (1 - sorted.first.itemTrailingEdge / .42).clamp(0.0, 1.0) : 1.0;
    final row = sorted.firstWhere((e) => e.index > 0 && e.itemTrailingEdge > .2, orElse: () => sorted.last).index;
    final n = context.readApp.quran.surah(widget.surah).ayahCount;
    final ayah = _mushaf ? _parts[(row - 1).clamp(0, _parts.length - 1)].from : row.clamp(1, n);
    _top.value = (head, ayah);
    if (_at != ayah) {
      _at = ayah;
      context.readApp.markRead(AyahRef(widget.surah, ayah));
    }
  }

  void jump(int ayah) {
    if (!_list.isAttached) return;
    _list.scrollTo(
      index: _row(ayah),
      alignment: .16,
      duration: Duration(milliseconds: context.calm ? 1 : 650),
      curve: Curves.easeInOutCubic,
    );
  }

  /// Layar ikut bergulir ke ayat yang sedang dibaca.
  void _follow() {
    if (_audio.surah?.number != widget.surah || _audio.ayah == _heard) return;
    final before = _heard;
    _heard = _audio.ayah;
    if (_heard > 0 && (before < 0 || _row(_heard) != _row(before == 0 ? 1 : before))) jump(_heard);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, s = app.quran.surah(widget.surah);
    final rows = app.mushaf ? _parts.length : s.ayahCount;
    return ColoredBox(
      color: c.paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ScrollablePositionedList.builder(
            key: ValueKey(app.mushaf),
            itemScrollController: _list,
            itemPositionsListener: _seen,
            initialScrollIndex: _at > 1 ? _row(_at) : 0,
            initialAlignment: _at > 1 ? .16 : 0,
            itemCount: rows + 2,
            itemBuilder: (_, i) {
              if (i == 0) return _Header(s, onPlay: () => _audio.play(s, 1, app.reciter));
              final Widget row;
              if (i == rows + 1) {
                row = _Footer(s, onOpen: widget.onOpen);
              } else if (app.mushaf) {
                row = _MushafPart(widget.surah, _parts[i - 1]);
              } else {
                row = _AyahTile(
                  AyahRef(widget.surah, i),
                  picked: _picked == i,
                  onTap: () => setState(() => _picked = _picked == i ? null : i),
                );
              }
              return Center(
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 800), child: row),
              );
            },
          ),
          Positioned(top: 0, left: 0, right: 0, child: _TopBar(s, _top, onClose: widget.onClose)),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar(this.s, this.state, {required this.onClose});
  final Surah s;
  final ValueNotifier<(double, int)> state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    Widget round(IconData i, String t, VoidCallback f) => Glass(
      radius: 99,
      tint: const Color(0x990A2A20),
      child: IconButton(
        tooltip: t,
        onPressed: f,
        icon: Icon(i, color: Colors.white),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(14, top + 12, 14, 0),
      child: Row(
        children: [
          round(Icons.arrow_back_rounded, 'Kembali', onClose),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: state,
              builder: (_, v, child) {
                final t = Curves.easeOut.transform(((v.$1 - .55) / .45).clamp(0, 1));
                if (t == 0) return const SizedBox.shrink();
                return Center(
                  child: Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, -14 * (1 - t)),
                      child: Glass(
                        radius: 99,
                        tint: const Color(0xD10A2A20),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                        child: Text(
                          '${s.name} ${v.$2}/${s.ayahCount}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ui(15, w: 660, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          round(Icons.text_fields_rounded, 'Tampilan baca', () => showReadingSheet(context)),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.s, {required this.onPlay});
  final Surah s;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final c = context.c, app = context.app, a = context.audio, here = a.surah?.number == s.number;
    const shadow = [Shadow(color: Color(0x80000000), blurRadius: 24)];
    return Column(
      children: [
        SizedBox(
          height: 370 + MediaQuery.paddingOf(context).top,
          child: ClipPath(
            clipper: const _ArchEdge(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SceneBackdrop(alignment: Alignment(0, -.35), shade: [.5, .3, .66]),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 50, 20, 52),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: FittedBox(
                          child: Text(
                            s.arabicName,
                            textDirection: TextDirection.rtl,
                            style: arabic(74, color: Colors.white, h: 1.5).copyWith(shadows: shadow),
                          ),
                        ),
                      ),
                      Text(
                        s.name,
                        textAlign: TextAlign.center,
                        style: ui(30, w: 720, color: Colors.white, ls: -.8).copyWith(shadows: shadow),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${s.meaning}, ${s.ayahCount} ayat, ${s.place}',
                        textAlign: TextAlign.center,
                        style: ui(15, w: 540, color: Colors.white).copyWith(shadows: shadow),
                      ),
                      const SizedBox(height: 16),
                      Bouncy(
                        onTap: here ? a.toggle : onPlay,
                        child: Ink(
                          height: 48,
                          padding: const EdgeInsets.fromLTRB(15, 0, 21, 0),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                here && a.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: const Color(0xFF0B4A38),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                here && a.playing ? 'Jeda' : 'Dengarkan surah',
                                style: ui(15, w: 680, color: const Color(0xFF0B3A2D)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (s.opensWithBasmalah)
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
            decoration: BoxDecoration(
              color: here && a.ayah == 0 ? c.glow : c.glow.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Text(
              app.quran.basmalah,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: arabic(app.arabicSize + 2, color: c.accent),
            ),
          )
        else
          const SizedBox(height: 14),
      ],
    );
  }
}

/// Tepi bawah gambar melengkung lancip, seperti busur serambinya.
class _ArchEdge extends CustomClipper<Path> {
  const _ArchEdge();

  @override
  Path getClip(Size s) {
    final w = s.width, h = s.height;
    return Path()
      ..lineTo(w, 0)
      ..lineTo(w, h - 34)
      ..cubicTo(w * .8, h - 34, w * .58, h - 24, w / 2, h)
      ..cubicTo(w * .42, h - 24, w * .2, h - 34, 0, h - 34)
      ..close();
  }

  @override
  bool shouldReclip(_ArchEdge old) => false;
}

class _AyahTile extends StatelessWidget {
  const _AyahTile(this.r, {required this.picked, required this.onTap});
  final AyahRef r;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, q = app.quran, here = context.audio.isAt(r);
    final text = q.translation(r, app.lang), juz = q.juz.indexOf(r);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (juz > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 16, 26, 4),
            child: Row(
              children: [
                Expanded(child: Divider(color: c.line)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text('Juz ${juz + 1}', style: ui(14, w: 680, color: c.brass)),
                ),
                Expanded(child: Divider(color: c.line)),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          child: AnimatedContainer(
            duration: Duration(milliseconds: context.calm ? 0 : 380),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: here
                  ? c.glow
                  : picked
                  ? c.card
                  : c.card.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(28),
              boxShadow: picked && !here
                  ? const [BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 8))]
                  : null,
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: app.arabicSize * .42),
                            child: AyahMark(r.ayah, app.arabicSize),
                          ),
                          if (app.isSaved(r))
                            Padding(
                              padding: EdgeInsets.only(left: 6, top: app.arabicSize * .42 + 8),
                              child: Icon(Icons.bookmark_rounded, size: 21, color: c.brass, semanticLabel: 'Tersimpan'),
                            ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              q.arabic(r),
                              textDirection: TextDirection.rtl,
                              style: arabic(app.arabicSize, color: c.ink),
                            ),
                          ),
                        ],
                      ),
                      if (app.latin && q.latin(r) != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(q.latin(r)!, style: ui(app.textSize - .5, w: 500, color: c.brass, h: 1.55)),
                        ),
                      if (text != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(text, style: ui(app.textSize, color: c.soft, h: 1.6)),
                        ),
                      _Reveal(
                        open: picked,
                        child: Padding(padding: const EdgeInsets.only(top: 14), child: AyahActions(r)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Membuka isinya ke bawah. Tanpa animasi kalau gerak dimatikan di perangkat.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.open, required this.child});
  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = open ? child : const SizedBox(width: double.infinity);
    return context.calm
        ? body
        : AnimatedSize(
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: body,
          );
  }
}

/// Susunan mushaf: ayat mengalir bersambung, dipotong per halaman.
class _MushafPart extends StatefulWidget {
  const _MushafPart(this.surah, this.part);
  final int surah;
  final PagePart part;

  @override
  State<_MushafPart> createState() => _MushafPartState();
}

class _MushafPartState extends State<_MushafPart> {
  late final Map<int, TapGestureRecognizer> _taps = {
    for (var a = widget.part.from; a <= widget.part.to; a++)
      a: TapGestureRecognizer()..onTap = () => showAyahSheet(context, AyahRef(widget.surah, a)),
  };

  @override
  void dispose() {
    for (final t in _taps.values) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, q = app.quran, audio = context.audio, p = widget.part;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              children: [
                for (var a = p.from; a <= p.to; a++) ...[
                  TextSpan(
                    text: '${q.arabic(AyahRef(widget.surah, a))}\u00A0',
                    recognizer: _taps[a],
                    style: audio.isAt(AyahRef(widget.surah, a))
                        ? TextStyle(color: c.accent, backgroundColor: c.glow)
                        : null,
                  ),
                  // Penandanya huruf biasa, bukan WidgetSpan: beberapa WidgetSpan dalam satu baris kanan ke kiri
                  // bisa digambar dengan urutan terbalik, sehingga nomor ayatnya tertukar.
                  TextSpan(
                    text: '\uFD3F${arabicDigits(a)}\uFD3E ',
                    style: TextStyle(color: c.brass, fontSize: app.arabicSize * .82),
                  ),
                ],
              ],
            ),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.justify,
            style: arabic(app.arabicSize, color: c.ink, h: 2.15),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Expanded(child: Divider(color: c.line)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    'Halaman ${p.page}, juz ${q.juzOf(AyahRef(widget.surah, p.from))}',
                    style: ui(13.5, w: 580, color: c.soft),
                  ),
                ),
                Expanded(child: Divider(color: c.line)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer(this.s, {required this.onOpen});
  final Surah s;
  final void Function(int, [int]) onOpen;

  @override
  Widget build(BuildContext context) {
    final q = context.app.quran, c = context.c;
    Widget go(int n, String label) => Expanded(
      child: Bouncy(
        radius: 26,
        onTap: () => onOpen(n),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(color: c.glow, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: ui(13.5, w: 560, color: c.soft)),
              const SizedBox(height: 2),
              Text(
                q.surah(n).name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ui(18, w: 700, color: c.ink, ls: -.3),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 22, 16, 130 + MediaQuery.paddingOf(context).bottom),
      child: Row(
        children: [
          if (s.number > 1) go(s.number - 1, 'Sebelumnya'),
          if (s.number > 1 && s.number < 114) const SizedBox(width: 10),
          if (s.number < 114) go(s.number + 1, 'Berikutnya'),
        ],
      ),
    );
  }
}
