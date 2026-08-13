import 'package:flutter/material.dart';

/// A widget that performs a smooth entrance animation (opacity + slide)
/// EXACTLY ONCE on initial build/mount. Subsequent rebuilds (e.g. from setState,
/// theme toggles, stream updates, or back-navigation pops) will maintain full opacity
/// without re-triggering the animation or causing a flash/blink effect.
class StaggeredEntrance extends StatefulWidget {
  final int index;
  final Widget child;
  final double slideOffset;
  final Duration? duration;

  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.slideOffset = 20.0,
    this.duration,
  });

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<double> _slide;

  @override
  void initState() {
    super.initState();
    final animDuration = widget.duration ??
        Duration(milliseconds: 280 + (widget.index % 8) * 45);

    _controller = AnimationController(
      vsync: this,
      duration: animDuration,
    );

    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slide = Tween<double>(
      begin: widget.slideOffset,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (_controller.isCompleted) {
          return widget.child;
        }
        return Transform.translate(
          offset: Offset(0, _slide.value),
          child: Opacity(
            opacity: _opacity.value.clamp(0.0, 1.0),
            child: widget.child,
          ),
        );
      },
    );
  }
}
