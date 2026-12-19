import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../theme.dart';

/// Chunky "3D" button: darker bottom edge that presses down on tap.
class Chunky extends StatefulWidget {
  final Widget child;
  final Color color, edge;
  final Color? border;
  final VoidCallback? onTap;
  final double radius, depth;
  final double? width, height;
  final bool circle;
  final EdgeInsets padding;
  const Chunky({
    super.key,
    required this.child,
    this.color = C.blue,
    this.edge = C.blueD,
    this.border,
    this.onTap,
    this.radius = 16,
    this.depth = 5,
    this.width,
    this.height,
    this.circle = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  });

  factory Chunky.outline({
    Key? key,
    required Widget child,
    VoidCallback? onTap,
    Color? fill,
    Color line = C.line,
    Color edge = C.line,
    double radius = 16,
    EdgeInsets? padding,
    double? width,
  }) => Chunky(
    key: key,
    color: fill ?? C.card,
    edge: edge,
    border: line,
    onTap: onTap,
    radius: radius,
    width: width,
    padding:
        padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: child,
  );

  @override
  State<Chunky> createState() => _ChunkyState();
}

class _ChunkyState extends State<Chunky> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    final d = down && on ? widget.depth : 0.0;
    return GestureDetector(
      onTapDown: on
          ? (_) {
              setState(() => down = true);
              try {
                if (app.hapticsEnabled) HapticFeedback.selectionClick();
              } catch (_) {} // haptics may be unsupported (web)
            }
          : null,
      onTapUp: on ? (_) => setState(() => down = false) : null,
      onTapCancel: on ? () => setState(() => down = false) : null,
      onTap: widget.onTap,
      child: Padding(
        padding: EdgeInsets.only(bottom: widget.depth),
        child: AnimatedContainer(
          duration: Duration(milliseconds: down ? 50 : 140),
          curve: down
              ? Curves.easeOut
              : Curves.easeOutBack, // quick press, springy release
          transform: Matrix4.translationValues(0, d, 0),
          width: widget.width,
          height: widget.height,
          padding: widget.padding,
          alignment: widget.circle || widget.width != null
              ? Alignment.center
              : null,
          decoration: BoxDecoration(
            color: widget.color,
            shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.circle
                ? null
                : BorderRadius.circular(widget.radius),
            border: widget.border == null
                ? null
                : Border.all(color: widget.border!, width: 2),
            boxShadow: [
              BoxShadow(
                color: widget.edge,
                offset: Offset(0, widget.depth - d),
                blurRadius: 0,
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Full-width primary action button.
class BigButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color, edge;
  const BigButton(
    this.label, {
    super.key,
    this.onTap,
    this.color = C.green,
    this.edge = C.greenD,
  });
  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return Chunky(
      onTap: onTap,
      color: off ? C.locked : color,
      edge: off ? C.line : edge,
      width: double.infinity,
      child: Text(
        label,
        style: ts(
          17,
          color: off ? C.lineD : Colors.white,
        ).copyWith(letterSpacing: 1),
      ),
    );
  }
}
