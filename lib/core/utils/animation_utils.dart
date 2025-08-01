import 'package:flutter/material.dart';
import 'dart:math' as math;

class AnimationUtils {
  static void animateCardToFavorite({
    required BuildContext context,
    required GlobalKey sourceKey,
    required GlobalKey targetKey,
    Duration duration = const Duration(milliseconds: 800),
  }) {
    final overlay = Overlay.of(context);
    if (overlay == null) return;

    // Get source widget position
    final sourceRenderBox =
        sourceKey.currentContext?.findRenderObject() as RenderBox?;
    if (sourceRenderBox == null) return;

    final sourcePosition = sourceRenderBox.localToGlobal(Offset.zero);
    final sourceSize = sourceRenderBox.size;

    // Get target widget position (favorite icon)
    final targetRenderBox =
        targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (targetRenderBox == null) return;

    final targetPosition = targetRenderBox.localToGlobal(Offset.zero);
    final targetSize = targetRenderBox.size;

    // Create an OverlayEntry
    final overlayEntry = OverlayEntry(
      builder: (context) {
        return _FlyingCardAnimation(
          startPosition: sourcePosition,
          endPosition: targetPosition,
          startSize: sourceSize,
          endSize: targetSize,
          duration: duration,
        );
      },
    );

    overlay.insert(overlayEntry);

    // Remove overlay after animation completes
    Future.delayed(duration, () {
      overlayEntry.remove();
    });
  }
}

class _FlyingCardAnimation extends StatefulWidget {
  final Offset startPosition;
  final Offset endPosition;
  final Size startSize;
  final Size endSize;
  final Duration duration;

  const _FlyingCardAnimation({
    required this.startPosition,
    required this.endPosition,
    required this.startSize,
    required this.endSize,
    required this.duration,
  });

  @override
  State<_FlyingCardAnimation> createState() => _FlyingCardAnimationState();
}

class _FlyingCardAnimationState extends State<_FlyingCardAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Offset _calculateBezier(Offset start, Offset control, Offset end, double t) {
    // Quadratic Bézier formula:
    // B(t) = (1 - t)^2 * start + 2(1 - t)t * control + t^2 * end
    return Offset(
      math.pow(1 - t, 2) * start.dx +
          2 * (1 - t) * t * control.dx +
          math.pow(t, 2) * end.dx,
      math.pow(1 - t, 2) * start.dy +
          2 * (1 - t) * t * control.dy +
          math.pow(t, 2) * end.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mid control point to create an arc (higher y to create a curve)
    final controlPoint = Offset(
      (widget.startPosition.dx + widget.endPosition.dx) / 2,
      widget.startPosition.dy - 120, // lift the arc upwards
    );

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final t = _animation.value;

        // Get curved path position
        final position = _calculateBezier(
          widget.startPosition,
          controlPoint,
          widget.endPosition,
          t,
        );

        // Size interpolation
        final width =
            widget.startSize.width +
            (widget.endSize.width - widget.startSize.width) * t;
        final height =
            widget.startSize.height +
            (widget.endSize.height - widget.startSize.height) * t;

        return Positioned(
          left: position.dx,
          top: position.dy,
          child: Opacity(
            opacity: 1 - t * 0.5, // gradually fade out
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: Colors.pinkAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
