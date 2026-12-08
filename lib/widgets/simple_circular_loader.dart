import 'package:flutter/material.dart';
import 'package:notester/utils/skeleton_extension.dart';

class SimpleCircularLoader extends StatelessWidget {
  /// Species the color of the loader
  final Color? color;

  /// The stroke width property maintained for API compatibility
  final double strokeWidth;

  /// The amount of space by which to inset the child.
  final EdgeInsetsGeometry? padding;

  /// Optional background color
  final Color? backgroundColor;

  final double? buttonSize;

  const SimpleCircularLoader(
      {super.key,
      this.color,
      this.strokeWidth = 6.0,
      this.padding,
      this.backgroundColor,
      this.buttonSize});

  @override
  Widget build(BuildContext context) {
    final size = buttonSize ?? 24.0;
    return Padding(
      padding: padding ?? const EdgeInsets.all(4.0),
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).colorScheme.primaryContainer,
          shape: BoxShape.circle,
        ),
      ).asSkeleton(enabled: true),
    );
  }
}
