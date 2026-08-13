import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

typedef DialogOptionBuilder<T> = Map<String, T?> Function();

Future<T?> showGenericDialog<T>({
  required BuildContext context,
  required String title,
  required String content,
  required DialogOptionBuilder optionsBuilder,
}) {
  final options = optionsBuilder();
  final theme = Theme.of(context);

  return showDialog<T>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
          side: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        titlePadding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 10.h),
        contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
        actionsPadding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 16.h),
        title: Text(
          title,
          softWrap: true,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        content: Text(
          content,
          softWrap: true,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
          ),
        ),
        actions: options.keys.map((optionTitle) {
          final T value = options[optionTitle];
          final isDestructive = optionTitle.toLowerCase().contains('delete') ||
              optionTitle.toLowerCase().contains('logout') ||
              optionTitle.toLowerCase().contains('remove');

          return TextButton(
            onPressed: () {
              if (value != null) {
                Utilities.returnDataCloseActivity(context, value);
              } else {
                context.pop();
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: isDestructive
                  ? theme.colorScheme.error
                  : theme.colorScheme.primary,
            ),
            child: Text(
              optionTitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: isDestructive
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
              ),
            ),
          );
        }).toList(),
      );
    },
  );
}
