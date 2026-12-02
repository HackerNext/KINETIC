import 'package:flutter/material.dart';
import '../theme/brutal_theme.dart';

class BrutalCard extends StatefulWidget {
  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final Color shadowColor;
  final double borderWidth;
  final double borderRadius;
  final Offset shadowOffset;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const BrutalCard({
    super.key,
    required this.child,
    this.backgroundColor = BrutalColors.surfaceCharcoal,
    this.borderColor = BrutalColors.starkWhite,
    this.shadowColor = BrutalColors.starkWhite,
    this.borderWidth = 2.5,
    this.borderRadius = 10,
    this.shadowOffset = const Offset(4, 4),
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  State<BrutalCard> createState() => _BrutalCardState();
}

class _BrutalCardState extends State<BrutalCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool interactive = widget.onTap != null;
    final Offset currentOffset =
        (interactive && _pressed) ? const Offset(1, 1) : widget.shadowOffset;
    final double dx = (interactive && _pressed) ? 3.0 : 0.0;
    final double dy = (interactive && _pressed) ? 3.0 : 0.0;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      transform: Matrix4.translationValues(dx, dy, 0),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: widget.borderColor,
          width: widget.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.shadowColor,
            offset: currentOffset,
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      child: widget.child,
    );

    if (!interactive) return card;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: card,
    );
  }
}

class BrutalButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color borderColor;
  final Color shadowColor;
  final double borderWidth;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final bool fullWidth;

  const BrutalButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.backgroundColor = BrutalColors.accentYellow,
    this.borderColor = BrutalColors.pureBlack,
    this.shadowColor = BrutalColors.starkWhite,
    this.borderWidth = 2.5,
    this.borderRadius = 8,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.fullWidth = false,
  });

  @override
  State<BrutalButton> createState() => _BrutalButtonState();
}

class _BrutalButtonState extends State<BrutalButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final Offset shadowOffset =
        (_pressed && enabled) ? const Offset(1, 1) : const Offset(4, 4);
    final double shift = (_pressed && enabled) ? 3.0 : 0.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 65),
        width: widget.fullWidth ? double.infinity : null,
        transform: Matrix4.translationValues(shift, shift, 0),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: enabled ? widget.backgroundColor : const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: widget.borderColor,
            width: widget.borderWidth,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.shadowColor,
              offset: shadowOffset,
              blurRadius: 0,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Center(
          widthFactor: widget.fullWidth ? null : 1.0,
          child: widget.child,
        ),
      ),
    );
  }
}

class BrutalSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  const BrutalSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = BrutalColors.accentMint,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        width: 56,
        height: 30,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? activeColor : BrutalColors.bgPitch,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: value ? BrutalColors.pureBlack : BrutalColors.starkWhite,
            width: 2.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: BrutalColors.starkWhite,
              offset: Offset(2, 2),
              blurRadius: 0,
            ),
          ],
        ),
        child: Align(
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: value ? BrutalColors.pureBlack : BrutalColors.starkWhite,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}

class BrutalBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color borderColor;

  const BrutalBadge({
    super.key,
    required this.label,
    this.backgroundColor = BrutalColors.surfaceCharcoal,
    this.textColor = BrutalColors.starkWhite,
    this.borderColor = BrutalColors.starkWhite,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Text(
        label.toUpperCase(),
        style: BrutalTypography.mono(10, color: textColor),
      ),
    );
  }
}

class HazardStripePainter extends CustomPainter {
  final Color stripeColor;
  final double stripeWidth;
  final double gapWidth;

  const HazardStripePainter({
    this.stripeColor = const Color.fromRGBO(0, 0, 0, 0.08),
    this.stripeWidth = 14,
    this.gapWidth = 18,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = stripeColor
      ..style = PaintingStyle.fill;

    final double step = stripeWidth + gapWidth;
    final double maxSpan = size.width + size.height;

    for (double x = -size.height; x < maxSpan; x += step) {
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + stripeWidth, 0)
        ..lineTo(x + stripeWidth - size.height, size.height)
        ..lineTo(x - size.height, size.height)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant HazardStripePainter oldDelegate) {
    return oldDelegate.stripeColor != stripeColor ||
        oldDelegate.stripeWidth != stripeWidth ||
        oldDelegate.gapWidth != gapWidth;
  }
}
