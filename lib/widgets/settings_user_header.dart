import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:notester/widgets/simple_circular_loader.dart';

class SettingsUserHeader extends StatelessWidget {
  final double size;
  final VoidCallback? onPressed;
  final String profilePic;
  final String userName;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onImageTap;

  const SettingsUserHeader({
    super.key,
    this.size = 64.0,
    this.onPressed,
    this.profilePic = "",
    this.userName = "",
    this.onSettingsTap,
    this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final cardColor = theme.colorScheme.surface;
    final shadowColor = theme.colorScheme.shadow;
    final outlineColor = theme.colorScheme.outline;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: outlineColor.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20.r),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.all(14.r),
            child: Row(
              children: [
                // Avatar Container
                GestureDetector(
                  onTap: onImageTap ?? onPressed,
                  child: Container(
                    height: size.r,
                    width: size.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.4),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: profilePic.isNotEmpty
                          ? CachedNetworkImage(
                              key: ValueKey(profilePic),
                              imageUrl: profilePic,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Center(
                                child: SimpleCircularLoader(
                                  color: theme.colorScheme.outline,
                                  buttonSize: 18,
                                ),
                              ),
                              errorWidget: (context, url, error) =>
                                  _buildAvatarFallback(context, userName),
                            )
                          : _buildAvatarFallback(context, userName),
                    ),
                  ),
                ),
                SizedBox(width: 16.w),

                // Name & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        userName.isNotEmpty ? userName : 'User',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 3.h),
                      Row(
                        children: [
                          Text(
                            "View & edit account details",
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Trailing Chevron Icon
                Container(
                  padding: EdgeInsets.all(6.r),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    size: 20.r,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarFallback(BuildContext context, String name) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    final theme = Theme.of(context);

    return Container(
      color: theme.colorScheme.primary.withValues(alpha: 0.12),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 22.sp,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
