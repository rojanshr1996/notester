import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:custom_widgets/custom_widgets.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:like_button/like_button.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/cubit/pdf_download/pdf_download_cubit.dart';
import 'package:notester/cubit/pdf_download/pdf_download_state.dart';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/model/model.dart';
import 'package:notester/presentation/cubits/note_editor/note_editor_cubit.dart';
import 'package:notester/presentation/cubits/reminder/reminder_cubit.dart';
import 'package:notester/presentation/routes/app_router.dart';
import 'package:notester/services/ad_service.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';
import 'package:notester/utils/constants.dart';
import 'package:notester/utils/utils.dart';
import 'package:notester/view/notes/color_slider.dart';
import 'package:notester/widgets/simple_circular_loader.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as path;

class CreateUpdateNoteView extends StatelessWidget {
  final CloudNote? note;
  const CreateUpdateNoteView({super.key, this.note});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => NoteEditorCubit(initialContent: note?.text),
        ),
        BlocProvider(
          create: (context) => ReminderCubit()
            ..loadReminder(
              note?.reminder != null && note!.reminder!.isNotEmpty
                  ? DateTime.tryParse(note!.reminder!)
                  : null,
            ),
        ),
      ],
      child: _CreateUpdateNoteViewContent(note: note),
    );
  }
}

class _CreateUpdateNoteViewContent extends StatefulWidget {
  final CloudNote? note;
  const _CreateUpdateNoteViewContent({this.note});

  @override
  _CreateUpdateNoteViewContentState createState() =>
      _CreateUpdateNoteViewContentState();
}

