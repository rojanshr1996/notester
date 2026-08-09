import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/services/notification_service.dart';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/presentation/cubits/reminder/reminder_cubit.dart';
import 'package:notester/presentation/routes/app_router.dart';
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
    // Trigger a rebuild by updating the refresh notifier
    _refreshNotifier.value++;
    // Add a small delay to show the refresh indicator
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    return RemoveFocus(
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('To-Do List'),
          actions: [
            IconButton(
              onPressed: () async {
                final checklist = await _notesService.createNewChecklist(ownerUserId: userId!);
                if (context.mounted) {
                  _showChecklistDialog(context, checklist: checklist);
                }
              },
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        body: ValueListenableBuilder(
          valueListenable: _refreshNotifier,
          builder: (context, refreshValue, _) {
            return StreamBuilder(
              stream: _notesService.allChecklists(ownerUserId: userId!),
              builder: (context, snapshot) {
                if (userId == null) {
                  context.go(AppRoutes.login);
                }

                switch (snapshot.connectionState) {
                  case ConnectionState.waiting:
                  case ConnectionState.active:
                    if (snapshot.hasData) {
                      final allChecklists = snapshot.data as Iterable<CloudChecklist>;

                      return allChecklists.isNotEmpty
                          ? RefreshIndicator(
                              onRefresh: _onRefresh,
                              child: CupertinoScrollbar(
                                child: CustomScrollView(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  slivers: [
                                    ChecklistListView(
                                      checklists: allChecklists,
                                      onTap: (checklist) {
                                        _showChecklistDialog(context, checklist: checklist);
                                      },
                                      onLongPress: (checklist) {
                                        showChecklistBottomSheet(
                                          context: context,
                                          checklist: checklist,
                                          onDeleteTap: () async {
                                            context.pop();
                                            final shouldDelete = await showDeleteDialog(context);
                                            if (shouldDelete) {
                                              await _notesService.deleteChecklist(documentId: checklist.documentId);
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
                              child: NoDataWidget(title: "No checklists available"),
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

  void _showChecklistDialog(BuildContext context, {required CloudChecklist checklist}) {
    final titleController = TextEditingController(text: checklist.title);
    final items = List<ChecklistItem>.from(checklist.items);
    String reminderVal = checklist.reminder ?? '';

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) {
          final theme = Theme.of(dialogContext);
          return AlertDialog(
            insetPadding: const EdgeInsets.all(18),
            backgroundColor: theme.primaryColor,
            title: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: titleController,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    style: theme.textTheme.headlineSmall,
                    maxLines: null,
                    decoration: InputDecoration(
                      hintText: "Checklist Title",
                      prefixIcon: Icon(Icons.checklist, color: theme.iconTheme.color),
                      hintStyle: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.hintColor,
                      ),
                      border: const UnderlineInputBorder(borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          contentPadding: const EdgeInsets.all(0),
                          leading: Checkbox(
                            value: items[index].isChecked,
                            checkColor: theme.colorScheme.onPrimary,
                            onChanged: (value) {
                              setState(() {
                                items[index] = items[index].copyWith(isChecked: value ?? false);
                              });
                            },
                          ),
                          title: Text(
                            items[index].text,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              decoration: items[index].isChecked ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.delete, color: theme.colorScheme.error),
                            onPressed: () {
                              setState(() {
                                items.removeAt(index);
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(height: 12.h),
                  StatefulBuilder(
                    builder: (dialogContext, setChipState) {
                      final reminderDate = reminderVal.isNotEmpty ? DateTime.tryParse(reminderVal) : null;
                      if (reminderDate == null) {
                        return ActionChip(
                          avatar: Icon(
                            Icons.alarm_add_outlined,
                            size: 16,
                            color: theme.iconTheme.color,
                          ),
                          label: Text(
                            'Set Reminder',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodyMedium?.color,
                            ),
                          ),
                          backgroundColor: theme.primaryColor,
                          side: BorderSide(
                            color: theme.hintColor.withValues(alpha: 0.3),
                          ),
                          onPressed: () async {
                            final picked = await ReminderCubit.pickDateTime(dialogContext);
                            if (picked != null) {
                              setChipState(() {
                                reminderVal = picked.toIso8601String();
                              });
                              final notifId = checklist.documentId.hashCode.abs();
                              final title =
                                  titleController.text.trim().isEmpty ? 'Checklist Reminder' : titleController.text.trim();
                              await getIt<NotificationService>().scheduleReminder(
                                id: notifId,
                                title: title,
                                body: 'You have a scheduled checklist reminder',
                                scheduledDate: picked,
                              );
                            }
                          },
                        );
                      } else {
                        final formatted = DateFormat('MMM d, h:mm a').format(reminderDate);
                        return InputChip(
                          avatar: Icon(
                            Icons.alarm,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          label: Text(
                            formatted,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodyMedium?.color,
                            ),
                          ),
                          backgroundColor: theme.primaryColor,
                          side: BorderSide(
                            color: theme.colorScheme.primary.withValues(alpha: 0.5),
                          ),
                          onPressed: () async {
                            final picked = await ReminderCubit.pickDateTime(dialogContext, initialDate: reminderDate);
                            if (picked != null) {
                              setChipState(() {
                                reminderVal = picked.toIso8601String();
                              });
                              final notifId = checklist.documentId.hashCode.abs();
                              final title =
                                  titleController.text.trim().isEmpty ? 'Checklist Reminder' : titleController.text.trim();
                              await getIt<NotificationService>().scheduleReminder(
                                id: notifId,
                                title: title,
                                body: 'You have a scheduled checklist reminder',
                                scheduledDate: picked,
                              );
                            }
                          },
                          onDeleted: () async {
                            final notifId = checklist.documentId.hashCode.abs();
                            await getIt<NotificationService>().cancelReminder(notifId);
                            setChipState(() {
                              reminderVal = '';
                            });
                          },
                          deleteIcon: Icon(
                            Icons.cancel,
                            size: 16,
                            color: theme.hintColor,
                          ),
                        );
                      }
                    },
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                    ),
                    onPressed: () {
                      final controller = TextEditingController();
                      showDialog(
                        context: dialogContext,
                        builder: (addItemContext) {
                          final itemTheme = Theme.of(addItemContext);
                          return AlertDialog(
                            backgroundColor: itemTheme.primaryColor,
                            title: Text(
                              'Add Item',
                              style: itemTheme.textTheme.headlineSmall,
                            ),
                            content: TextField(
                              controller: controller,
                              style: itemTheme.textTheme.bodyMedium,
                              decoration: InputDecoration(
                                labelText: 'Item Text',
                                labelStyle: itemTheme.textTheme.bodyMedium,
                                hintText: 'Enter item text...',
                                hintStyle: itemTheme.textTheme.bodySmall?.copyWith(
                                  color: itemTheme.hintColor,
                                ),
                              ),
                              autofocus: true,
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(addItemContext).pop(),
                                child: Text(
                                  'Cancel',
                                  style: itemTheme.textTheme.bodyMedium,
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: itemTheme.colorScheme.primary,
                                  foregroundColor: itemTheme.colorScheme.onPrimary,
                                ),
                                onPressed: () {
                                  if (controller.text.isNotEmpty) {
                                    setState(() {
                                      items.add(ChecklistItem(
                                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                                        text: controller.text,
                                        isChecked: false,
                                      ));
                                    });
                                    Navigator.of(addItemContext).pop();
                                  }
                                },
                                child: Text(
                                  'Add',
                                  style: itemTheme.textTheme.bodyMedium?.copyWith(
                                    color: itemTheme.colorScheme.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                    icon: Icon(
                      Icons.add,
                      color: theme.colorScheme.onPrimary,
                    ),
                    label: Text(
                      'Add Item',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(
                  'Cancel',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                ),
                onPressed: () async {
                  final reminderDate = reminderVal.isNotEmpty ? DateTime.tryParse(reminderVal) : null;
                  await _notesService.updateChecklist(
                    documentId: checklist.documentId,
                    title: titleController.text,
                    items: items,
                    createdDate: checklist.createdDate ?? DateTime.now().toIso8601String(),
                    favourite: checklist.favourite ?? false,
                    reminder: reminderVal,
                    reminderTimestamp: reminderDate?.millisecondsSinceEpoch,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                },
                child: Text(
                  'Save',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  showChecklistBottomSheet({
    required BuildContext context,
    required CloudChecklist checklist,
    VoidCallback? onDeleteTap,
  }) {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topLeft: Radius.circular(15.0), topRight: Radius.circular(15.0)),
      ),
      backgroundColor: Theme.of(context).primaryColor,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 24.h),
          child: Container(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  onTap: onDeleteTap,
                  leading: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
                  title: Text("Delete", style: Theme.of(context).textTheme.bodyLarge),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
