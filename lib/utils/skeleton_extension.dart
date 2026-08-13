import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Extension on [Widget] to provide a clean, unified API for shimmer skeleton loading.
extension SkeletonizeExtension on Widget {
  /// Wraps the current widget with a [Skeletonizer] shimmer loader when [enabled] is `true`.
  Widget animateSkeleton({
    required bool enabled,
    bool ignoreContainers = false,
  }) {
    return Skeletonizer(
      enabled: enabled,
      ignoreContainers: ignoreContainers,
      child: this,
    );
  }

  /// Convenience method to display the widget tree with a shimmer skeleton effect.
  Widget asSkeleton({bool enabled = true}) {
    return animateSkeleton(enabled: enabled);
  }
}
