import 'package:flutter/material.dart';

class NeoCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final double rotation; // In radians, for tilted/asymmetric cards

  const NeoCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.rotation = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    Widget card = Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF1D1D1D),
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );

    if (rotation != 0.0) {
      return Transform.rotate(
        angle: rotation,
        child: card,
      );
    }

    return card;
  }
}
