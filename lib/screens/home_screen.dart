import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/scope.dart';
import '../core/theme.dart';
import '../models/quran.dart';
import '../widgets/glass.dart';
import '../widgets/player_bar.dart';
import '../widgets/scene_backdrop.dart';
import '../widgets/sheets.dart';
import 'reader_screen.dart';

enum _Tab { surah, juz, saved }

/// Ayat pilihan, berganti tiap hari. Hanya alamatnya, teksnya diambil dari data.
const _daily = [
  (94, 5), (2, 286), (13, 28), (2, 152), (39, 53), (65, 3), (14, 7), (3, 139), (29, 69), (2, 186), (16, 97), //
  (49, 13), (17, 23), (31, 18), (2, 153), (3, 159), (25, 63), (59, 18), (103, 3), (4, 36), (5, 2), (7, 56),
  (20, 114), (24, 35), (41, 34), (55, 13), (64, 11), (93, 5), (99, 7), (9, 51),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController(), _query = TextEditingController(), _focus = FocusNode();
  _Tab _tab = _Tab.surah;
  AyahRef? _open;
  int _seq = 0;
  Timer? _clock;

  double get _hero => max(380.0, min(MediaQuery.sizeOf(context).height * .56, 520.0));
  bool get _wide => MediaQuery.sizeOf(context).width >= 980;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    // di ponsel, kotak carinya naik ke atas supaya hasilnya tidak tertutup papan ketik
    _focus.addListener(() {
      if (_focus.hasFocus && !_wide && _scroll.offset < _hero) {
        _scroll.animateTo(_hero, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
      }
    });
    // latar ikut berganti saat jamnya lewat
    _clock = Timer.periodic(const Duration(minutes: 5), (_) => context.readApp.refresh());
  }

  @override
  void dispose() {
    _clock?.cancel();
    _scroll.dispose();
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _go(int surah, [int ayah = 1]) async {
    _focus.unfocus();
    if (_wide) {
      setState(() {
        _open = AyahRef(surah, ayah);
        _seq++;
      });
    } else {
      await Navigator.pushNamed(context, '/surah-$surah', arguments: ayah);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: _wide ? _buildWide() : _buildNarrow());

  /* ---------- ponsel ---------- */
  Widget _buildNarrow() {
    final m = MediaQuery.of(context), hero = _hero;
    return Stack(
      children: [
        AnimatedBuilder(
          animation: _scroll,
          builder: (_, child) {
            final y = _scroll.hasClients ? _scroll.offset : 0.0;
            return Positioned(top: -max(0, y) * .32, left: 0, right: 0, height: hero + 90 + max(0, -y), child: child!);
          },
          child: const SceneBackdrop(),
        ),
        CustomScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: hero,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, m.padding.top + 14, 20, 24),
                  child: _Welcome(onOpen: _go),
                ),
              ),
            ),
            SliverPersistentHeader(pinned: true, delegate: _Pinned(m.padding.top, _searchArea(), context.c.paper)),
            ..._list(bottom: 120 + m.padding.bottom),
          ],
        ),
        _player(m.padding.bottom),
      ],
    );
  }

  Widget _player(double bottom) => Positioned(
    left: 0,
    right: 0,
    bottom: bottom + 14,
    child: Center(child: PlayerBar(onOpen: _go)),
  );

  /* ---------- laptop ---------- */
  Widget _buildWide() {
    final c = context.c;
    return Stack(
      fit: StackFit.expand,
      children: [
        SceneBackdrop(shade: const [.34, .08, .5], still: _open != null),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              SizedBox(
                width: 410,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(34),
                  child: ColoredBox(
                    color: c.paper,
                    child: CustomScrollView(
                      slivers: [
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _Pinned(4, _searchArea(), c.paper, round: false),
                        ),
                        ..._list(bottom: 24),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: context.calm ? 0 : 520),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (w, t) => FadeTransition(
                    opacity: t,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, .035), end: Offset.zero).animate(t),
                      child: w,
                    ),
                  ),
                  child: _open == null
                      ? Padding(
                          key: const ValueKey('sambutan'),
                          padding: const EdgeInsets.fromLTRB(34, 20, 22, 30),
                          child: _Welcome(onOpen: _go, wide: true),
                        )
                      : ClipRRect(
                          key: ValueKey((_open!.surah, _seq)),
                          borderRadius: BorderRadius.circular(34),
                          child: Reader(
                            surah: _open!.surah,
                            ayah: _open!.ayah,
                            onClose: () => setState(() => _open = null),
                            onOpen: _go,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 446,
          right: 18,
          bottom: 36,
          child: Center(child: PlayerBar(onOpen: _go)),
        ),
      ],
    );
  }

  /* ---------- cari dan daftar ---------- */
  Widget _searchArea() {
    final c = context.c;
    return Column(
      children: [
        TextField(
          controller: _query,
          focusNode: _focus,
          textInputAction: TextInputAction.search,
          style: ui(16, w: 520, color: c.ink),
          decoration: InputDecoration(
            hintText: 'Cari surah, arti, atau 2:255',
            hintStyle: ui(16, color: c.soft),
            prefixIcon: Icon(Icons.search_rounded, color: c.soft),
            suffixIcon: _query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: _query.clear,
                    icon: Icon(Icons.close_rounded, color: c.soft),
                  ),
            filled: true,
            fillColor: c.card,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(99),
              borderSide: BorderSide(color: c.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(99),
              borderSide: BorderSide(color: c.accent, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Segmented(
          items: const {_Tab.surah: 'Surah', _Tab.juz: 'Juz', _Tab.saved: 'Tersimpan'},
          value: _tab,
          onChanged: (v) {
            _query.clear();
            setState(() => _tab = v);
          },
        ),
      ],
    );
  }

  List<Widget> _list({required double bottom}) {
    final app = context.app, q = app.quran, text = _query.text.trim();
    final List<Widget> rows;
    if (text.isNotEmpty) {
      rows = _results(q, text, app.lang);
    } else if (_tab == _Tab.surah) {
      final d = DateTime.now(), p = _daily[(d.difference(DateTime(2026)).inDays) % _daily.length];
      rows = [
        _DailyCard(AyahRef(p.$1, p.$2), onTap: () => _go(p.$1, p.$2)),
        for (final s in q.surahs) _SurahRow(s, open: _wide && _open?.surah == s.number, onTap: () => _go(s.number)),
      ];
    } else if (_tab == _Tab.juz) {
      rows = [
        for (final (i, r) in q.juz.indexed)
          _Row(
            number: i + 1,
            title: 'Juz ${i + 1}',
            note: 'Mulai ${q.surah(r.surah).name} ayat ${r.ayah}',
            trailing: q.surah(r.surah).arabicName,
            onTap: () => _go(r.surah, r.ayah),
          ),
      ];
    } else {
      rows = app.saved.isEmpty
          ? [
              const _Empty(
                'Belum ada ayat tersimpan',
                'Buka satu surah, ketuk ayatnya, lalu pilih Simpan. Ayatnya akan muncul di sini.',
              ),
            ]
          : [for (final r in app.saved) _AyahRow(r, onTap: () => _go(r.surah, r.ayah))];
    }
    return [
      DecoratedSliver(
        decoration: BoxDecoration(color: context.c.paper),
        sliver: SliverPadding(
          padding: EdgeInsets.fromLTRB(12, 4, 12, bottom),
          sliver: SliverList.builder(
            key: ValueKey((_tab, text.isEmpty)),
            itemCount: rows.length,
            itemBuilder: (_, i) => _Entrance(index: i, child: rows[i]),
          ),
        ),
      ),
      if (!_wide) SliverFillRemaining(hasScrollBody: false, child: ColoredBox(color: context.c.paper)),
    ];
  }

  List<Widget> _results(Quran q, String text, String lang) {
    final ref = q.findRef(text), surahs = q.findSurahs(text), ayahs = q.findAyahs(text, lang);
    if (ref == null && surahs.isEmpty && ayahs.isEmpty) {
      return [
        _Empty(
          'Tidak ketemu "$text"',
          'Coba nama surah lain, satu kata dari terjemahan, atau alamat ayat seperti 2:255.',
        ),
      ];
    }
    return [
      if (ref != null) _AyahRow(ref, onTap: () => _go(ref.surah, ref.ayah)),
      if (ref == null)
        for (final s in surahs) _SurahRow(s, open: false, onTap: () => _go(s.number)),
      if (ayahs.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 20, 10, 6),
          child: Text(
            ayahs.length == 60 ? '60 ayat pertama yang memuat "$text"' : '${ayahs.length} ayat memuat "$text"',
            style: ui(15, w: 680, color: context.c.ink),
          ),
        ),
        for (final r in ayahs) _AyahRow(r, mark: text, onTap: () => _go(r.surah, r.ayah)),
      ],
    ];
  }
}

