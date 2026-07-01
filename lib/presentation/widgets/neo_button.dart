import 'package:flutter/material.dart';

class NeoButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final double height;
  final double? width;

  const NeoButton({
    super.key,
    required this.child,
    this.onPressed,
    this.color = const Color(0xFFFFDE43),
    this.height = 54,
    this.width,
  });

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    return GestureDetector(
      onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        width: widget.width,
        height: widget.height,
        transform: _isPressed
            ? Matrix4.translationValues(3, 3, 0)
            : Matrix4.translationValues(0, 0, 0),
        decoration: BoxDecoration(
          color: isEnabled ? widget.color : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1D1D1D), width: 3),
          boxShadow: _isPressed
              ? [
                  const BoxShadow(
                    color: Color(0xFF1D1D1D),
                    offset: Offset(1, 1),
                    blurRadius: 0,
                  )
                ]
              : [
                  const BoxShadow(
                    color: Color(0xFF1D1D1D),
                    offset: Offset(4, 4),
                    blurRadius: 0,
                  )
                ],
        ),
        alignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}
