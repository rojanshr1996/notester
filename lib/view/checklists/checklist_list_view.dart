import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';

typedef ChecklistCallback = void Function(CloudChecklist checklist);

class ChecklistListView extends StatelessWidget {
  final Iterable<CloudChecklist> checklists;
  final ChecklistCallback onTap;
  final ChecklistCallback onLongPress;
  final ChecklistCallback? onShareTap;

  const ChecklistListView({
    super.key,
    required this.checklists,
    required this.onTap,
    required this.onLongPress,
    this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220.w,
          childAspectRatio: 1 / 1.32,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 12.h,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final checklist = checklists.elementAt(index);
            final completedCount =
                checklist.items.where((item) => item.isChecked).length;
            final totalCount = checklist.items.length;
            final double progress =
                totalCount > 0 ? (completedCount / totalCount) : 0.0;

            final cardWidget = Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.15),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18.r),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onTap(checklist),
                  onLongPress: () => onLongPress(checklist),
                  child: Padding(
                    padding: EdgeInsets.all(14.r),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Header Row (Date + Shared indicator)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (checklist.createdDate != null &&
                                checklist.createdDate!.isNotEmpty)
                              Text(
                                DateFormat.yMMMd().format(
                                    DateTime.parse(checklist.createdDate!)),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 10.sp,
                                  color: theme.hintColor,
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            if (checklist.sharedWith.isNotEmpty)
                              Tooltip(
                                message:
                                    'Shared with: ${checklist.sharedWith.join(", ")}',
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 6.w, vertical: 2.h),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.people_alt_rounded,
                                        size: 12.r,
                                        color: theme.colorScheme.primary,
                                      ),
                                      SizedBox(width: 3.w),
                                      Text(
                                        '${checklist.sharedWith.length}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontSize: 10.sp,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),

                        SizedBox(height: 8.h),

                        // Title
                        Text(
                          checklist.title.isEmpty
                              ? 'Untitled Checklist'
                              : checklist.title,
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),

                        SizedBox(height: 8.h),

                        // Item preview list
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (checklist.items.isNotEmpty)
                                ...checklist.items.take(3).map((item) =>
                                    Padding(
                                      padding: EdgeInsets.only(bottom: 4.h),
                                      child: Row(
                                        children: [
                                          Icon(
                                            item.isChecked
                                                ? Icons.check_circle_rounded
                                                : Icons
                                                    .radio_button_unchecked_rounded,
                                            size: 15.r,
                                            color: item.isChecked
                                                ? theme.colorScheme.primary
                                                : theme.colorScheme.outline
                                                    .withValues(alpha: 0.6),
                                          ),
                                          SizedBox(width: 6.w),
                                          Expanded(
                                            child: Text(
                                              item.text,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                fontSize: 11.sp,
                                                color: item.isChecked
                                                    ? theme
                                                        .colorScheme.onSurface
                                                        .withValues(alpha: 0.5)
                                                    : theme
                                                        .colorScheme.onSurface,
                                                decoration: item.isChecked
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                              if (checklist.items.length > 3)
                                Text(
                                  '+${checklist.items.length - 3} more',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 10.sp,
                                    color: theme.hintColor,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                            ],
                          ),
                        ),

                        SizedBox(height: 8.h),

                        // Progress Bar & Icons Row
                        Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '$completedCount/$totalCount done',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.hintColor,
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Row(
                                  children: [
                                    if (checklist.reminder != null &&
                                        checklist.reminder!.isNotEmpty) ...[
                                      Icon(
                                        Icons.alarm_rounded,
                                        size: 14.r,
                                        color: theme.colorScheme.primary,
                                      ),
                                      SizedBox(width: 4.w),
                                    ],
                                    if (checklist.favourite == true) ...[
                                      Icon(
                                        Icons.star_rounded,
                                        color: Colors.amber,
                                        size: 16.r,
                                      ),
                                      SizedBox(width: 4.w),
                                    ],
                                    if (onShareTap != null)
                                      GestureDetector(
                                        onTap: () => onShareTap!(checklist),
                                        child: Icon(
                                          Icons.share_outlined,
                                          size: 15.r,
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: 6.h),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4.r),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 4.h,
                                backgroundColor: theme.colorScheme.outline
                                    .withValues(alpha: 0.15),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  progress == 1.0
                                      ? Colors.green
                                      : theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

            return TweenAnimationBuilder<double>(
              key: ValueKey('checklist_anim_${checklist.documentId}_$index'),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 320 + (index % 6) * 60),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, (1.0 - value) * 20),
                  child: Opacity(
                    opacity: value.clamp(0.0, 1.0),
                    child: child,
                  ),
                );
              },
              child: cardWidget,
            );
          },
          childCount: checklists.length,
        ),
      ),
    );
  }
}
