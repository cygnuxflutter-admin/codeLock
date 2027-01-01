import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// The gold of the crown and the shield. Everything else on the Premium screen
/// follows the theme the user chose.
class PremiumColor {
  static const Color gold = Color(0xFFFFB020);
  static const Color goldDeep = Color(0xFFF08A00);

  static LinearGradient get accent => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          CodeLockColor.accentGradientStart,
          CodeLockColor.accentGradientEnd,
        ],
      );

  /// White or dark, whichever is easier to read on the accent colour.
  static Color get onAccent => [
        CodeLockColor.accentGradientStart,
        CodeLockColor.accentGradientEnd,
      ].any((color) => color.computeLuminance() > 0.36)
          ? const Color(0xFF14202E)
          : Colors.white;
}

/// The Premium button at the top of Home: a crown on a gold coin.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({Key? key, this.size = 32}) : super(key: key);

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD166), PremiumColor.goldDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: PremiumColor.goldDeep.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const CustomPaint(painter: _CrownPainter(Colors.white)),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint()
      ..color = color
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * 0.05;
    final crown = Path()
      ..moveTo(w * 0.27, h * 0.62)
      ..lineTo(w * 0.23, h * 0.36)
      ..lineTo(w * 0.385, h * 0.47)
      ..lineTo(w * 0.5, h * 0.28)
      ..lineTo(w * 0.615, h * 0.47)
      ..lineTo(w * 0.77, h * 0.36)
      ..lineTo(w * 0.73, h * 0.62)
      ..close();
    canvas.drawPath(crown, paint);
    canvas.drawPath(crown, paint..style = PaintingStyle.stroke);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(w * 0.27, h * 0.68, w * 0.73, h * 0.75),
            Radius.circular(w * 0.03)),
        paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_CrownPainter old) => old.color != color;
}

/// A shield whose lock opens once, with what the vault keeps around it.
class PremiumHero extends StatelessWidget {
  const PremiumHero({Key? key, required this.height}) : super(key: key);

  final double height;

  static final Map<IconData, Alignment> _around = {
    Icons.credit_card_rounded: const Alignment(-0.82, -0.02),
    Icons.key_rounded: const Alignment(-0.5, 0.72),
    Icons.public_rounded: const Alignment(0.55, -0.62),
    Icons.receipt_long_rounded: const Alignment(0.8, 0.35),
  };

  static const List<Alignment> _dots = [
    Alignment(-0.42, -0.72),
    Alignment(-0.92, 0.62),
    Alignment(0.42, 0.62),
    Alignment(0.9, -0.28),
  ];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter:
                    _RingPainter(PremiumColor.onAccent.withValues(alpha: 0.16)),
              ),
            ),
            for (final dot in _dots)
              Align(
                alignment: dot,
                child: const CircleAvatar(
                    radius: 3.5, backgroundColor: PremiumColor.gold),
              ),
            for (final item in _around.entries)
              Align(
                alignment: item.value,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: PremiumColor.onAccent.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: PremiumColor.onAccent.withValues(alpha: 0.3)),
                  ),
                  child: Icon(item.key, size: 21, color: PremiumColor.onAccent),
                ),
              ),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(
                    begin: MediaQuery.of(context).disableAnimations ? 1 : 0,
                    end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutBack,
                builder: (context, open, _) => CustomPaint(
                  size: Size(height * 0.52, height * 0.74),
                  painter: _LockPainter(open),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final radius in [0.52, 0.86, 1.2]) {
      canvas.drawCircle(size.center(Offset.zero), size.height * radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color;
}

/// [open] goes from 0, locked, to 1, open.
class _LockPainter extends CustomPainter {
  const _LockPainter(this.open);

  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final top = h * 0.40;
    final lift = h * 0.13 * open;

    // The left leg stays in the shield, the right one comes out.
    final left = w * 0.29, right = w * 0.71;
    final arc = Rect.fromLTRB(
        left, h * 0.19 - lift, right, h * 0.19 - lift + right - left);
    canvas.drawPath(
      Path()
        ..moveTo(left, top + h * 0.1)
        ..lineTo(left, arc.center.dy)
        ..arcTo(arc, 3.14159, 3.14159, false)
        ..lineTo(right, top + h * 0.1 - lift * 1.75),
      Paint()
        ..color = const Color(0xFFE6EBF0)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.1,
    );

    Path shield(double inset) {
      final l = w * 0.08 + inset, r = w * 0.92 - inset;
      final t = top + inset, b = h - inset * 1.25;
      return Path()
        ..moveTo(w / 2, t)
        ..quadraticBezierTo(w * 0.72, t + h * 0.015, r, t + h * 0.045)
        ..lineTo(r, t + (b - t) * 0.42)
        ..quadraticBezierTo(r - w * 0.02, t + (b - t) * 0.8, w / 2, b)
        ..quadraticBezierTo(
            l + w * 0.02, t + (b - t) * 0.8, l, t + (b - t) * 0.42)
        ..lineTo(l, t + h * 0.045)
        ..quadraticBezierTo(w * 0.28, t + h * 0.015, w / 2, t)
        ..close();
    }

    final outer = shield(0);
    canvas.drawShadow(outer, Colors.black, 8, true);
    // The white edge keeps it visible on a gold accent too.
    canvas.drawPath(
        outer,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = w * 0.045);
    canvas.drawPath(outer, Paint()..color = PremiumColor.goldDeep);
    canvas.drawPath(
      shield(w * 0.055),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD166), PremiumColor.gold],
        ).createShader(Offset.zero & size),
    );
    final hole = Paint()..color = const Color(0xFF3A2400);
    final center = Offset(w / 2, top + h * 0.22);
    canvas.drawCircle(center, w * 0.09, hole);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(w * 0.46, center.dy, w * 0.54, center.dy + h * 0.15),
            Radius.circular(w * 0.03)),
        hole);
  }

  @override
  bool shouldRepaint(_LockPainter old) => old.open != open;
}