class _CreateUpdateNoteViewContentState
    extends State<_CreateUpdateNoteViewContent> {
  late final AuthServices auth;
  CloudNote? _note;
  late final FirebaseCloudStorage _notesService;
  late final AdService _adService;
  late final TextEditingController _titleController;
  late NoteEditorCubit _noteEditorCubit;
  late quill.QuillController _quillController;
  late final FocusNode _focusNode;
  late ValueNotifier<Color> _color;
  late ValueNotifier<File?> _imageFile;
  late ValueNotifier<File?> _file;
  late ValueNotifier<UploadTask?> _task;
  late ValueNotifier<UploadTask?> _taskFile;
  late ValueNotifier<String> _imageUrl;
  late ValueNotifier<String> _fileUrl;
  late ValueNotifier<String> _fileName;
  late ValueNotifier<String> _reminder;
  late ValueNotifier<String> _createdDate;
  late ValueNotifier<String?> _selectedFolderId;
  late ValueNotifier<List<String>> _tags;
  late final Future<CloudNote> _noteFuture;
  double progress = 0.0;
  bool favourite = false;

  @override
  void initState() {
    super.initState();
    _color = ValueNotifier<Color>(Colors.white);
    _imageFile = ValueNotifier<File?>(null);
    _file = ValueNotifier<File?>(null);
    _task = ValueNotifier<UploadTask?>(null);
    _taskFile = ValueNotifier<UploadTask?>(null);
    _imageUrl = ValueNotifier<String>("");
    _fileUrl = ValueNotifier<String>("");
    _fileName = ValueNotifier<String>("");
    _reminder = ValueNotifier<String>("");
    _createdDate = ValueNotifier<String>("");
    _selectedFolderId = ValueNotifier<String?>(widget.note?.folderId);
    _tags =
        ValueNotifier<List<String>>(List<String>.from(widget.note?.tags ?? []));
    auth = getIt<AuthServices>();
    _notesService = getIt<FirebaseCloudStorage>();
    _adService = getIt<AdService>();
    _adService.loadInterstitialAd();
    _titleController = TextEditingController();
    _focusNode = FocusNode();
    _noteEditorCubit = context.read<NoteEditorCubit>();
    _quillController = _noteEditorCubit.controller;
    _setupTextControllerListener();
    _noteFuture = createOrGetExistingNote();
  }

  void _titleControllerListener() {
    if (_note == null) return;
    _noteEditorCubit.onContentChanged(_saveNoteIfTextNotEmpty);
  }

  void _textControllerListener() {
    if (_note == null) return;
    _noteEditorCubit.onContentChanged(_saveNoteIfTextNotEmpty);
  }

  void _setupTextControllerListener() {
    _quillController.removeListener(_textControllerListener);
    _quillController.addListener(_textControllerListener);
    _titleController.removeListener(_titleControllerListener);
    _titleController.addListener(_titleControllerListener);
  }

  Future<CloudNote> createOrGetExistingNote() async {
    if (widget.note != null) {
      _note = widget.note;
      if (_note?.color != null) {
        _color.value = _note!.color!;
      }
      if (widget.note!.text.isNotEmpty) {
        _noteEditorCubit.loadContent(widget.note!.text);
      }
      _titleController.text = widget.note!.title;

      if (_note!.imageUrl != "") {
        if (_imageUrl.value == "" || _imageUrl.value == _note!.imageUrl) {
          _imageUrl.value = _note!.imageUrl!;
        }
      }
      if (_note!.fileUrl != "") {
        if (_fileUrl.value == "" || _fileUrl.value == _note!.fileUrl) {
          _fileUrl.value = _note!.fileUrl!;
        }
      }
      if (_note!.fileName != "") {
        if (_fileName.value == "" || _fileName.value == _note!.fileName) {
          _fileName.value = _note!.fileName!;
        }
      }
      if (_note!.favourite != null) {
        favourite = _note!.favourite!;
      }
      if (_note!.reminder != "") {
        _reminder.value = _note!.reminder!;
      }
      if (_note!.createdDate != "") {
        _createdDate.value = _note!.createdDate!;
      }

      return widget.note!;
    }

    final existingNote = _note;
    if (existingNote != null) {
      return existingNote;
    }
    final currentUser = auth.currentUser!;
    final userId = currentUser.id;
    final newNote = await _notesService.createNewNote(ownerUserId: userId);
    _note = newNote;
    return newNote;
  }

  Future<void> _saveNoteIfTextNotEmpty({
    String? capturedTitle,
    String? capturedText,
    Color? capturedColor,
    String? capturedImageUrl,
    String? capturedFileUrl,
    String? capturedFileName,
    String? capturedReminder,
    String? capturedCreatedDate,
  }) async {
    final note = _note;
    final text = capturedText ?? _noteEditorCubit.getDeltaJson();
    final title = (capturedTitle ?? _titleController.text).trim();
    final color = capturedColor ?? _color.value;
    final imageUrl = capturedImageUrl ?? _imageUrl.value;
    final fileUrl = capturedFileUrl ?? _fileUrl.value;
    final fileName = capturedFileName ?? _fileName.value;
    final reminder = capturedReminder ?? _reminder.value;
    final createdDate = capturedCreatedDate ?? _createdDate.value;
    final isEmpty =
        capturedText != null ? text.isEmpty : _noteEditorCubit.isEmpty;

    final hasContent = !isEmpty ||
        title.isNotEmpty ||
        imageUrl.isNotEmpty ||
        fileUrl.isNotEmpty;

    if (note != null && hasContent) {
      await _notesService.updateNote(
        documentId: note.documentId,
        createdDate: createdDate == "" ? "${DateTime.now()}" : createdDate,
        text: text,
        title: title,
        color: "${color.toARGB32()}",
        imageUrl: imageUrl,
        fileUrl: fileUrl,
        fileName: fileName,
        favourite: favourite,
        reminder: reminder,
        tags: _tags.value,
        folderId: _selectedFolderId.value,
      );
    }
  }

  @override
  void dispose() {
    _quillController.removeListener(_textControllerListener);
    _titleController.removeListener(_titleControllerListener);

    final title = _titleController.text;
    final text = _noteEditorCubit.getDeltaJson();
    final isContentEmpty = _noteEditorCubit.isEmpty && title.trim().isEmpty;
    final color = _color.value;
    final imageUrl = _imageUrl.value;
    final fileUrl = _fileUrl.value;
    final fileName = _fileName.value;
    final reminder = _reminder.value;
    final createdDate = _createdDate.value;

    final note = _note;
    if (isContentEmpty && note != null && imageUrl.isEmpty && fileUrl.isEmpty) {
      _notesService.deleteNote(documentId: note.documentId);
    } else if (note != null) {
      _saveNoteIfTextNotEmpty(
        capturedTitle: title,
        capturedText: text,
        capturedColor: color,
        capturedImageUrl: imageUrl,
        capturedFileUrl: fileUrl,
        capturedFileName: fileName,
        capturedReminder: reminder,
        capturedCreatedDate: createdDate,
      );
    }

    _focusNode.dispose();
    _titleController.dispose();
    _imageFile.dispose();
    _file.dispose();
    _imageUrl.dispose();
    _fileUrl.dispose();
    _color.dispose();
    _task.dispose();
    _taskFile.dispose();
    _reminder.dispose();
    _createdDate.dispose();
    _selectedFolderId.dispose();
    _tags.dispose();
    super.dispose();
  }

  void _showFolderPickerModal(BuildContext context, List<LocalFolder> folders,
      String? currentFolderId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
      builder: (bottomSheetContext) {
        final theme = Theme.of(bottomSheetContext);
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Drag Handle
                Center(
                  child: Container(
                    width: 36.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),

                // Title Bar
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.folder_open_rounded,
                        color: theme.colorScheme.primary,
                        size: 20.r,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      'Select Folder',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),

                // No Folder Option
                _buildFolderModalTile(
                  context: bottomSheetContext,
                  icon: Icons.folder_off_outlined,
                  iconColor: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  title: 'No Folder',
                  isSelected: currentFolderId == null,
                  onTap: () {
                    _selectedFolderId.value = null;
                    _saveNoteIfTextNotEmpty();
                    Navigator.pop(bottomSheetContext);
                  },
                ),
                SizedBox(height: 8.h),

                // Folder List
                if (folders.isNotEmpty)
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: folders.length,
                      separatorBuilder: (_, __) => SizedBox(height: 8.h),
                      itemBuilder: (context, index) {
                        final folder = folders[index];
                        return _buildFolderModalTile(
                          context: bottomSheetContext,
                          icon: Icons.folder_rounded,
                          iconColor: Colors.amber,
                          title: folder.name,
                          isSelected: currentFolderId == folder.firebaseId,
                          onTap: () {
                            _selectedFolderId.value = folder.firebaseId;
                            _saveNoteIfTextNotEmpty();
                            Navigator.pop(bottomSheetContext);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFolderModalTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Material(
      color: isSelected
          ? primaryColor.withValues(alpha: 0.08)
          : theme.colorScheme.onSurface.withValues(alpha: 0.03),
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor.withValues(alpha: 0.15)
                      : theme.colorScheme.onSurface.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? primaryColor : iconColor,
                  size: 20.r,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color:
                        isSelected ? primaryColor : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: primaryColor,
                  size: 20.r,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openTagSelectionScreen(BuildContext context) async {
    final updatedTags = await context.push<List<String>>(
      AppRoutes.tagSelection,
      extra: List<String>.from(_tags.value),
    );

    if (updatedTags != null) {
      _tags.value = updatedTags;
      _saveNoteIfTextNotEmpty();
    }
  }

  addImage(BuildContext context) async {
    final result = await Utils.addImage(context);

    if (result != null) {
      if (_imageUrl.value != "") {
        _notesService.deleteFile(_imageUrl.value);
      }
      _imageUrl.value = "";
      await _saveNoteIfTextNotEmpty();
      _imageFile.value = File(result.path);
      uploadImage();
    }
  }

  addFile(BuildContext context) async {
    final result = await Utils.addFile(context);

    if (result != null) {
      if (_fileUrl.value != "") {
        _notesService.deleteFile(_fileUrl.value);
      }
      _fileUrl.value = "";
      await _saveNoteIfTextNotEmpty();
      _file.value = result;
      uploadFile();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PdfDownloadCubit, PdfDownloadState>(
      listener: (context, state) {
        if (state is PdfDownloadLoading) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Generating PDF...'),
              backgroundColor: Theme.of(context).primaryColor,
            ),
          );
        } else if (state is PdfDownloadSuccess) {
          OpenFile.open(state.filePath);
        } else if (state is PdfDownloadError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      },
      child: RemoveFocus(
        child: Scaffold(
          appBar: AppBar(
            title: const Text("Add note"),
            actions: [
              IconButton(
                icon: const Icon(Icons.download),
                onPressed: () {
                  _downloadNoteAsPdf(context);
                },
                tooltip: 'Download as PDF',
              ),
              Padding(
                padding: const EdgeInsets.all(10.0),
                child: ElevatedButton(
                  onPressed: () async {
                    _adService.showInterstitialAd();
                    await _noteEditorCubit
                        .saveImmediately(_saveNoteIfTextNotEmpty);
                    if (context.mounted) {
                      Utilities.closeActivity(context);
                    }
                  },
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.all<Color>(
                        Theme.of(context).colorScheme.primary),
                  ),
                  child: Text(
                    "Save",
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary),
                  ),
                ),
              ),
            ],
          ),
          body: FutureBuilder<CloudNote>(
            future: _noteFuture,
            builder: (context, snapshot) {
              switch (snapshot.connectionState) {
                case ConnectionState.done:
                  return ValueListenableBuilder(
                    valueListenable: _color,
                    builder: (context, color, _) {
                      return Stack(
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 10),
                                        child: Row(
                                          children: [
                                            ValueListenableBuilder(
                                              valueListenable: _createdDate,
                                              builder:
                                                  (context, createdDate, _) {
                                                return Expanded(
                                                  child: _createdDate.value ==
                                                          ""
                                                      ? const SizedBox()
                                                      : Text(
                                                          DateFormat.yMMMMd().format(
                                                              DateTime.parse(
                                                                  _createdDate
                                                                      .value)),
                                                          style: Theme.of(
                                                                  context)
                                                              .textTheme
                                                              .bodySmall
                                                              ?.copyWith(
                                                                  fontWeight:
                                                                      medium,
                                                                  color: Theme.of(
                                                                          context)
                                                                      .hintColor),
                                                        ),
                                                );
                                              },
                                            ),
                                            const Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [],
                                            ),
                                          ],
                                        ),
                                      ),
                                      TweenAnimationBuilder<double>(
                                        tween:
                                            Tween<double>(begin: 0.0, end: 1.0),
                                        duration:
                                            const Duration(milliseconds: 300),
                                        curve: Curves.easeOut,
                                        builder: (context, value, child) {
                                          return Opacity(
                                            opacity: value.clamp(0.0, 1.0),
                                            child: Transform.translate(
                                              offset:
                                                  Offset(0, (1.0 - value) * 10),
                                              child: child,
                                            ),
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                              left: 16, right: 12),
                                          child: Row(
                                            children: [
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 8),
                                                child: Container(
                                                  height: 40,
                                                  width: 40,
                                                  decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .primary),
                                                      color: _color.value),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: TextField(
                                                  controller: _titleController,
                                                  keyboardType:
                                                      TextInputType.multiline,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                          fontWeight: bold),
                                                  maxLines: null,
                                                  textCapitalization:
                                                      TextCapitalization
                                                          .sentences,
                                                  decoration: InputDecoration(
                                                    hintText: "Enter title... ",
                                                    hintStyle: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium
                                                        ?.copyWith(
                                                            color: Theme.of(
                                                                    context)
                                                                .hintColor,
                                                            fontWeight: medium),
                                                    border:
                                                        const UnderlineInputBorder(
                                                            borderSide:
                                                                BorderSide
                                                                    .none),
                                                  ),
                                                ),
                                              ),
                                              LikeButton(
                                                size: 36,
                                                isLiked: favourite,
                                                likeBuilder: (bool isLiked) {
                                                  favourite = isLiked;
                                                  return Icon(
                                                    isLiked
                                                        ? Icons.star
                                                        : Icons.star_border,
                                                    color: isLiked
                                                        ? Theme.of(context)
                                                            .colorScheme
                                                            .secondary
                                                        : Theme.of(context)
                                                            .hintColor,
                                                    size: 36,
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 16.w, vertical: 6.h),
                                        child: Wrap(
                                          spacing: 8.w,
                                          runSpacing: 8.h,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            // Reminder Pill Button
                                            ValueListenableBuilder<String>(
                                              valueListenable: _reminder,
                                              builder:
                                                  (context, reminderVal, _) {
                                                final reminderDate =
                                                    reminderVal.isNotEmpty
                                                        ? DateTime.tryParse(
                                                            reminderVal)
                                                        : null;
                                                final theme = Theme.of(context);
                                                final isSet =
                                                    reminderDate != null;

                                                return Material(
                                                  color: isSet
                                                      ? theme
                                                          .colorScheme.primary
                                                          .withValues(
                                                              alpha: 0.1)
                                                      : theme
                                                          .colorScheme.onSurface
                                                          .withValues(
                                                              alpha: 0.04),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          20.r),
                                                  child: InkWell(
                                                    onTap: () async {
                                                      final picked =
                                                          await ReminderCubit
                                                              .pickDateTime(
                                                        context,
                                                        initialDate:
                                                            reminderDate,
                                                      );
                                                      if (picked != null) {
                                                        _reminder.value = picked
                                                            .toIso8601String();
                                                        final notifId = _note
                                                                ?.documentId
                                                                .hashCode
                                                                .abs() ??
                                                            DateTime.now()
                                                                .millisecondsSinceEpoch
                                                                .abs();
                                                        final title =
                                                            _titleController
                                                                    .text
                                                                    .trim()
                                                                    .isEmpty
                                                                ? 'Note Reminder'
                                                                : _titleController
                                                                    .text
                                                                    .trim();
                                                        final body = _noteEditorCubit
                                                                .getPlainText()
                                                                .trim()
                                                                .isEmpty
                                                            ? 'You have a scheduled note reminder'
                                                            : _noteEditorCubit
                                                                .getPlainText()
                                                                .trim();
                                                        if (context.mounted) {
                                                          await context
                                                              .read<
                                                                  ReminderCubit>()
                                                              .setReminder(
                                                                notificationId:
                                                                    notifId,
                                                                title: title,
                                                                body: body,
                                                                scheduledDate:
                                                                    picked,
                                                              );
                                                        }
                                                        await _saveNoteIfTextNotEmpty();
                                                      }
                                                    },
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20.r),
                                                    child: Container(
                                                      padding:
                                                          EdgeInsets.symmetric(
                                                              horizontal: 12.w,
                                                              vertical: 7.h),
                                                      decoration: BoxDecoration(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20.r),
                                                        border: Border.all(
                                                          color: isSet
                                                              ? theme
                                                                  .colorScheme
                                                                  .primary
                                                                  .withValues(
                                                                      alpha:
                                                                          0.3)
                                                              : theme
                                                                  .colorScheme
                                                                  .outline
                                                                  .withValues(
                                                                      alpha:
                                                                          0.15),
                                                          width: 1,
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            isSet
                                                                ? Icons
                                                                    .alarm_rounded
                                                                : Icons
                                                                    .alarm_add_rounded,
                                                            size: 16.r,
                                                            color: isSet
                                                                ? theme
                                                                    .colorScheme
                                                                    .primary
                                                                : theme
                                                                    .colorScheme
                                                                    .onSurface
                                                                    .withValues(
                                                                        alpha:
                                                                            0.6),
                                                          ),
                                                          SizedBox(width: 6.w),
                                                          Text(
                                                            isSet
                                                                ? DateFormat(
                                                                        'MMM d, h:mm a')
                                                                    .format(
                                                                        reminderDate)
                                                                : 'Set Reminder',
                                                            style: theme
                                                                .textTheme
                                                                .bodySmall
                                                                ?.copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: isSet
                                                                  ? theme
                                                                      .colorScheme
                                                                      .primary
                                                                  : theme
                                                                      .colorScheme
                                                                      .onSurface
                                                                      .withValues(
                                                                          alpha:
                                                                              0.7),
                                                            ),
                                                          ),
                                                          if (isSet) ...[
                                                            SizedBox(
                                                                width: 6.w),
                                                            GestureDetector(
                                                              onTap: () async {
                                                                final notifId = _note
                                                                        ?.documentId
                                                                        .hashCode
                                                                        .abs() ??
                                                                    DateTime.now()
                                                                        .millisecondsSinceEpoch
                                                                        .abs();
                                                                await context
                                                                    .read<
                                                                        ReminderCubit>()
                                                                    .cancelReminder(
                                                                      notificationId:
                                                                          notifId,
                                                                    );
                                                                _reminder
                                                                    .value = '';
                                                                await _saveNoteIfTextNotEmpty();
                                                              },
                                                              child: Icon(
                                                                Icons
                                                                    .close_rounded,
                                                                size: 14.r,
                                                                color: theme
                                                                    .colorScheme
                                                                    .primary
                                                                    .withValues(
                                                                        alpha:
                                                                            0.7),
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),

                                            // Folder Pill Button
                                            ValueListenableBuilder<String?>(
                                              valueListenable:
                                                  _selectedFolderId,
                                              builder: (context,
                                                  selectedFolderId, _) {
                                                final userId =
                                                    auth.currentUser?.id ?? '';
                                                final theme = Theme.of(context);
                                                return StreamBuilder<
                                                    List<LocalFolder>>(
                                                  stream:
                                                      getIt<FolderRepository>()
                                                          .getFolders(
                                                              ownerUserId:
                                                                  userId),
                                                  builder: (context, snapshot) {
                                                    final folders =
                                                        snapshot.data ?? [];
                                                    LocalFolder? currentFolder;
                                                    if (selectedFolderId !=
                                                        null) {
                                                      try {
                                                        currentFolder = folders
                                                            .firstWhere((f) =>
                                                                f.firebaseId ==
                                                                selectedFolderId);
                                                      } catch (_) {}
                                                    }
                                                    final hasFolder =
                                                        currentFolder != null;

                                                    return Material(
                                                      color: hasFolder
                                                          ? Colors.amber
                                                              .withValues(
                                                                  alpha: 0.1)
                                                          : theme.colorScheme
                                                              .onSurface
                                                              .withValues(
                                                                  alpha: 0.04),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              20.r),
                                                      child: InkWell(
                                                        onTap: () {
                                                          _showFolderPickerModal(
                                                              context,
                                                              folders,
                                                              selectedFolderId);
                                                        },
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20.r),
                                                        child: Container(
                                                          padding: EdgeInsets
                                                              .symmetric(
                                                                  horizontal:
                                                                      12.w,
                                                                  vertical:
                                                                      7.h),
                                                          decoration:
                                                              BoxDecoration(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        20.r),
                                                            border: Border.all(
                                                              color: hasFolder
                                                                  ? Colors.amber
                                                                      .withValues(
                                                                          alpha:
                                                                              0.3)
                                                                  : theme
                                                                      .colorScheme
                                                                      .outline
                                                                      .withValues(
                                                                          alpha:
                                                                              0.15),
                                                              width: 1,
                                                            ),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                hasFolder
                                                                    ? Icons
                                                                        .folder_rounded
                                                                    : Icons
                                                                        .folder_outlined,
                                                                size: 16.r,
                                                                color: hasFolder
                                                                    ? Colors.amber[
                                                                        700]
                                                                    : theme
                                                                        .colorScheme
                                                                        .onSurface
                                                                        .withValues(
                                                                            alpha:
                                                                                0.6),
                                                              ),
                                                              SizedBox(
                                                                  width: 6.w),
                                                              Text(
                                                                currentFolder
                                                                        ?.name ??
                                                                    'No Folder',
                                                                style: theme
                                                                    .textTheme
                                                                    .bodySmall
                                                                    ?.copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: hasFolder
                                                                      ? theme
                                                                          .colorScheme
                                                                          .onSurface
                                                                      : theme
                                                                          .colorScheme
                                                                          .onSurface
                                                                          .withValues(
                                                                              alpha: 0.7),
                                                                ),
                                                              ),
                                                              SizedBox(
                                                                  width: 4.w),
                                                              Icon(
                                                                Icons
                                                                    .keyboard_arrow_down_rounded,
                                                                size: 16.r,
                                                                color: theme
                                                                    .colorScheme
                                                                    .onSurface
                                                                    .withValues(
                                                                        alpha:
                                                                            0.5),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            ),

                                            // Tags Section
                                            ValueListenableBuilder<
                                                List<String>>(
                                              valueListenable: _tags,
                                              builder: (context, tagsList, _) {
                                                final theme = Theme.of(context);
                                                return Wrap(
                                                  spacing: 8.w,
                                                  runSpacing: 8.h,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    ...tagsList.map((tag) =>
                                                        Container(
                                                          padding: EdgeInsets
                                                              .symmetric(
                                                                  horizontal:
                                                                      10.w,
                                                                  vertical:
                                                                      6.h),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: theme
                                                                .colorScheme
                                                                .primary
                                                                .withValues(
                                                                    alpha:
                                                                        0.08),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        20.r),
                                                            border: Border.all(
                                                              color: theme
                                                                  .colorScheme
                                                                  .primary
                                                                  .withValues(
                                                                      alpha:
                                                                          0.2),
                                                              width: 1,
                                                            ),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Text(
                                                                '#$tag',
                                                                style: theme
                                                                    .textTheme
                                                                    .bodySmall
                                                                    ?.copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: theme
                                                                      .colorScheme
                                                                      .primary,
                                                                ),
                                                              ),
                                                              SizedBox(
                                                                  width: 4.w),
                                                              GestureDetector(
                                                                onTap: () {
                                                                  final updated = List<
                                                                          String>.from(
                                                                      _tags
                                                                          .value)
                                                                    ..remove(
                                                                        tag);
                                                                  _tags.value =
                                                                      updated;
                                                                  _saveNoteIfTextNotEmpty();
                                                                },
                                                                child: Icon(
                                                                  Icons
                                                                      .close_rounded,
                                                                  size: 14.r,
                                                                  color: theme
                                                                      .colorScheme
                                                                      .primary
                                                                      .withValues(
                                                                          alpha:
                                                                              0.7),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        )),
                                                    Material(
                                                      color: theme
                                                          .colorScheme.onSurface
                                                          .withValues(
                                                              alpha: 0.04),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              20.r),
                                                      child: InkWell(
                                                        onTap: () {
                                                          _openTagSelectionScreen(
                                                              context);
                                                        },
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20.r),
                                                        child: Container(
                                                          padding: EdgeInsets
                                                              .symmetric(
                                                                  horizontal:
                                                                      12.w,
                                                                  vertical:
                                                                      7.h),
                                                          decoration:
                                                              BoxDecoration(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        20.r),
                                                            border: Border.all(
                                                              color: theme
                                                                  .colorScheme
                                                                  .outline
                                                                  .withValues(
                                                                      alpha:
                                                                          0.15),
                                                              width: 1,
                                                            ),
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                Icons
                                                                    .add_rounded,
                                                                size: 16.r,
                                                                color: theme
                                                                    .colorScheme
                                                                    .onSurface
                                                                    .withValues(
                                                                        alpha:
                                                                            0.6),
                                                              ),
                                                              SizedBox(
                                                                  width: 4.w),
                                                              Text(
                                                                'Add Tag',
                                                                style: theme
                                                                    .textTheme
                                                                    .bodySmall
                                                                    ?.copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: theme
                                                                      .colorScheme
                                                                      .onSurface
                                                                      .withValues(
                                                                          alpha:
                                                                              0.7),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        child: Column(
                                          children: [
                                            TweenAnimationBuilder<double>(
                                              tween: Tween<double>(
                                                  begin: 0.0, end: 1.0),
                                              duration: const Duration(
                                                  milliseconds: 400),
                                              curve: Curves.easeOut,
                                              builder: (context, value, child) {
                                                return Opacity(
                                                  opacity:
                                                      value.clamp(0.0, 1.0),
                                                  child: Transform.translate(
                                                    offset: Offset(
                                                        0, (1.0 - value) * 12),
                                                    child: child,
                                                  ),
                                                );
                                              },
                                              child: Container(
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 8),
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context)
                                                      .primaryColor,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: Theme.of(context)
                                                        .dividerColor
                                                        .withValues(alpha: 0.2),
                                                    width: 1,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                              alpha: 0.04),
                                                      blurRadius: 6,
                                                      offset:
                                                          const Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 6,
                                                      vertical: 4),
                                                  child: Theme(
                                                    data: Theme.of(context)
                                                        .copyWith(
                                                      iconTheme: IconThemeData(
                                                        color: Theme.of(context)
                                                            .textTheme
                                                            .bodyLarge
                                                            ?.color,
                                                        size: 15,
                                                      ),
                                                      canvasColor:
                                                          Theme.of(context)
                                                              .primaryColor,
                                                      cardColor:
                                                          Theme.of(context)
                                                              .primaryColor,
                                                      popupMenuTheme:
                                                          PopupMenuThemeData(
                                                        color: Theme.of(context)
                                                            .primaryColor,
                                                        textStyle:
                                                            Theme.of(context)
                                                                .textTheme
                                                                .bodyMedium,
                                                        surfaceTintColor:
                                                            Colors.transparent,
                                                      ),
                                                      dropdownMenuTheme:
                                                          DropdownMenuThemeData(
                                                        menuStyle: MenuStyle(
                                                          backgroundColor:
                                                              WidgetStatePropertyAll(
                                                                  Theme.of(
                                                                          context)
                                                                      .primaryColor),
                                                        ),
                                                        textStyle:
                                                            Theme.of(context)
                                                                .textTheme
                                                                .bodyMedium,
                                                      ),
                                                    ),
                                                    child: quill
                                                        .QuillSimpleToolbar(
                                                      controller:
                                                          _quillController,
                                                      config: const quill
                                                          .QuillSimpleToolbarConfig(
                                                        multiRowsDisplay: false,
                                                        buttonOptions: quill
                                                            .QuillSimpleToolbarButtonOptions(
                                                          base: quill
                                                              .QuillToolbarBaseButtonOptions(
                                                            iconSize: 15,
                                                          ),
                                                        ),
                                                        showFontFamily: false,
                                                        showFontSize: false,
                                                        showSearchButton: false,
                                                        showSubscript: false,
                                                        showSuperscript: false,
                                                        showInlineCode: false,
                                                        showCodeBlock: false,
                                                        showDirection: false,
                                                        showLineHeightButton:
                                                            false,
                                                        showAlignmentButtons:
                                                            false,
                                                        showIndent: false,
                                                        showQuote: false,
                                                        showLink: false,
                                                        showDividers: false,
                                                        showBackgroundColorButton:
                                                            false,
                                                        showClearFormat: true,
                                                        showUndo: true,
                                                        showRedo: true,
                                                        showBoldButton: true,
                                                        showItalicButton: true,
                                                        showUnderLineButton:
                                                            true,
                                                        showStrikeThrough: true,
                                                        showListNumbers: true,
                                                        showListBullets: true,
                                                        showListCheck: true,
                                                        showHeaderStyle: true,
                                                        showColorButton: true,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            TweenAnimationBuilder<double>(
                                              tween: Tween<double>(
                                                  begin: 0.0, end: 1.0),
                                              duration: const Duration(
                                                  milliseconds: 450),
                                              curve: Curves.easeOut,
                                              builder: (context, value, child) {
                                                return Opacity(
                                                  opacity:
                                                      value.clamp(0.0, 1.0),
                                                  child: Transform.translate(
                                                    offset: Offset(
                                                        0, (1.0 - value) * 16),
                                                    child: child,
                                                  ),
                                                );
                                              },
                                              child: GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: () {
                                                  _focusNode.requestFocus();
                                                },
                                                child: Container(
                                                  constraints: BoxConstraints(
                                                    minHeight:
                                                        MediaQuery.of(context)
                                                                .size
                                                                .height *
                                                            0.5,
                                                  ),
                                                  width: double.infinity,
                                                  color: Colors.transparent,
                                                  child:
                                                      quill.QuillEditor.basic(
                                                    controller:
                                                        _quillController,
                                                    focusNode: _focusNode,
                                                    config: const quill
                                                        .QuillEditorConfig(
                                                      scrollable: false,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  Expanded(
                                    child: ValueListenableBuilder(
                                      valueListenable: _imageFile,
                                      builder: (context, imageFile, _) {
                                        return _imageFile.value == null ||
                                                _imageFile.value?.path == null
                                            ? ValueListenableBuilder(
                                                valueListenable: _imageUrl,
                                                builder:
                                                    (context, imageUrl, _) {
                                                  return _imageUrl.value != ""
                                                      ? Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .fromLTRB(16,
                                                                  16, 8, 16),
                                                          child: ClipRRect(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        15),
                                                            child: Column(
                                                              children: [
                                                                InkWell(
                                                                  onTap: () {
                                                                    context.push(
                                                                        AppRoutes
                                                                            .enlargeImage,
                                                                        extra: ImageArgs(
                                                                            imageUrl:
                                                                                _imageUrl.value));
                                                                  },
                                                                  child:
                                                                      Container(
                                                                    height: 140,
                                                                    width: double
                                                                        .maxFinite,
                                                                    color: Theme.of(
                                                                            context)
                                                                        .primaryColor,
                                                                    child:
                                                                        CachedNetworkImage(
                                                                      imageUrl:
                                                                          _imageUrl
                                                                              .value,
                                                                      fit: BoxFit
                                                                          .cover,
                                                                      memCacheHeight:
                                                                          450,
                                                                      errorWidget: (context,
                                                                              url,
                                                                              error) =>
                                                                          Icon(
                                                                        Icons
                                                                            .error,
                                                                        color: Theme.of(context)
                                                                            .colorScheme
                                                                            .error,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                                InkWell(
                                                                  onTap: () {
                                                                    _imageFile
                                                                            .value =
                                                                        null;
                                                                    if (_imageUrl
                                                                            .value !=
                                                                        "") {
                                                                      _notesService
                                                                          .deleteFile(
                                                                              _imageUrl.value);
                                                                      _imageUrl
                                                                          .value = "";
                                                                    }
                                                                  },
                                                                  child:
                                                                      Container(
                                                                    height: 42,
                                                                    width: double
                                                                        .maxFinite,
                                                                    color: Theme.of(
                                                                            context)
                                                                        .colorScheme
                                                                        .error,
                                                                    child:
                                                                        Center(
                                                                      child:
                                                                          Icon(
                                                                        Icons
                                                                            .close,
                                                                        color: Theme.of(context)
                                                                            .colorScheme
                                                                            .onError,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        )
                                                      : const SizedBox();
                                                },
                                              )
                                            : Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                        16, 16, 8, 16),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(15),
                                                  child: Column(
                                                    children: [
                                                      Container(
                                                        height: 140,
                                                        width: double.maxFinite,
                                                        color: Theme.of(context)
                                                            .primaryColor,
                                                        child: Image.file(
                                                            _imageFile.value!,
                                                            fit: BoxFit.cover,
                                                            cacheHeight: 500),
                                                      ),
                                                      ValueListenableBuilder(
                                                        valueListenable: _task,
                                                        builder:
                                                            (context, task, _) {
                                                          return task != null
                                                              ? buildUploadStatus(
                                                                  _task.value!)
                                                              : const SizedBox();
                                                        },
                                                      ),
                                                      InkWell(
                                                        onTap: () {
                                                          _imageFile.value =
                                                              null;
                                                          if (_imageUrl.value !=
                                                              "") {
                                                            _notesService
                                                                .deleteFile(
                                                                    _imageUrl
                                                                        .value);
                                                            _imageUrl.value =
                                                                "";
                                                          }
                                                        },
                                                        child: Container(
                                                          height: 42,
                                                          width: 200,
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .error,
                                                          child: Center(
                                                            child: Icon(
                                                              Icons.close,
                                                              color: Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .onError,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                      },
                                    ),
                                  ),
                                  Expanded(
                                    child: ValueListenableBuilder(
                                      valueListenable: _file,
                                      builder: (context, fileUrl, _) {
                                        return _file.value == null ||
                                                _file.value?.path == null
                                            ? ValueListenableBuilder(
                                                valueListenable: _fileUrl,
                                                builder: (context, fileUrl, _) {
                                                  return _fileUrl.value != ""
                                                      ? Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .fromLTRB(8,
                                                                  16, 16, 16),
                                                          child: ClipRRect(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        15),
                                                            child: Column(
                                                              children: [
                                                                InkWell(
                                                                  onTap: () {
                                                                    context.push(
                                                                        AppRoutes
                                                                            .pdfView,
                                                                        extra: Args(
                                                                            fileUrl:
                                                                                _fileUrl.value,
                                                                            fileName: widget.note!.fileName ?? ""));
                                                                  },
                                                                  child:
                                                                      Container(
                                                                    height: 140,
                                                                    width: double
                                                                        .maxFinite,
                                                                    color: Theme.of(
                                                                            context)
                                                                        .primaryColor,
                                                                    child:
                                                                        Center(
                                                                      child:
                                                                          Column(
                                                                        mainAxisAlignment:
                                                                            MainAxisAlignment.center,
                                                                        children: [
                                                                          Icon(
                                                                              path.extension(widget.note!.fileName!) == ".pdf"
                                                                                  ? Icons.picture_as_pdf
                                                                                  : path.extension(widget.note!.fileName!) == ".pptx"
                                                                                      ? Icons.present_to_all
                                                                                      : Icons.file_copy,
                                                                              size: 48,
                                                                              color: Theme.of(context).iconTheme.color),
                                                                          const SizedBox(
                                                                              height: 10),
                                                                          Text(
                                                                            "${widget.note?.fileName}",
                                                                            textAlign:
                                                                                TextAlign.center,
                                                                            maxLines:
                                                                                2,
                                                                            style:
                                                                                Theme.of(context).textTheme.bodySmall,
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                                InkWell(
                                                                  onTap: () {
                                                                    _file.value =
                                                                        null;
                                                                    if (_fileUrl
                                                                            .value !=
                                                                        "") {
                                                                      _notesService
                                                                          .deleteFile(
                                                                              _fileUrl.value);
                                                                      _fileUrl.value =
                                                                          "";
                                                                      _fileName
                                                                          .value = "";
                                                                    }
                                                                  },
                                                                  child:
                                                                      Container(
                                                                    height: 42,
                                                                    width: 200,
                                                                    color: Theme.of(
                                                                            context)
                                                                        .colorScheme
                                                                        .error,
                                                                    child:
                                                                        Center(
                                                                      child:
                                                                          Icon(
                                                                        Icons
                                                                            .close,
                                                                        color: Theme.of(context)
                                                                            .colorScheme
                                                                            .onError,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        )
                                                      : const SizedBox();
                                                },
                                              )
                                            : Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                        8, 16, 16, 16),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(15),
                                                  child: Column(
                                                    children: [
                                                      Container(
                                                        height: 140,
                                                        width: double.maxFinite,
                                                        color: Theme.of(context)
                                                            .primaryColor,
                                                        child: Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                          children: [
                                                            Icon(
                                                                path.extension(_file
                                                                            .value!
                                                                            .path) ==
                                                                        ".pdf"
                                                                    ? Icons
                                                                        .picture_as_pdf
                                                                    : path.extension(_file.value!.path) ==
                                                                            ".pptx"
                                                                        ? Icons
                                                                            .present_to_all
                                                                        : Icons
                                                                            .file_copy,
                                                                size: 48,
                                                                color: Theme.of(
                                                                        context)
                                                                    .iconTheme
                                                                    .color),
                                                            const SizedBox(
                                                                height: 10),
                                                            Text(
                                                              _file.value!.path
                                                                  .split("/")
                                                                  .last,
                                                              textAlign:
                                                                  TextAlign
                                                                      .center,
                                                              maxLines: 2,
                                                              style: Theme.of(
                                                                      context)
                                                                  .textTheme
                                                                  .bodySmall,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            )
                                                          ],
                                                        ),
                                                      ),
                                                      ValueListenableBuilder(
                                                        valueListenable:
                                                            _taskFile,
                                                        builder:
                                                            (context, task, _) {
                                                          return task != null
                                                              ? buildFileUploadStatus(
                                                                  _taskFile
                                                                      .value!)
                                                              : const SizedBox();
                                                        },
                                                      ),
                                                      InkWell(
                                                        onTap: () {
                                                          _file.value = null;
                                                          if (_fileUrl.value !=
                                                              "") {
                                                            _notesService
                                                                .deleteFile(
                                                                    _fileUrl
                                                                        .value);
                                                            _fileUrl.value = "";
                                                            _fileName.value =
                                                                "";
                                                          }
                                                        },
                                                        child: Container(
                                                          height: 42,
                                                          width: 200,
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .error,
                                                          child: Center(
                                                            child: Icon(
                                                                Icons.close,
                                                                color: Theme.of(
                                                                        context)
                                                                    .colorScheme
                                                                    .onError),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 0, 16),
                                child: SizedBox(
                                  height: 100.h,
                                  child: ColorSlider(
                                    noteColor: _color.value,
                                    callBackColorTapped: (color) {
                                      _color.value = color;
                                      _saveNoteIfTextNotEmpty();
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                default:
                  return const Center(
                    child: SimpleCircularLoader(),
                  );
              }
            },
          ),
        ),
      ),
    );
  }

  void _downloadNoteAsPdf(BuildContext context) {
    final title = _titleController.text.trim();
    final content = _noteEditorCubit.getPlainText();
    final createdDate = _createdDate.value.isEmpty
        ? DateFormat.yMMMMd().format(DateTime.now())
        : DateFormat.yMMMMd().format(DateTime.parse(_createdDate.value));

    if (content.isEmpty && title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Cannot download empty note'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    context.read<PdfDownloadCubit>().downloadNoteAsPdf(
          title: title,
          content: content,
          createdDate: createdDate,
        );
  }

  Future uploadImage() async {
    if (_imageFile.value == null) return;
    final fileName = path.basename(_imageFile.value!.path);
    _task.value = _notesService.uploadFile(fileName, _imageFile.value!);

    if (_task.value == null) return;
    final snapshot = await _task.value!.whenComplete(() {});
    final urlDownload = await snapshot.ref.getDownloadURL();
    _imageUrl.value = urlDownload;
    await _saveNoteIfTextNotEmpty();
  }

  Future uploadFile() async {
    if (_file.value == null) return;
    final fileName = path.basename(_file.value!.path);
    _taskFile.value =
        _notesService.uploadFile("$fileName${DateTime.now()}", _file.value!);

    if (_taskFile.value == null) return;
    final snapshot = await _taskFile.value!.whenComplete(() {});
    final urlDownload = await snapshot.ref.getDownloadURL();
    _fileUrl.value = urlDownload;
    _fileName.value = _file.value!.path.split("/").last;
    await _saveNoteIfTextNotEmpty();
  }

  Widget buildUploadStatus(UploadTask task) => StreamBuilder<TaskSnapshot>(
        stream: task.snapshotEvents,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final snap = snapshot.data!;
            final progress = snap.bytesTransferred / snap.totalBytes;
            return progress == 1.0
                ? const SizedBox()
                : Container(
                    width: 200,
                    alignment: Alignment.topCenter,
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      color: Theme.of(context).colorScheme.primary,
                      minHeight: 10,
                    ),
                  );
          } else {
            return Container(
                height: 10,
                width: 200,
                color: Theme.of(context).colorScheme.surface);
          }
        },
      );

  Widget buildFileUploadStatus(UploadTask task) => StreamBuilder<TaskSnapshot>(
        stream: task.snapshotEvents,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final snap = snapshot.data!;
            final progress = snap.bytesTransferred / snap.totalBytes;
            return progress == 1.0
                ? const SizedBox()
                : Container(
                    width: 200,
                    alignment: Alignment.topCenter,
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      color: Theme.of(context).colorScheme.primary,
                      minHeight: 10,
                    ),
                  );
          } else {
            return Container(
                height: 10,
                width: 200,
                color: Theme.of(context).colorScheme.surface);
          }
        },
      );
}
