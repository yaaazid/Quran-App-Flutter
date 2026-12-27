import 'package:flutter/material.dart';

/// Warna yang tidak ada di ColorScheme bawaan. Ambil lewat `context.c`.
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.paper,
    required this.card,
    required this.ink,
    required this.soft,
    required this.line,
    required this.accent,
    required this.brass,
    required this.glow,
  });

  final Color paper, card, ink, soft, line, accent, brass, glow;

  static const light = Palette(
    paper: Color(0xFFF4F7F4),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF10261F),
    soft: Color(0xFF50665D),
    line: Color(0x1F10261F),
    accent: Color(0xFF0F6B52),
    brass: Color(0xFF8F6A1F),
    glow: Color(0xFFDDEFE6),
  );

  static const dark = Palette(
    paper: Color(0xFF0B1613),
    card: Color(0xFF13211C),
    ink: Color(0xFFEAF2ED),
    soft: Color(0xFF9DB3A9),
    line: Color(0x24EAF2ED),
    accent: Color(0xFF6FD3AE),
    brass: Color(0xFFE0B764),
    glow: Color(0xFF17352B),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      paper: m(paper, other.paper),
      card: m(card, other.card),
      ink: m(ink, other.ink),
      soft: m(soft, other.soft),
      line: m(line, other.line),
      accent: m(accent, other.accent),
      brass: m(brass, other.brass),
      glow: m(glow, other.glow),
    );
  }
}

extension PaletteOf on BuildContext {
  Palette get c => Theme.of(this).extension<Palette>()!;
  bool get calm => MediaQuery.of(this).disableAnimations;
}

/// Huruf antarmuka. Beratnya diatur lewat sumbu `wght` karena fontnya variabel.
TextStyle ui(double size, {double w = 450, Color? color, double? h, double ls = 0}) => TextStyle(
  fontFamily: 'PlusJakartaSans',
  fontSize: size,
  color: color,
  height: h,
  letterSpacing: ls,
  fontVariations: [FontVariation('wght', w)],
);

/// Huruf ayat.
TextStyle arabic(double size, {Color? color, double h = 2.05}) =>
    TextStyle(fontFamily: 'ScheherazadeNew', fontSize: size, color: color, height: h);

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  return ThemeData(
    brightness: b,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: p.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F6B52),
      brightness: b,
    ).copyWith(surface: p.paper, primary: p.accent, onSurface: p.ink),
    splashFactory: InkSparkle.splashFactory,
    extensions: [p],
    sliderTheme: SliderThemeData(
      trackHeight: 6,
      activeTrackColor: p.accent,
      inactiveTrackColor: p.line,
      thumbColor: p.accent,
      overlayColor: p.accent.withValues(alpha: 0.12),
    ),
    tooltipTheme: TooltipThemeData(textStyle: ui(13, color: p.paper, w: 550)),
  );
}
