import 'package:flutter/material.dart';

import '../core/scope.dart';
import '../core/theme.dart';

/// Serambi masjid yang cahayanya mengikuti waktu. Gambarnya maju pelan dan bergeser sedikit mengikuti penunjuk.
class SceneBackdrop extends StatefulWidget {
  const SceneBackdrop({
    super.key,
    this.alignment = const Alignment(0, -.1),
    this.shade = const [.42, .05, .62],
    this.still = false,
  });

  /// Berhenti bergerak, misalnya saat ada surah yang sedang dibaca di atasnya.
  final bool still;

  final Alignment alignment;

  /// Gelapnya lapisan di atas, tengah, dan bawah, supaya tulisan putih tetap terbaca.
  final List<double> shade;

  @override
  State<SceneBackdrop> createState() => _SceneBackdropState();
}

class _SceneBackdropState extends State<SceneBackdrop> with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(vsync: this, duration: const Duration(seconds: 26));
  Offset _p = Offset.zero;

  void _run() => context.calm || widget.still ? _drift.stop() : _drift.repeat(reverse: true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(SceneBackdrop old) {
    super.didUpdateWidget(old);
    if (old.still != widget.still) _run();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = context.app.scene;
    return MouseRegion(
      opaque: false,
      onHover: (e) {
        final s = context.size;
        if (s != null && !context.calm && !widget.still) {
          setState(() => _p = Offset(e.localPosition.dx / s.width - .5, e.localPosition.dy / s.height - .5));
        }
      },
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF12382C)),
            AnimatedBuilder(
              animation: _drift,
              builder: (_, child) {
                final v = Curves.easeInOut.transform(_drift.value);
                return Transform.scale(scale: 1.05 + v * .07, child: child);
              },
              child: AnimatedSlide(
                offset: Offset(-_p.dx * .025, -_p.dy * .02),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 1400),
                  layoutBuilder: (cur, prev) => Stack(fit: StackFit.expand, children: [...prev, ?cur]),
                  child: Image.asset(
                    'assets/scenes/${scene.name}.webp',
                    key: ValueKey(scene),
                    fit: BoxFit.cover,
                    alignment: widget.alignment,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                    frameBuilder: (_, image, frame, instant) => AnimatedOpacity(
                      opacity: frame == null && !instant ? 0 : 1,
                      duration: const Duration(milliseconds: 700),
                      child: image,
                    ),
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [for (final a in widget.shade) const Color(0xFF04130D).withValues(alpha: a)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
