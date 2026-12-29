import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Exact BrandLogo icon + wordmark matching `BrandLogo.tsx` and Chrome Extension.
class BrandLogoWidget extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final bool showText;

  const BrandLogoWidget({
    super.key,
    this.iconSize = 30,
    this.fontSize = 16,
    this.showText = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size.square(iconSize),
          painter: _BrandIconPainter(),
        ),
        if (showText) ...[
          const SizedBox(width: 10),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: isDark ? Colors.white : AppTheme.textDark,
              ),
              children: [
                const TextSpan(text: 'Social Engage '),
                TextSpan(
                  text: 'AI',
                  style: TextStyle(
                    color: isDark ? AppTheme.accentCyan : const Color(0xFF4F46E5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BrandIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final rect = Rect.fromLTWH(1.5 * s, 1.5 * s, 21 * s, 21 * s);
    final gradPaint = Paint()
      ..shader = AppTheme.logoGradient.createShader(rect);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(6.5 * s)),
      gradPaint,
    );

    // Chat bubble
    final bubble = Path()
      ..moveTo(8.4 * s, 6.2 * s)
      ..lineTo(15.6 * s, 6.2 * s)
      ..cubicTo(17.2 * s, 6.2 * s, 18.4 * s, 7.4 * s, 18.4 * s, 9.0 * s)
      ..lineTo(18.4 * s, 13.4 * s)
      ..cubicTo(18.4 * s, 15.0 * s, 17.2 * s, 16.2 * s, 15.6 * s, 16.2 * s)
      ..lineTo(10.6 * s, 16.2 * s)
      ..lineTo(6.6 * s, 18.8 * s)
      ..lineTo(7.6 * s, 15.9 * s)
      ..cubicTo(6.4 * s, 15.4 * s, 5.6 * s, 14.5 * s, 5.6 * s, 13.4 * s)
      ..lineTo(5.6 * s, 9.0 * s)
      ..cubicTo(5.6 * s, 7.4 * s, 6.8 * s, 6.2 * s, 8.4 * s, 6.2 * s)
      ..close();

    canvas.drawPath(bubble, Paint()..color = Colors.white);

    // 4-point AI sparkle
    final sparkle = Path()
      ..moveTo(11.8 * s, 8.3 * s)
      ..lineTo(12.7 * s, 10.6 * s)
      ..lineTo(15.0 * s, 11.5 * s)
      ..lineTo(12.7 * s, 12.4 * s)
      ..lineTo(11.8 * s, 14.7 * s)
      ..lineTo(10.9 * s, 12.4 * s)
      ..lineTo(8.6 * s, 11.5 * s)
      ..lineTo(10.9 * s, 10.6 * s)
      ..close();

    canvas.drawPath(sparkle, gradPaint);
    canvas.drawCircle(Offset(15.6 * s, 8.7 * s), 1.0 * s, gradPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Website-matching glassmorphic card (`glass-card` from `globals.css`).
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final bool highlightBorder;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.highlightBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.glassTopDark, AppTheme.glassBottomDark],
              )
            : null,
        color: isDark ? null : Colors.white,
        border: Border.all(
          color: isDark
              ? (highlightBorder ? AppTheme.borderGlowDark : AppTheme.borderSubtleDark)
              : (highlightBorder ? const Color(0xFF6366F1) : AppTheme.borderLight),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? const Color(0x99030616)
                : const Color(0x140F172A),
            blurRadius: isDark ? 24 : 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Website-matching neon cyan-indigo-violet pill CTA button (`btn-neon-primary`).
class NeonButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final bool loading;

  const NeonButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    return Opacity(
      opacity: disabled ? 0.6 : 1.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppTheme.brandGradient,
          borderRadius: BorderRadius.circular(999),
          boxShadow: disabled
              ? const []
              : const [
                  BoxShadow(
                    color: Color(0x556366F1),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Center(
                child: loading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : DefaultTextStyle(
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                        child: IconTheme(
                          data: const IconThemeData(color: Colors.white, size: 18),
                          child: child,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact pill badge matching website `Badge` primitive.
class BrandPillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const BrandPillBadge({
    super.key,
    required this.label,
    this.color = AppTheme.accentCyan,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
