import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/presentation/widgets/share_dialog.dart';
import 'package:notester/services/ad_service.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';
import 'package:notester/utils/dialogs/delete_dialog.dart';
import 'package:notester/view/checklists/checklist_list_view.dart';
import 'package:notester/widgets/no_data_widget.dart';
import 'package:notester/widgets/simple_circular_loader.dart';

class ChecklistsScreen extends StatefulWidget {
  const ChecklistsScreen({super.key});

  @override
  State<ChecklistsScreen> createState() => _ChecklistsScreenState();
}

class _ChecklistsScreenState extends State<ChecklistsScreen> {
  late final ChecklistRepository _notesService;
  late final AuthServices _auth;
  late final AdService _adService;
  late ValueNotifier<int> _refreshNotifier;

  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  String? get userId => _auth.currentUser == null ? "" : _auth.currentUser!.id;
  String? get userEmail => _auth.currentUser?.email;

  @override
  void initState() {
    _auth = getIt<AuthServices>();
    _notesService = getIt<ChecklistRepository>();
    _adService = getIt<AdService>();
    debugPrint(userId);
    _refreshNotifier = ValueNotifier<int>(0);
    _loadBannerAd();
    super.initState();
  }

  void _loadBannerAd() {
    _bannerAd = _adService.createBannerAd(
      onAdLoaded: () {
        setState(() {
          _isBannerAdLoaded = true;
        });
      },
      onAdFailedToLoad: (error) {
        debugPrint('BannerAd failed to load: $error');
        setState(() {
          _isBannerAdLoaded = false;
        });
      },
    );
  }

  @override
  void dispose() {
    _refreshNotifier.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    _refreshNotifier.value++;
    await Future.delayed(const Duration(milliseconds: 500));
  }

