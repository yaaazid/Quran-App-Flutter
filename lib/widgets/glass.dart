import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/quran.dart';

/// Permukaan kaca: latar diburamkan dan dijenuhkan, tepinya menangkap cahaya dari kiri atas.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 28, this.padding, this.tint, this.blur = 20});

  final Widget child;
  final double radius, blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;

  static const _vivid = ColorFilter.matrix([
    1.34, -.25, -.09, 0, 0, //
    -.11, 1.2, -.09, 0, 0,
    -.11, -.25, 1.36, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [BoxShadow(color: Color(0x33000F0A), blurRadius: 34, offset: Offset(0, 14))],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.compose(
          outer: _vivid,
          inner: ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.mirror),
        ),
        child: CustomPaint(
          foregroundPainter: _Rim(radius),
          child: ColoredBox(
            color: tint ?? const Color(0x660A1F18),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      ),
    ),
  );
}

class _Rim extends CustomPainter {
  const _Rim(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size, rr = RRect.fromRectAndRadius(r.deflate(.7), Radius.circular(radius));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const SweepGradient(
          transform: GradientRotation(-pi * .75),
          colors: [
            Color(0xE6FFFFFF), Color(0x33FFFFFF), Color(0x1AFFFFFF), Color(0x99FFFFFF), //
            Color(0x26FFFFFF), Color(0x33FFFFFF), Color(0xE6FFFFFF),
          ],
          stops: [0, .16, .36, .5, .66, .84, 1],
        ).createShader(r),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF), Color(0x00FFFFFF), Color(0x14FFFFFF)],
          stops: [0, .3, .75, 1],
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(_Rim old) => old.radius != radius;
}

/// Tombol yang memantul sedikit saat ditekan.
class Bouncy extends StatefulWidget {
  const Bouncy({super.key, required this.child, required this.onTap, this.label, this.radius = 99});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double radius;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false, _over = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    child: AnimatedScale(
      scale: context.calm ? 1 : (_down ? .94 : (_over ? 1.025 : 1)),
      duration: Duration(milliseconds: _down ? 90 : 420),
      curve: _down ? Curves.easeOut : Curves.elasticOut,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(widget.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _down = v),
          onHover: (v) => setState(() => _over = v),
          child: widget.child,
        ),
      ),
    ),
  );
}

/// Pilihan bergeser dengan penanda yang meluncur.
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.value, required this.onChanged});

  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c, keys = items.keys.toList(), i = keys.indexOf(value), n = keys.length;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(99)),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: Duration(milliseconds: context.calm ? 0 : 420),
            curve: const Cubic(.3, 1.35, .45, 1),
            alignment: Alignment(n == 1 ? 0 : -1 + 2 * i / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2C463C) : c.card,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [BoxShadow(color: Color(0x24000000), blurRadius: 10, offset: Offset(0, 3))],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final k in keys)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: k == value,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(k),
                      child: Center(
                        child: Text(
                          items[k]!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ui(14.5, w: 640, color: k == value ? c.ink : c.soft),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bintang delapan, bentuk yang sama dengan kisi jendela di gambar latarnya.
class StarNumber extends StatelessWidget {
  const StarNumber(this.number, {super.key, this.size = 46, this.active = false});

  final int number;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: active ? 1 : 0),
        duration: Duration(milliseconds: context.calm ? 0 : 700),
        curve: Curves.easeOutBack,
        builder: (_, t, child) => CustomPaint(
          painter: _Star(t, c.accent, Color.lerp(c.glow, c.accent, t.clamp(0, 1))!),
          child: Center(
            child: Text(
              '$number',
              style: ui(
                size * (number > 99 ? .27 : .31),
                w: 700,
                color: Color.lerp(c.accent, c.paper, t.clamp(0, 1)),
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Star extends CustomPainter {
  const _Star(this.t, this.line, this.fill);
  final double t;
  final Color line, fill;

  @override
  void paint(Canvas canvas, Size s) {
    final o = s.center(Offset.zero), r = s.width / 2 - 1, p = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8 + t * pi / 4, q = i.isEven ? r : r * .8;
      final v = o + Offset(cos(a) * q, sin(a) * q);
      i == 0 ? p.moveTo(v.dx, v.dy) : p.lineTo(v.dx, v.dy);
    }
    p.close();
    canvas
      ..drawPath(p, Paint()..color = fill)
      ..drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.3
          ..color = line.withValues(alpha: .45),
      );
  }

  @override
  bool shouldRepaint(_Star old) => old.t != t || old.fill != fill || old.line != line;
}

/// Penanda akhir ayat, ditaruh di dalam teks: bintang delapan bergaris ganda dengan angka Arab.
InlineSpan ayahMark(BuildContext context, int n, double size) => WidgetSpan(
  alignment: PlaceholderAlignment.middle,
  child: Padding(
    padding: EdgeInsets.symmetric(horizontal: size * .12),
    child: AyahMark(n, size),
  ),
);

class AyahMark extends StatelessWidget {
  const AyahMark(this.n, this.size, {super.key});
  final int n;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Mark(context.c.brass),
    child: SizedBox.square(
      dimension: size * 1.24,
      child: Center(
        child: Text(
          arabicDigits(n),
          textScaler: TextScaler.noScaling,
          semanticsLabel: 'akhir ayat $n',
          style: arabic(size * (n > 99 ? .46 : .56), color: context.c.brass, h: 1),
        ),
      ),
    ),
  );
}

class _Mark extends CustomPainter {
  const _Mark(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final o = s.center(Offset.zero), r = s.width / 2 - .8, line = Paint()..style = PaintingStyle.stroke;
    for (final (q, w, a) in [(r, 1.3, .85), (r * .84, .8, .45)]) {
      final p = Path();
      for (var i = 0; i < 16; i++) {
        final t = i * pi / 8, k = i.isEven ? q : q * .83;
        final v = o + Offset(cos(t) * k, sin(t) * k);
        i == 0 ? p.moveTo(v.dx, v.dy) : p.lineTo(v.dx, v.dy);
      }
      canvas.drawPath(
        p..close(),
        line
          ..strokeWidth = w
          ..strokeJoin = StrokeJoin.round
          ..color = color.withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(_Mark old) => old.color != color;
}
