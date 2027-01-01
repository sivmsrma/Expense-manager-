import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/s24_studio_config.dart';

class KwgtPreviewCanvas extends StatelessWidget {
  final S24StudioConfig config;
  final String widgetKind; // 'clock' | 'music' | 'finance' | 'countdown' | 'utility'
  final String balanceText;
  final String todaySpentText;
  final String safeSpendText;

  const KwgtPreviewCanvas({
    super.key,
    required this.config,
    required this.widgetKind,
    required this.balanceText,
    required this.todaySpentText,
    required this.safeSpendText,
  });

  @override
  Widget build(BuildContext context) {
    final isSquare = config.widgetShape == 'circle' ||
        config.widgetShape == 'scallop' ||
        config.widgetShape == 'clover';

    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(config.primaryColorHex).withValues(alpha: 0.45),
            Color(config.secondaryColorHex).withValues(alpha: 0.65),
            const Color(0xFF0F172A),
          ],
        ),
      ),
      child: Center(
        child: SizedBox(
          width: isSquare && widgetKind == 'clock' ? 176 : 290,
          height: isSquare && widgetKind == 'clock' ? 176 : 148,
          child: CustomPaint(
            painter: _KwgtPreviewPainter(
              config: config,
              widgetKind: widgetKind,
              balanceText: balanceText,
              todaySpentText: todaySpentText,
              safeSpendText: safeSpendText,
            ),
          ),
        ),
      ),
    );
  }
}

class _KwgtPreviewPainter extends CustomPainter {
  final S24StudioConfig config;
  final String widgetKind;
  final String balanceText;
  final String todaySpentText;
  final String safeSpendText;

  _KwgtPreviewPainter({
    required this.config,
    required this.widgetKind,
    required this.balanceText,
    required this.todaySpentText,
    required this.safeSpendText,
  });

  Path _buildShapePath(Size size) {
    final w = size.width;
    final h = size.height;
    final shape = (widgetKind != 'clock' && config.widgetShape == 'circle')
        ? 'squircle'
        : config.widgetShape;
    final rect = Rect.fromLTWH(4, 4, w - 8, h - 8);
    final path = Path();

    switch (shape) {
      case 'pill':
        final r = math.min(rect.width, rect.height) / 2;
        path.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
      case 'circle':
        final r = math.min(rect.width, rect.height) / 2;
        path.addOval(Rect.fromCircle(center: Offset(w / 2, h / 2), radius: r));
      case 'scallop':
        final cx = w / 2;
        final cy = h / 2;
        final baseR = math.min(rect.width, rect.height) * 0.44;
        final amp = baseR * 0.09;
        const steps = 120;
        for (var i = 0; i <= steps; i++) {
          final theta = (i / steps) * 2 * math.pi;
          final r = baseR + amp * math.cos(12 * theta);
          final x = cx + r * math.cos(theta);
          final y = cy + r * math.sin(theta);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
      case 'clover':
        final cx = w / 2;
        final cy = h / 2;
        final rx = rect.width * 0.45;
        final ry = rect.height * 0.45;
        const steps = 120;
        for (var i = 0; i <= steps; i++) {
          final t = (i / steps) * 2 * math.pi;
          final mod = 0.88 + 0.12 * math.cos(4 * t);
          final x = cx + rx * mod * math.cos(t);
          final y = cy + ry * mod * math.sin(t);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
      default:
        path.addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(24)));
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildShapePath(size);
    final primary = Color(config.primaryColorHex);
    final secondary = Color(config.secondaryColorHex);
    final isLight = config.widgetThemeStyle == 'light' ||
        config.widgetThemeStyle == 'pixel_pastel';

    if (config.widgetShadowEnabled) {
      canvas.drawShadow(path, Colors.black.withValues(alpha: 0.45), 8, false);
    }

    final fillPaint = Paint()..style = PaintingStyle.fill;
    switch (config.widgetThemeStyle) {
      case 'amoled':
        fillPaint.color = const Color(0xFF0A0E17).withValues(
          alpha: config.widgetOpacity,
        );
      case 'light':
        fillPaint.color = Colors.white.withValues(alpha: config.widgetOpacity);
      case 'pixel_pastel':
        fillPaint.color = Color.lerp(primary, Colors.white, 0.72)!.withValues(
          alpha: config.widgetOpacity,
        );
      case 'gradient':
        fillPaint.shader = LinearGradient(
          colors: [
            primary.withValues(alpha: config.widgetOpacity),
            secondary.withValues(alpha: config.widgetOpacity),
          ],
        ).createShader(Offset.zero & size);
      default:
        fillPaint.color = const Color(0xFF1E293B).withValues(
          alpha: config.widgetOpacity,
        );
    }
    canvas.drawPath(path, fillPaint);

    if (config.widgetBorderWidth > 0) {
      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = config.widgetBorderWidth
        ..color = isLight
            ? primary.withValues(alpha: 0.4)
            : Colors.white.withValues(alpha: 0.45);
      canvas.drawPath(path, borderPaint);
    }

    final textColor = isLight ? const Color(0xFF1E293B) : Colors.white;
    final mutedColor =
        isLight ? const Color(0xFF475569) : Colors.white.withValues(alpha: 0.75);
    final fontFamily = config.fontStyle == 'mono' ? 'monospace' : null;
    final ts = config.widgetTextScale;

    void drawText(
      String text,
      Offset offset, {
      required double fontSize,
      Color? color,
      FontWeight weight = FontWeight.normal,
      TextAlign align = TextAlign.left,
      double? maxWidth,
    }) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color ?? textColor,
            fontSize: fontSize * ts,
            fontWeight: weight,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: align,
        maxLines: 1,
      )..layout(maxWidth: maxWidth ?? size.width - 28);
      final dx = align == TextAlign.center
          ? offset.dx - tp.width / 2
          : offset.dx;
      tp.paint(canvas, Offset(dx, offset.dy));
    }

