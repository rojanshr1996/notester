import 'package:flutter/material.dart';
import 'package:notester/utils/app_colors.dart';

class SliverHeaderText extends StatelessWidget {
  final double maxHeight;
  final double minHeight;
  final int notesLength;
  final String imagePath;
  final bool onlyShowFavorite;

  const SliverHeaderText({
    super.key,
    required this.maxHeight,
    required this.minHeight,
    this.notesLength = 0,
    this.imagePath = "",
    required this.onlyShowFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final expandRatio = _calculateExpandRatio(constraints);
        final animation = AlwaysStoppedAnimation(expandRatio);

        return Stack(
          fit: StackFit.expand,
          children: [
            if (imagePath.isEmpty)
              Container(color: Theme.of(context).scaffoldBackgroundColor)
            else
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
              ),
            if (imagePath.isNotEmpty)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                  ),
                ),
              ),
            _buildTitle(context, animation),
          ],
        );
      },
    );
  }

  double _calculateExpandRatio(BoxConstraints constraints) {
    var expandRatio =
        (constraints.maxHeight - minHeight) / (maxHeight - minHeight);

    if (expandRatio > 1.0) expandRatio = 1.0;
    if (expandRatio < 0.0) expandRatio = 0.0;

    return expandRatio;
  }

  Align _buildTitle(BuildContext context, Animation<double> animation) {
    final textColor = imagePath.isNotEmpty
        ? AppColors.cLight
        : Theme.of(context).colorScheme.onSurface;

    final shadows = imagePath.isNotEmpty
        ? [
            Shadow(
              offset: const Offset(0, 1.5),
              blurRadius: 4.0,
              color: Colors.black.withValues(alpha: 0.6),
            ),
          ]
        : null;

    return Align(
      alignment: AlignmentTween(
              begin: Alignment.bottomCenter, end: Alignment.bottomLeft)
          .evaluate(animation),
      child: Container(
        margin: const EdgeInsets.only(bottom: 15, left: 20, right: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              onlyShowFavorite ? 'Favourites' : "All Notes",
              style: TextStyle(
                fontSize: Tween<double>(begin: 18, end: 32).evaluate(animation),
                color: textColor,
                shadows: shadows,
                fontWeight: FontWeight.w600,
              ),
            ),
            notesLength == 0
                ? const SizedBox()
                : Text(
                    notesLength == 1
                        ? "$notesLength note"
                        : "$notesLength notes",
                    style: TextStyle(
                      fontSize:
                          Tween<double>(begin: 0, end: 14).evaluate(animation),
                      color: textColor.withValues(alpha: 0.9),
                      shadows: shadows,
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
