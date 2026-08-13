import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/services/notester_remote_config_service.dart';
import 'package:notester/utils/constants.dart';
import 'package:notester/widgets/logo_widget.dart';

class AboutTextDialog extends StatelessWidget {
  const AboutTextDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String appVersion = '3.0.0';
    try {
      appVersion = getIt.get<NotesterPackageInfo>().versionWithoutBuild;
    } catch (_) {}

    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      backgroundColor: theme.colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.all(20.r),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LogoWidget(
                height: 64,
                path: "assets/notesterIcon.png",
              ),
              SizedBox(height: 12.h),
              Text(
                "Notester",
                softWrap: true,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 6.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  "Version $appVersion",
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: semibold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                "Notester is a modern, offline-first productivity platform built for capturing notes, organizing ideas, and managing tasks effortlessly.",
                softWrap: true,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.4,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16.h),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Key Capabilities:",
                  softWrap: true,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              _buildFeatureItem(
                context,
                icon: Icons.edit_note_rounded,
                title: "Rich Text Editor",
                subtitle: "Full formatting with headers, lists, and styles.",
              ),
              _buildFeatureItem(
                context,
                icon: Icons.cloud_done_outlined,
                title: "Offline-First Sync",
                subtitle: "Fast local storage with background cloud sync.",
              ),
              _buildFeatureItem(
                context,
                icon: Icons.folder_outlined,
                title: "Folders & Tags",
                subtitle: "Group and filter your notes effortlessly.",
              ),
              _buildFeatureItem(
                context,
                icon: Icons.alarm_outlined,
                title: "Reminders & Alarms",
                subtitle: "Time-based local notification alerts.",
              ),
              _buildFeatureItem(
                context,
                icon: Icons.people_outline_rounded,
                title: "Real-time Collaboration",
                subtitle: "Share checklists with collaborators instantly.",
              ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                  ),
                  child: Text(
                    "Close",
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: bold,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(6.r),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(
              icon,
              size: 18.r,
              color: theme.colorScheme.primary,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  softWrap: true,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: semibold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  softWrap: true,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
