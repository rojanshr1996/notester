import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/services/notification_service.dart';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/presentation/cubits/reminder/reminder_cubit.dart';
import 'package:notester/presentation/widgets/share_dialog.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';

class CreateUpdateChecklistScreen extends StatefulWidget {
  final CloudChecklist? checklist;

  const CreateUpdateChecklistScreen({super.key, this.checklist});

  @override
  State<CreateUpdateChecklistScreen> createState() =>
      _CreateUpdateChecklistScreenState();
}

class _CreateUpdateChecklistScreenState
    extends State<CreateUpdateChecklistScreen> {
  late final ChecklistRepository _notesService;
  late final TextEditingController _titleController;
  late final TextEditingController _newItemController;
  late final FocusNode _newItemFocusNode;
  late final FocusNode _titleFocusNode;

  StreamSubscription<CloudChecklist?>? _streamSubscription;
  CloudChecklist? _currentChecklist;

  List<ChecklistItem> _items = [];
  bool _isFavourite = false;
  String _reminderVal = '';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _notesService = getIt<ChecklistRepository>();
    _currentChecklist = widget.checklist;
    _titleController =
        TextEditingController(text: _currentChecklist?.title ?? '');
    _newItemController = TextEditingController();
    _newItemFocusNode = FocusNode();
    _titleFocusNode = FocusNode();

    if (_currentChecklist != null) {
      _items = List<ChecklistItem>.from(_currentChecklist!.items);
      _isFavourite = _currentChecklist!.favourite ?? false;
      _reminderVal = _currentChecklist!.reminder ?? '';

      _setupRealTimeSync();
    }
  }

  void _setupRealTimeSync() {
    if (_currentChecklist == null) return;
    _streamSubscription = _notesService
        .streamChecklist(checklistId: _currentChecklist!.documentId)
        .listen((latest) {
      if (latest != null && mounted) {
        setState(() {
          _currentChecklist = latest;
          _items = List<ChecklistItem>.from(latest.items);
          _isFavourite = latest.favourite ?? false;
          _reminderVal = latest.reminder ?? '';
          if (!_titleFocusNode.hasFocus &&
              _titleController.text != latest.title) {
            _titleController.text = latest.title;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    _titleController.dispose();
    _newItemController.dispose();
    _newItemFocusNode.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  Future<void> _autoPersist() async {
    if (_currentChecklist == null) return;
    final title = _titleController.text.trim();
    final reminderDate =
        _reminderVal.isNotEmpty ? DateTime.tryParse(_reminderVal) : null;
    await _notesService.updateChecklist(
      documentId: _currentChecklist!.documentId,
      title: title,
      items: _items,
      createdDate:
          _currentChecklist!.createdDate ?? DateTime.now().toIso8601String(),
      favourite: _isFavourite,
      reminder: _reminderVal,
      reminderTimestamp: reminderDate?.millisecondsSinceEpoch,
    );
  }

  void _addItem() {
    final text = _newItemController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _items.add(ChecklistItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: text,
        isChecked: false,
      ));
      _newItemController.clear();
    });
    _newItemFocusNode.requestFocus();
    _autoPersist();
  }

  void _toggleItemChecked(int index, bool? value) {
    setState(() {
      _items[index] = _items[index].copyWith(isChecked: value ?? false);
    });
    _autoPersist();
  }

  void _updateItemText(int index, String newText) {
    setState(() {
      _items[index] = _items[index].copyWith(text: newText);
    });
    _autoPersist();
  }

  void _deleteItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
    _autoPersist();
  }

  Future<void> _saveChecklist() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      await _autoPersist();
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving checklist: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final completedCount = _items.where((item) => item.isChecked).length;
    final totalCount = _items.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;
    final sharedWithCount = _currentChecklist?.sharedWith.length ?? 0;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
        title: Text(
          widget.checklist == null ? 'New Checklist' : 'Edit Checklist',
          softWrap: true,
          maxLines: null,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title Input (Full view, no ellipsis)
                    TextField(
                      controller: _titleController,
                      focusNode: _titleFocusNode,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: null,
                      onChanged: (_) => _autoPersist(),
                      decoration: InputDecoration(
                        hintText: 'Checklist Title',
                        hintStyle: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.hintColor.withValues(alpha: 0.5),
                        ),
                        border: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        enabledBorder: InputBorder.none,
                      ),
                    ),
                    SizedBox(height: 12.h),

                    // Action Buttons Row directly below Title (Expanded with FittedBox text)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              foregroundColor: theme.colorScheme.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 4.w, vertical: 10.h),
                            ),
                            onPressed: _isSaving ? null : _saveChecklist,
                            icon: _isSaving
                                ? SizedBox(
                                    width: 16.w,
                                    height: 16.w,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.colorScheme.onPrimary,
                                    ),
                                  )
                                : const Icon(Icons.check, size: 18),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Save',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _isFavourite
                                  ? theme.colorScheme.secondary
                                  : theme.colorScheme.onSurface,
                              side: BorderSide(
                                color: _isFavourite
                                    ? theme.colorScheme.secondary
                                    : theme.hintColor.withValues(alpha: 0.3),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 4.w, vertical: 10.h),
                            ),
                            onPressed: () {
                              setState(() {
                                _isFavourite = !_isFavourite;
                              });
                              _autoPersist();
                            },
                            icon: Icon(
                              _isFavourite ? Icons.star : Icons.star_border,
                              size: 18,
                            ),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _isFavourite ? 'Favorite' : 'Favorite',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                        if (_currentChecklist != null) ...[
                          SizedBox(width: 8.w),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: theme.colorScheme.onSurface,
                                side: BorderSide(
                                  color: theme.hintColor.withValues(alpha: 0.3),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 4.w, vertical: 10.h),
                              ),
                              onPressed: () {
                                ShareDialog.show(context,
                                    checklist: _currentChecklist!);
                              },
                              icon: Icon(Icons.share,
                                  size: 18, color: theme.colorScheme.primary),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Share ($sharedWithCount)',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 16.h),

                    // Progress Card & Reminder Chip Row
                    Container(
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: theme.primaryColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.shadow
                                .withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$completedCount of $totalCount completed',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                '${(progress * 100).toInt()}%',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8.h,
                              backgroundColor:
                                  theme.hintColor.withValues(alpha: 0.15),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  theme.colorScheme.primary),
                            ),
                          ),
                          SizedBox(height: 12.h),

                          // Reminder chip selector
                          StatefulBuilder(
                            builder: (context, setChipState) {
                              final reminderDate = _reminderVal.isNotEmpty
                                  ? DateTime.tryParse(_reminderVal)
                                  : null;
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
                                    ),
                                  ),
                                  backgroundColor:
                                      theme.scaffoldBackgroundColor,
                                  side: BorderSide(
                                    color:
                                        theme.hintColor.withValues(alpha: 0.3),
                                  ),
                                  onPressed: () async {
                                    final picked =
                                        await ReminderCubit.pickDateTime(
                                            context);
                                    if (picked != null) {
                                      setState(() {
                                        _reminderVal = picked.toIso8601String();
                                      });
                                      _autoPersist();
                                      if (_currentChecklist != null) {
                                        final notifId = _currentChecklist!
                                            .documentId.hashCode
                                            .abs();
                                        final title =
                                            _titleController.text.trim().isEmpty
                                                ? 'Checklist Reminder'
                                                : _titleController.text.trim();
                                        await getIt<NotificationService>()
                                            .scheduleReminder(
                                          id: notifId,
                                          title: title,
                                          body:
                                              'You have a scheduled checklist reminder',
                                          scheduledDate: picked,
                                        );
                                      }
                                    }
                                  },
                                );
                              } else {
                                final formatted = DateFormat('MMM d, h:mm a')
                                    .format(reminderDate);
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
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  backgroundColor: theme.colorScheme.primary
                                      .withValues(alpha: 0.1),
                                  side: BorderSide(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.4),
                                  ),
                                  onPressed: () async {
                                    final picked =
                                        await ReminderCubit.pickDateTime(
                                            context,
                                            initialDate: reminderDate);
                                    if (picked != null) {
                                      setState(() {
                                        _reminderVal = picked.toIso8601String();
                                      });
                                      _autoPersist();
                                    }
                                  },
                                  onDeleted: () async {
                                    if (_currentChecklist != null) {
                                      final notifId = _currentChecklist!
                                          .documentId.hashCode
                                          .abs();
                                      await getIt<NotificationService>()
                                          .cancelReminder(notifId);
                                    }
                                    setState(() {
                                      _reminderVal = '';
                                    });
                                    _autoPersist();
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
                        ],
                      ),
                    ),
                    SizedBox(height: 20.h),

                    // Items Header
                    Text(
                      'Items',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 8.h),

                    // Items List
                    if (_items.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 32.h),
                        child: Center(
                          child: Text(
                            'No items added yet. Type below to add items!',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.hintColor,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final item = _items[index];

                          return Padding(
                            padding: EdgeInsets.only(bottom: 8.h),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      theme.hintColor.withValues(alpha: 0.15),
                                ),
                              ),
                              child: Material(
                                color: isDark
                                    ? theme.primaryColor
                                    : (item.isChecked
                                        ? theme.primaryColor
                                            .withValues(alpha: 0.5)
                                        : theme.primaryColor),
                                borderRadius: BorderRadius.circular(12),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12.w, vertical: 2.h),
                                  leading: Checkbox(
                                    value: item.isChecked,
                                    activeColor: theme.colorScheme.primary,
                                    checkColor: theme.colorScheme.onPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (val) =>
                                        _toggleItemChecked(index, val),
                                  ),
                                  title: TextFormField(
                                    key: ValueKey('${item.id}_${item.text}'),
                                    initialValue: item.text,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: item.isChecked
                                          ? theme.hintColor
                                          : theme.colorScheme.onSurface,
                                      decoration: item.isChecked
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                    onChanged: (newText) =>
                                        _updateItemText(index, newText),
                                  ),
                                  trailing: IconButton(
                                    icon: Icon(
                                      Icons.close,
                                      size: 20,
                                      color: theme.colorScheme.error
                                          .withValues(alpha: 0.7),
                                    ),
                                    onPressed: () => _deleteItem(index),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),

            // Sticky Bottom Add Bar
            Container(
              padding: EdgeInsets.only(
                left: 16.w,
                right: 16.w,
                top: 12.h,
                bottom: 12.h,
              ),
              decoration: BoxDecoration(
                color: theme.primaryColor,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newItemController,
                      focusNode: _newItemFocusNode,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addItem(),
                      decoration: InputDecoration(
                        hintText: 'Add an item...',
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.hintColor,
                        ),
                        prefixIcon: Icon(
                          Icons.add_task_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 12.h,
                        ),
                        filled: true,
                        fillColor: theme.scaffoldBackgroundColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      padding: EdgeInsets.all(12.w),
                    ),
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: _addItem,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
