import 'package:flutter/material.dart';

/// 临时品牌图标：蓝色渐变圆角方块 + 白色电梯门 + 穿过门缝的视觉光幕光束。
///
/// 后续拿到正式设计图时，只需把这里替换为 `Image.asset('assets/logo.png')`
/// 并在 pubspec.yaml 中登记资源即可，调用方（启动页等）无需改动。
class EdviaLogo extends StatelessWidget {
  final double size;

  const EdviaLogo({super.key, this.size = 88});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: const _EdviaLogoPainter()),
      );
}

class _EdviaLogoPainter extends CustomPainter {
  const _EdviaLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final full = Offset.zero & size;
    final tile = RRect.fromRectAndRadius(full, Radius.circular(w * 0.26));

    // 蓝色渐变底
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF5BC2FF), Color(0xFF0A84FF), Color(0xFF0854E8)],
        stops: [0, 0.52, 1],
      ).createShader(full);
    canvas.drawRRect(tile, bg);

    // 高光与底部层次
    canvas.save();
    canvas.clipRRect(tile);
    final gloss = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.34),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.5));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.5), gloss);
    final depth = Paint()
      ..shader = LinearGradient(
        begin: Alignment.center,
        end: Alignment.bottomRight,
        colors: [Colors.transparent, const Color(0x55003080)],
      ).createShader(full);
    canvas.drawRect(full, depth);
    canvas.restore();

    // 门框
    final frame = Rect.fromLTWH(w * 0.215, h * 0.16, w * 0.57, h * 0.63);
    final frameRR = RRect.fromRectAndCorners(
      frame,
      topLeft: Radius.circular(w * 0.135),
      topRight: Radius.circular(w * 0.135),
      bottomLeft: Radius.circular(w * 0.035),
      bottomRight: Radius.circular(w * 0.035),
    );
    canvas.drawRRect(
      frameRR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.052
        ..color = Colors.white,
    );

    // 两扇门板（微微开启）
    final panelTop = h * 0.245;
    final panelBottom = h * 0.725;
    final gap = w * 0.085;
    final panelW = w * 0.175;
    final white = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          w * 0.5 - gap / 2 - panelW,
          panelTop,
          w * 0.5 - gap / 2,
          panelBottom,
        ),
        Radius.circular(w * 0.035),
      ),
      white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          w * 0.5 + gap / 2,
          panelTop,
          w * 0.5 + gap / 2 + panelW,
          panelBottom,
        ),
        Radius.circular(w * 0.035),
      ),
      white,
    );

    // 视觉光幕：门缝处三道光束（外发光 + 亮芯）
    final glow = Paint()
      ..color = const Color(0xCC9FE8FF)
      ..strokeWidth = w * 0.036
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.024);
    final core = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.026
      ..strokeCap = StrokeCap.round;
    for (final ty in const [0.345, 0.485, 0.625]) {
      final y = h * ty;
      canvas.drawLine(
        Offset(w * 0.5 - w * 0.062, y),
        Offset(w * 0.5 + w * 0.062, y),
        glow,
      );
      canvas.drawLine(
        Offset(w * 0.5 - w * 0.05, y),
        Offset(w * 0.5 + w * 0.05, y),
        core,
      );
    }

    // 底部地坎横条
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.245, h * 0.83, w * 0.755, h * 0.88),
        Radius.circular(h * 0.028),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant _EdviaLogoPainter oldDelegate) => false;
}
