import 'package:flutter/material.dart';

class HologramFace extends StatefulWidget {
  final String mode;
  const HologramFace({super.key, required this.mode});
  @override State<HologramFace> createState() => _HologramFaceState();
}
class _HologramFaceState extends State<HologramFace> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  @override void dispose() { c.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => AnimatedBuilder(animation: c, builder: (_, __) =>
    SizedBox(width: 290, height: 290, child: CustomPaint(painter: _FacePainter(c.value, widget.mode))));
}
class _FacePainter extends CustomPainter {
  final double t; final String mode;
  _FacePainter(this.t, this.mode);
  @override void paint(Canvas canvas, Size s) {
    final cyan = const Color(0xFF36EAF5);
    final glow = Paint()..color = cyan.withOpacity(.16 + t*.12)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22);
    final line = Paint()..color = cyan.withOpacity(.75)..style = PaintingStyle.stroke..strokeWidth = 2.2;
    final thin = Paint()..color = cyan.withOpacity(.38)..style = PaintingStyle.stroke..strokeWidth = 1;
    final r = Rect.fromLTWH(50, 22, 190, 235);
    canvas.drawOval(r, glow);
    canvas.drawOval(r, line);
    final eyeY = 112.0;
    for (final x in [103.0, 187.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, eyeY), width: 36, height: 12), line);
      canvas.drawCircle(Offset(x, eyeY), 3.5 + t*1.5, Paint()..color = cyan);
    }
    final mouth = Path()..moveTo(119, 177)..quadraticBezierTo(145, mode == 'speaking' ? 193 + t*12 : 190, 171, 177);
    canvas.drawPath(mouth, line);
    for (int i=0;i<9;i++) {
      final y = 42.0 + i*25;
      canvas.drawLine(Offset(60,y), Offset(230,y), thin);
    }
    canvas.drawArc(Rect.fromLTWH(35, 8, 220, 260), 3.2, 2.9, false, thin);
    canvas.drawArc(Rect.fromLTWH(45, 16, 200, 245), 0.1, 2.8, false, thin);
  }
  @override bool shouldRepaint(covariant _FacePainter old) => old.t != t || old.mode != mode;
}