  Widget _buildHeaderStatsCard({
    required BuildContext context,
    required int totalChecklists,
    required int totalTasks,
    required int completedTasks,
  }) {
    final theme = Theme.of(context);
    final double progress =
        totalTasks > 0 ? (completedTasks / totalTasks) : 0.0;

    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  color: theme.colorScheme.primary,
                  size: 22.r,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Task Progress",
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      "$completedTasks of $totalTasks items completed across $totalChecklists lists",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  "${(progress * 100).toInt()}%",
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(6.r),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6.h,
              backgroundColor:
                  theme.colorScheme.outline.withValues(alpha: 0.15),
              valueColor:
                  AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RemoveFocus(
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'To-Do Lists',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 12.w),
              child: Material(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  onPressed: () async {
                    final checklist = await _notesService.createNewChecklist(
                        ownerUserId: userId!);
                    if (context.mounted) {
                      context.push(AppRoutes.createUpdateChecklist,
                          extra: checklist);
                    }
                  },
                  icon: Icon(
                    Icons.add_rounded,
                    color: theme.colorScheme.primary,
                    size: 22.r,
                  ),
                  tooltip: 'Create Checklist',
                ),
              ),
            ),
          ],
        ),
        body: ValueListenableBuilder(
          valueListenable: _refreshNotifier,
          builder: (context, refreshValue, _) {
            return StreamBuilder(
              stream: _notesService.allChecklists(
                  ownerUserId: userId!, userEmail: userEmail),
              builder: (context, snapshot) {
                if (userId == null) {
                  context.go(AppRoutes.login);
                }

                switch (snapshot.connectionState) {
                  case ConnectionState.waiting:
                  case ConnectionState.active:
                    if (snapshot.hasData) {
                      final allChecklists =
                          snapshot.data as Iterable<CloudChecklist>;

                      int totalTasks = 0;
                      int completedTasks = 0;
                      for (final cl in allChecklists) {
                        totalTasks += cl.items.length;
                        completedTasks +=
                            cl.items.where((i) => i.isChecked).length;
                      }

                      return allChecklists.isNotEmpty
                          ? RefreshIndicator(
                              onRefresh: _onRefresh,
                              child: CupertinoScrollbar(
                                child: CustomScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  slivers: [
                                    SliverToBoxAdapter(
                                      child: TweenAnimationBuilder<double>(
                                        tween:
                                            Tween<double>(begin: 0.0, end: 1.0),
                                        duration:
                                            const Duration(milliseconds: 350),
                                        curve: Curves.easeOutCubic,
                                        builder: (context, value, child) {
                                          return Transform.translate(
                                            offset:
                                                Offset(0, (1.0 - value) * 16),
                                            child: Opacity(
                                              opacity: value.clamp(0.0, 1.0),
                                              child: child,
                                            ),
                                          );
                                        },
                                        child: _buildHeaderStatsCard(
                                          context: context,
                                          totalChecklists: allChecklists.length,
                                          totalTasks: totalTasks,
                                          completedTasks: completedTasks,
                                        ),
                                      ),
                                    ),
                                    ChecklistListView(
                                      checklists: allChecklists,
                                      onTap: (checklist) {
                                        context.push(
                                            AppRoutes.createUpdateChecklist,
                                            extra: checklist);
                                      },
                                      onShareTap: (checklist) {
                                        ShareDialog.show(context,
                                            checklist: checklist);
                                      },
                                      onLongPress: (checklist) {
                                        final isOwner =
                                            checklist.ownerUserId == userId ||
                                                checklist.ownerUid == userId;
                                        showChecklistBottomSheet(
                                          context: context,
                                          checklist: checklist,
                                          isOwner: isOwner,
                                          onDeleteTap: () async {
                                            context.pop();
                                            final shouldDelete =
                                                await showDeleteDialog(context);
                                            if (shouldDelete) {
                                              await _notesService
                                                  .deleteChecklist(
                                                      documentId:
                                                          checklist.documentId);
                                            }
                                          },
                                          onLeaveTap: () async {
                                            context.pop();
                                            if (userEmail != null &&
                                                userEmail!.isNotEmpty) {
                                              await _notesService
                                                  .unshareChecklist(
                                                checklistId:
                                                    checklist.documentId,
                                                email: userEmail!,
                                              );
                                            }
                                          },
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : const Center(
                              child: NoDataWidget(
                                  title: "No checklists available"),
                            );
                    } else {
                      return const Center(child: SimpleCircularLoader());
                    }

                  default:
                    return const Center(child: SimpleCircularLoader());
                }
              },
            );
          },
        ),
        bottomNavigationBar: _isBannerAdLoaded && _bannerAd != null
            ? SafeArea(
                top: false,
                child: SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
              )
            : null,
      ),
    );
  }

  showChecklistBottomSheet({
    required BuildContext context,
    required CloudChecklist checklist,
    required bool isOwner,
    VoidCallback? onDeleteTap,
    VoidCallback? onLeaveTap,
  }) {
    final theme = Theme.of(context);

    return showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      backgroundColor: theme.colorScheme.surface,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 16.h),
              Material(
                color: Colors.transparent,
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(12.r),
                child: ListTile(
                  onTap: () {
                    context.pop();
                    ShareDialog.show(context, checklist: checklist);
                  },
                  leading: Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.share_outlined,
                      color: theme.colorScheme.primary,
                      size: 20.r,
                    ),
                  ),
                  title: Text(
                    "Share Checklist",
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 4.h),
              if (isOwner)
                Material(
                  color: Colors.transparent,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: BorderRadius.circular(12.r),
                  child: ListTile(
                    onTap: onDeleteTap,
                    leading: Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: theme.colorScheme.error,
                        size: 20.r,
                      ),
                    ),
                    title: Text(
                      "Delete Checklist",
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                )
              else
                Material(
                  color: Colors.transparent,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: BorderRadius.circular(12.r),
                  child: ListTile(
                    onTap: onLeaveTap,
                    leading: Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.remove_circle_outline_rounded,
                        color: theme.colorScheme.error,
                        size: 20.r,
                      ),
                    ),
                    title: Text(
                      "Remove from my list",
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
