import 'package:cached_network_image/cached_network_image.dart';
import 'package:notester/model/model.dart';
import 'package:notester/widgets/simple_circular_loader.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class EnlargeImage extends StatelessWidget {
  final ImageArgs imageArgs;

  const EnlargeImage({super.key, required this.imageArgs});

  @override
  Widget build(BuildContext context) {
    final transformationController = TransformationController();
    TapDownDetails? doubleTapDetails;

    void handleDoubleTapDown(TapDownDetails details) {
      doubleTapDetails = details;
    }

    void handleDoubleTap() {
      if (transformationController.value != Matrix4.identity()) {
        transformationController.value = Matrix4.identity();
      } else {
        final position = doubleTapDetails?.localPosition;
        transformationController.value = Matrix4.identity()
          ..translate(-position!.dx * 2, -position.dy * 2)
          ..scale(3.0);
      }
    }

    return SafeArea(
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: Stack(
          children: [
            Hero(
              tag: imageArgs.imageUrl,
              child: GestureDetector(
                onDoubleTap: handleDoubleTap,
                onDoubleTapDown: handleDoubleTapDown,
                child: InteractiveViewer(
                  transformationController: transformationController,
                  panEnabled: true, // Set it to false to prevent panning.
                  minScale: 1,
                  maxScale: 3,
                  child: SizedBox(
                    height: double.maxFinite,
                    width: double.maxFinite,
                    child: CachedNetworkImage(
                      memCacheHeight: 1500,
                      filterQuality: FilterQuality.none,
                      imageUrl: imageArgs.imageUrl,
                      placeholder: (context, url) =>
                          const Center(child: SimpleCircularLoader()),
                      fit: BoxFit.contain,
                      errorWidget: (context, url, error) => Center(
                        child: Icon(Icons.broken_image,
                            color: Theme.of(context).colorScheme.primary,
                            size: 100),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 15,
              top: 15,
              child: Align(
                alignment: Alignment.topLeft,
                child: Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(25)),
                  child: Center(
                    child: BackButton(
                      onPressed: () {
                        context.pop();
                      },
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
