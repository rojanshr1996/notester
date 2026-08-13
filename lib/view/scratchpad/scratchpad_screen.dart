import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:intl/intl.dart';
import 'package:notester/presentation/cubits/theme/theme_cubit.dart';
import 'package:notester/presentation/cubits/theme/theme_state.dart';
import 'package:notester/view/notes/color_slider.dart';
import 'package:notester/widgets/simple_circular_loader.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:screenshot/screenshot.dart';
import 'package:scribble/scribble.dart';

class ScratchpadScreen extends StatefulWidget {
  const ScratchpadScreen({super.key});

  @override
  State<ScratchpadScreen> createState() => _ScratchpadScreenState();
}

class _ScratchpadScreenState extends State<ScratchpadScreen> {
  late ScribbleNotifier notifier;
  late ValueNotifier<Color> selectedColorNotifier;
  late ValueNotifier<double> strokeWidthNotifier;
  late ValueNotifier<bool> isEraserNotifier;
  late ValueNotifier<bool> isSavingNotifier;
  late ScreenshotController screenshotController;
  bool _isThemeInitialized = false;

  @override
  void initState() {
    super.initState();
    screenshotController = ScreenshotController();
    notifier = ScribbleNotifier();

    selectedColorNotifier = ValueNotifier<Color>(Colors.black);
    strokeWidthNotifier = ValueNotifier<double>(3.0);
    isEraserNotifier = ValueNotifier<bool>(false);
    isSavingNotifier = ValueNotifier<bool>(false);

    notifier.setStrokeWidth(3.0);
  }

  @override
  void dispose() {
    notifier.dispose();
    selectedColorNotifier.dispose();
    strokeWidthNotifier.dispose();
    isEraserNotifier.dispose();
    isSavingNotifier.dispose();
    super.dispose();
  }

  void _syncThemeColor(bool isDarkMode) {
    if (!_isThemeInitialized) {
      _isThemeInitialized = true;
      final defaultColor = isDarkMode ? Colors.white : Colors.black;
      selectedColorNotifier.value = defaultColor;
      notifier.setColor(defaultColor);
    }
  }