    final now = DateTime.now();
    final rawHour = config.use24HourClock
        ? now.hour
        : (now.hour % 12 == 0 ? 12 : now.hour % 12);
    final hh = rawHour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final bal = config.maskWidgetBalance ? '••••' : balanceText;

    switch (widgetKind) {
      case 'music':
        final discPaint = Paint()
          ..shader = LinearGradient(
            colors: [primary, secondary],
          ).createShader(const Rect.fromLTWH(20, 32, 68, 68));
        if (config.musicWidgetStyle == 'vinyl_card') {
          canvas.drawCircle(const Offset(56, 74), 34, discPaint);
          canvas.drawCircle(
            const Offset(56, 74),
            10,
            Paint()..color = const Color(0xFF0F172A),
          );
        } else {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(24, 38, 66, 66),
              const Radius.circular(16),
            ),
            discPaint,
          );
          drawText('♫', const Offset(57, 56), fontSize: 24, align: TextAlign.center, color: Colors.white);
        }
        drawText('Midnight Synth', const Offset(104, 36), fontSize: 16, weight: FontWeight.bold);
        drawText('Live Music Sync', const Offset(104, 58), fontSize: 11.5, color: mutedColor);
        drawText('⏮    ▶    ⏭', const Offset(104, 88), fontSize: 17, color: config.widgetThemeStyle == 'gradient' ? Colors.white : primary, weight: FontWeight.bold);

      case 'finance':
        drawText('Total Balance', const Offset(22, 22), fontSize: 11, color: mutedColor);
        drawText(bal, const Offset(22, 40), fontSize: 24, weight: FontWeight.bold);
        drawText('Spent: $todaySpentText • Safe: $safeSpendText', const Offset(22, 78), fontSize: 11, color: mutedColor);
        drawText('+ Tap to Quick Add Expense', const Offset(22, 104), fontSize: 12, weight: FontWeight.bold, color: config.widgetThemeStyle == 'gradient' ? Colors.white : primary);

      case 'countdown':
        final center = const Offset(66, 74);
        canvas.drawCircle(
          center,
          36,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..color = Colors.white.withValues(alpha: 0.2),
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: 36),
          -math.pi / 2,
          math.pi * 1.65,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 8
            ..color = primary,
        );
        drawText('84%', const Offset(66, 63), fontSize: 15, weight: FontWeight.bold, align: TextAlign.center);
        drawText(config.countdownLabel, const Offset(118, 42), fontSize: 13, weight: FontWeight.bold);
        drawText('${config.countdownDays}d left', const Offset(118, 64), fontSize: 20, weight: FontWeight.bold, color: config.widgetThemeStyle == 'gradient' ? Colors.white : primary);
        drawText('Battery & Goal Ring', const Offset(118, 96), fontSize: 10.5, color: mutedColor);

      case 'utility':
        drawText('PIXEL & S24 SYSTEM HUB', const Offset(22, 22), fontSize: 10, weight: FontWeight.bold, color: config.widgetThemeStyle == 'gradient' ? Colors.white : primary);
        drawText('RAM 4.2 GB • Disk 118 GB • ⚡ 84%', const Offset(22, 48), fontSize: 14, weight: FontWeight.bold);
        drawText('“${config.customQuote}”', const Offset(22, 86), fontSize: 12, color: mutedColor);

      default: // clock
        if (config.clockFaceStyle == 'analog_minimal' ||
            config.clockFaceStyle == 'pixel_scallop' ||
            config.clockFaceStyle == 'pixel_clover') {
          final cx = size.width / 2;
          final cy = size.height / 2;
          final r = math.min(size.width, size.height) * 0.30;
          canvas.drawCircle(
            Offset(cx, cy),
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = primary.withValues(alpha: 0.45),
          );
          canvas.drawLine(
            Offset(cx, cy),
            Offset(cx + r * 0.45, cy - r * 0.25),
            Paint()
              ..strokeWidth = 4
              ..strokeCap = StrokeCap.round
              ..color = textColor,
          );
          canvas.drawLine(
            Offset(cx, cy),
            Offset(cx - r * 0.2, cy - r * 0.68),
            Paint()
              ..strokeWidth = 2.5
              ..strokeCap = StrokeCap.round
              ..color = primary,
          );
        } else if (config.clockFaceStyle == 'flip_card') {
          final tilePaint = Paint()
            ..color = isLight
                ? const Color(0xFFF1F5F9)
                : const Color(0xFF0F172A).withValues(alpha: 0.7);
          final tileW = (size.width - 52) / 2;
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(20, 26, tileW, size.height - 62), const Radius.circular(14)),
            tilePaint,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(32 + tileW, 26, tileW, size.height - 62), const Radius.circular(14)),
            tilePaint,
          );
          drawText(hh, Offset(20 + tileW / 2, 46), fontSize: 34, weight: FontWeight.bold, align: TextAlign.center);
          drawText(mm, Offset(32 + tileW + tileW / 2, 46), fontSize: 34, weight: FontWeight.bold, align: TextAlign.center);
        } else if (config.clockFaceStyle == 'finance_combo') {
          drawText('$hh:$mm', const Offset(24, 24), fontSize: 30, weight: FontWeight.bold);
          drawText('Bal: $bal', const Offset(24, 80), fontSize: 14, weight: FontWeight.bold, color: config.widgetThemeStyle == 'gradient' ? Colors.white : primary);
          drawText('Safe today: $safeSpendText', const Offset(24, 104), fontSize: 11, color: mutedColor);
        } else {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(22, 26, 6, size.height - 52), const Radius.circular(3)),
            Paint()..color = primary,
          );
          drawText(hh, const Offset(38, 22), fontSize: 38, weight: FontWeight.bold);
          drawText(mm, const Offset(38, 68), fontSize: 38, weight: FontWeight.bold, color: config.widgetThemeStyle == 'gradient' ? Colors.white : primary);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _KwgtPreviewPainter old) =>
      old.config != config ||
      old.widgetKind != widgetKind ||
      old.balanceText != balanceText;
}