/// Kotak cari dan tab yang menempel di atas saat daftarnya digulir.
class _Pinned extends SliverPersistentHeaderDelegate {
  _Pinned(this.top, this.child, this.color, {this.round = true});
  final double top;
  final Widget child;
  final Color color;
  final bool round;

  @override
  double get maxExtent => 134 + top;
  @override
  double get minExtent => 134 + top;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) => Align(
    alignment: Alignment.bottomCenter,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: round ? const BorderRadius.vertical(top: Radius.circular(34)) : null,
        boxShadow: [
          if (overlaps) const BoxShadow(color: Color(0x1A000000), blurRadius: 18, offset: Offset(0, 6)),
          // menutup celah sehelai rambut di antara dua sliver
          BoxShadow(color: color, offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(padding: EdgeInsets.fromLTRB(16, overlaps ? top + 12 : 12, 16, 8), child: child),
    ),
  );

  @override
  bool shouldRebuild(_Pinned old) => true;
}

class _Entrance extends StatelessWidget {
  const _Entrance({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => context.calm || index > 9
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 420 + index * 55),
          curve: Interval(min(.6, index * .06), 1, curve: Curves.easeOutCubic),
          builder: (_, t, w) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 22 * (1 - t)), child: w),
          ),
          child: child,
        );
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onOpen, this.wide = false});
  final void Function(int, [int]) onOpen;
  final bool wide;

  static const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Ahad'];
  static const _months = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.app, now = DateTime.now(), r = app.last ?? const AyahRef(1, 1), s = app.quran.surah(r.surah);
    const shadow = [Shadow(color: Color(0x73000000), blurRadius: 22)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_days[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]}',
                style: ui(15.5, w: 620, color: Colors.white).copyWith(shadows: shadow),
              ),
            ),
            Glass(
              radius: 99,
              child: IconButton(
                tooltip: 'Tampilan baca',
                onPressed: () => showReadingSheet(context),
                icon: const Icon(Icons.text_fields_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
        const Spacer(),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Assalamu’alaikum',
            style: ui(
              wide ? 76 : 42,
              w: 680,
              color: Colors.white,
              ls: wide ? -3 : -1.4,
              h: 1.1,
            ).copyWith(shadows: shadow),
          ),
        ),
        SizedBox(height: wide ? 22 : 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Bouncy(
            radius: 30,
            onTap: () => onOpen(r.surah, r.ayah),
            child: Glass(
              radius: 30,
              padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.last == null ? 'Mulai membaca' : 'Lanjut membaca',
                          style: ui(14, w: 560, color: const Color(0xE6FFFFFF)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          app.last == null ? s.name : '${s.name}, ayat ${r.ayah}',
                          style: ui(20, w: 700, color: Colors.white, ls: -.3),
                        ),
                        if (app.last != null) ...[
                          const SizedBox(height: 11),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: LinearProgressIndicator(
                              value: r.ayah / s.ayahCount,
                              minHeight: 5,
                              color: const Color(0xFFF0CE86),
                              backgroundColor: const Color(0x40FFFFFF),
                              semanticsLabel: 'Bagian surah yang sudah dibaca',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0B4A38)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard(this.r, {required this.onTap});
  final AyahRef r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, q = app.quran;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
      child: Bouncy(
        radius: 26,
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          decoration: BoxDecoration(color: c.glow, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Ayat hari ini', style: ui(14, w: 680, color: c.accent)),
              const SizedBox(height: 4),
              Text(
                q.arabic(r),
                textDirection: TextDirection.rtl,
                style: arabic(25, color: c.ink, h: 1.95),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                q.translation(r, app.lang == 'en' ? 'en' : 'id') ?? '',
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: ui(15, w: 480, color: c.ink, h: 1.5),
              ),
              const SizedBox(height: 8),
              Text('${q.surah(r.surah).name}, ayat ${r.ayah}', style: ui(13.5, w: 600, color: c.soft)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurahRow extends StatelessWidget {
  const _SurahRow(this.s, {required this.open, required this.onTap});
  final Surah s;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Row(
    number: s.number,
    title: s.name,
    note: '${s.meaning}, ${s.ayahCount} ayat',
    trailing: s.arabicName,
    active: open || context.audio.surah?.number == s.number,
    selected: open,
    onTap: onTap,
  );
}

class _Row extends StatefulWidget {
  const _Row({
    required this.number,
    required this.title,
    required this.note,
    required this.trailing,
    required this.onTap,
    this.active = false,
    this.selected = false,
  });
  final int number;
  final String title, note, trailing;
  final bool active, selected;
  final VoidCallback onTap;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: widget.selected ? c.glow : Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (v) => setState(() => _over = v),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Row(
            children: [
              StarNumber(widget.number, active: widget.active || _over),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: ui(16.5, w: 660, color: c.ink, ls: -.2)),
                    const SizedBox(height: 1),
                    Text(
                      widget.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ui(13.5, color: c.soft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                widget.trailing,
                textDirection: TextDirection.rtl,
                style: arabic(25, color: c.accent, h: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AyahRow extends StatelessWidget {
  const _AyahRow(this.r, {required this.onTap, this.mark});
  final AyahRef r;
  final VoidCallback onTap;
  final String? mark;

  @override
  Widget build(BuildContext context) {
    final app = context.app, c = context.c, q = app.quran, lang = app.lang == 'en' ? 'en' : 'id';
    return Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${q.surah(r.surah).name}, ayat ${r.ayah}', style: ui(14, w: 680, color: c.accent)),
              Text(
                q.arabic(r),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: arabic(23, color: c.ink, h: 1.9),
              ),
              _marked(q.translation(r, lang) ?? '', c),
            ],
          ),
        ),
      ),
    );
  }

  Widget _marked(String t, Palette c) {
    final style = ui(14.5, color: c.soft, h: 1.5), m = mark?.toLowerCase();
    final i = m == null ? -1 : t.toLowerCase().indexOf(m);
    if (i < 0) return Text(t, maxLines: 3, overflow: TextOverflow.ellipsis, style: style);
    // mulai sedikit sebelum kata yang dicari supaya selalu kelihatan
    final from = i > 90 ? t.indexOf(' ', i - 70) + 1 : 0;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${from > 0 ? '… ' : ''}${t.substring(from, i)}'),
          TextSpan(
            text: t.substring(i, i + m!.length),
            style: ui(14.5, w: 740, color: c.ink).copyWith(backgroundColor: c.glow),
          ),
          TextSpan(text: t.substring(i + m.length)),
        ],
      ),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.title, this.text);
  final String title, text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 34, 18, 34),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: ui(20, w: 700, color: context.c.ink, ls: -.3)),
        const SizedBox(height: 6),
        Text(text, style: ui(15.5, color: context.c.soft, h: 1.55)),
      ],
    ),
  );
}