  Future<void> _saveToGallery() async {
    if (isSavingNotifier.value) return;

    isSavingNotifier.value = true;

    try {
      PermissionStatus status;

      if (await Permission.photos.isGranted ||
          await Permission.storage.isGranted) {
        status = PermissionStatus.granted;
      } else {
        status = await Permission.photos.request();

        if (status.isDenied || status.isPermanentlyDenied) {
          status = await Permission.storage.request();
        }
      }

      final canProceed = status.isGranted || status.isLimited;

      if (!canProceed && status.isPermanentlyDenied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Storage permission is required. Please enable it in settings.',
                style: TextStyle(color: Theme.of(context).colorScheme.onError),
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
                textColor: Theme.of(context).colorScheme.onError,
              ),
            ),
          );
        }
        isSavingNotifier.value = false;
        return;
      }

      final Uint8List? imageBytes =
          await screenshotController.capture(pixelRatio: 3.0);

      if (imageBytes == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to capture screenshot',
                style: TextStyle(color: Theme.of(context).colorScheme.onError),
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
        isSavingNotifier.value = false;
        return;
      }

      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'scratchpad_$timestamp';

      final result = await ImageGallerySaverPlus.saveImage(
        imageBytes,
        quality: 100,
        name: fileName,
      );

      if (mounted) {
        if (result['isSuccess'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Saved to gallery: $fileName.png',
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onPrimary),
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to save image',
                style: TextStyle(color: Theme.of(context).colorScheme.onError),
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error saving image: $e',
              style: TextStyle(color: Theme.of(context).colorScheme.onError),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        isSavingNotifier.value = false;
      }
    }
  }

  Future<void> _showClearConfirmationDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
            side: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.15),
            ),
          ),
          title: Text(
            'Clear Scratch Pad?',
            softWrap: true,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          content: Text(
            'This will erase all current drawings on the scratch pad. Are you sure?',
            softWrap: true,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Clear',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onError,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      notifier.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ThemeCubit, ThemeState>(
      listener: (context, themeState) {
        final isDark = themeState.isDarkTheme;
        if (isDark && selectedColorNotifier.value == Colors.black) {
          selectedColorNotifier.value = Colors.white;
          if (!isEraserNotifier.value) {
            notifier.setColor(Colors.white);
          }
        } else if (!isDark && selectedColorNotifier.value == Colors.white) {
          selectedColorNotifier.value = Colors.black;
          if (!isEraserNotifier.value) {
            notifier.setColor(Colors.black);
          }
        }
      },
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, themeState) {
          _syncThemeColor(themeState.isDarkTheme);

          final theme = Theme.of(context);
          final backgroundColor = theme.scaffoldBackgroundColor;
          final cardColor = theme.colorScheme.surface;
          final shadowColor = theme.colorScheme.shadow;
          final outlineColor = theme.colorScheme.outline;

          return Scaffold(
            backgroundColor: backgroundColor,
            appBar: AppBar(
              title: Text(
                'Scratch Pad',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              backgroundColor: theme.primaryColor,
              surfaceTintColor: Colors.transparent,
              elevation: 3,
              shadowColor: shadowColor,
              iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
              actions: [
                ValueListenableBuilder<bool>(
                  valueListenable: isSavingNotifier,
                  builder: (context, isSaving, _) {
                    return IconButton(
                      icon: isSaving
                          ? const SimpleCircularLoader(buttonSize: 20)
                          : const Icon(Icons.save_rounded),
                      tooltip: 'Save to Gallery',
                      color: theme.colorScheme.onSurface,
                      onPressed: isSaving ? null : _saveToGallery,
                    );
                  },
                ),
                SizedBox(width: 8.w),
              ],
            ),
            body: Stack(
              children: [
                // Drawing Canvas Area
                Screenshot(
                  controller: screenshotController,
                  child: Container(
                    color: backgroundColor,
                    child: Scribble(
                      notifier: notifier,
                      drawPen: true,
                    ),
                  ),
                ),

                // Top Right Floating Action Controls (Undo / Redo / Clear)
                Positioned(
                  top: 16.h,
                  right: 16.w,
                  child: Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: outlineColor.withValues(alpha: 0.15),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ValueListenableBuilder<void>(
                          valueListenable: notifier,
                          builder: (context, _, __) {
                            return IconButton(
                              icon: Icon(
                                Icons.undo_rounded,
                                color: notifier.canUndo
                                    ? theme.iconTheme.color
                                    : theme.disabledColor,
                              ),
                              tooltip: 'Undo',
                              onPressed:
                                  notifier.canUndo ? notifier.undo : null,
                            );
                          },
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: outlineColor.withValues(alpha: 0.1),
                        ),
                        ValueListenableBuilder<void>(
                          valueListenable: notifier,
                          builder: (context, _, __) {
                            return IconButton(
                              icon: Icon(
                                Icons.redo_rounded,
                                color: notifier.canRedo
                                    ? theme.iconTheme.color
                                    : theme.disabledColor,
                              ),
                              tooltip: 'Redo',
                              onPressed:
                                  notifier.canRedo ? notifier.redo : null,
                            );
                          },
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: outlineColor.withValues(alpha: 0.1),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: theme.colorScheme.error,
                          ),
                          tooltip: 'Clear Pad',
                          onPressed: _showClearConfirmationDialog,
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Floating Tool Panel
                Positioned(
                  bottom: 16.h,
                  left: 16.w,
                  right: 16.w,
                  child: Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(
                        color: outlineColor.withValues(alpha: 0.15),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Tool Switcher (Pen vs Eraser)
                        ValueListenableBuilder<bool>(
                          valueListenable: isEraserNotifier,
                          builder: (context, isEraser, _) {
                            return _buildToolSelector(isEraser);
                          },
                        ),
                        SizedBox(height: 12.h),

                        // Color Palette Slider
                        ValueListenableBuilder<Color>(
                          valueListenable: selectedColorNotifier,
                          builder: (context, selectedColor, _) {
                            return ColorSlider(
                              noteColor: selectedColor,
                              callBackColorTapped: (color) {
                                selectedColorNotifier.value = color;
                                isEraserNotifier.value = false;
                                notifier.setColor(color);
                              },
                            );
                          },
                        ),
                        SizedBox(height: 12.h),

                        // Stroke Width Slider & Live Preview
                        ValueListenableBuilder<double>(
                          valueListenable: strokeWidthNotifier,
                          builder: (context, strokeWidth, _) {
                            return ValueListenableBuilder<bool>(
                              valueListenable: isEraserNotifier,
                              builder: (context, isEraser, _) {
                                return ValueListenableBuilder<Color>(
                                  valueListenable: selectedColorNotifier,
                                  builder: (context, selectedColor, _) {
                                    return _buildStrokeWidthControl(
                                      strokeWidth,
                                      isEraser,
                                      selectedColor,
                                    );
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildToolSelector(bool isEraser) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final onSurfaceColor = theme.colorScheme.onSurface;

    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegmentButton(
              icon: Icons.edit_rounded,
              label: 'Pen',
              isSelected: !isEraser,
              activeBg: primaryColor,
              activeFg: theme.colorScheme.onPrimary,
              inactiveFg: onSurfaceColor.withValues(alpha: 0.7),
              onTap: () {
                isEraserNotifier.value = false;
                notifier.setColor(selectedColorNotifier.value);
              },
            ),
          ),
          SizedBox(width: 6.w),
          Expanded(
            child: _buildSegmentButton(
              icon: Icons.auto_fix_normal_rounded,
              label: 'Eraser',
              isSelected: isEraser,
              activeBg: primaryColor,
              activeFg: theme.colorScheme.onPrimary,
              inactiveFg: onSurfaceColor.withValues(alpha: 0.7),
              onTap: () {
                isEraserNotifier.value = true;
                notifier.setEraser();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton({
    required IconData icon,
    required String label,
    required bool isSelected,
    required Color activeBg,
    required Color activeFg,
    required Color inactiveFg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18.r,
              color: isSelected ? activeFg : inactiveFg,
            ),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? activeFg : inactiveFg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStrokeWidthControl(
    double strokeWidth,
    bool isEraser,
    Color selectedColor,
  ) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Row(
      children: [
        // Live Stroke Size Indicator Preview
        SizedBox(
          width: 28.w,
          height: 28.h,
          child: Center(
            child: Container(
              width: strokeWidth.clamp(3.0, 24.0),
              height: strokeWidth.clamp(3.0, 24.0),
              decoration: BoxDecoration(
                color: isEraser
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.4)
                    : selectedColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: primaryColor,
              inactiveTrackColor: primaryColor.withValues(alpha: 0.2),
              thumbColor: primaryColor,
              overlayColor: primaryColor.withValues(alpha: 0.15),
              trackHeight: 4.h,
            ),
            child: Slider(
              value: strokeWidth,
              min: 1.0,
              max: 20.0,
              onChanged: (value) {
                strokeWidthNotifier.value = value;
                notifier.setStrokeWidth(value);
              },
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          '${strokeWidth.round()} px',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
