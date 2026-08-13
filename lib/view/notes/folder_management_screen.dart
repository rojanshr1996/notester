import 'package:custom_widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/presentation/cubits/folder/folder_cubit.dart';
import 'package:notester/presentation/cubits/folder/folder_state.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/widgets/custom_text_enter_field.dart';
import 'package:notester/widgets/simple_circular_loader.dart';
import 'package:notester/widgets/staggered_entrance.dart';

class FolderManagementScreen extends StatelessWidget {
  const FolderManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final userId = getIt<AuthServices>().currentUser?.id ?? '';
        final cubit = FolderCubit(folderRepository: getIt<FolderRepository>());
        cubit.loadFolders(userId);
        return cubit;
      },
      child: const _FolderManagementView(),
    );
  }
}

class _FolderManagementView extends StatelessWidget {
  const _FolderManagementView();

  Widget _buildStaggeredItem(
      {Key? key, required int index, required Widget child}) {
    return StaggeredEntrance(
      key: key,
      index: index,
      child: child,
    );
  }

  void _showAddFolderDialog(BuildContext context) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;

        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
            side: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.15),
            ),
          ),
          titlePadding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 8.h),
          contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
          actionsPadding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.create_new_folder_rounded,
                  color: theme.colorScheme.primary,
                  size: 18.r,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Create New Folder',
                  softWrap: true,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Organize your notes by creating custom categories.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              SizedBox(height: 14.h),
              CustomTextEnterField(
                textEditingController: textController,
                autofocus: true,
                hintText: 'e.g., Work, Personal, Ideas',
                fillColor: isDark
                    ? theme.scaffoldBackgroundColor
                    : theme.colorScheme.surface,
                filled: true,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: theme.colorScheme.onSurface,
                ),
                hintStyle: TextStyle(
                  fontSize: 13.sp,
                  color: theme.hintColor.withValues(alpha: 0.6),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14.w,
                  vertical: 12.h,
                ),
                prefixIcon: Icon(
                  Icons.folder_open_rounded,
                  color: theme.colorScheme.primary,
                  size: 18.r,
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onPressed: () {
                final name = textController.text.trim();
                if (name.isEmpty) return;

                final existingFolders =
                    context.read<FolderCubit>().state.folders;
                final isDuplicate = existingFolders.any(
                  (f) => f.name.trim().toLowerCase() == name.toLowerCase(),
                );

                if (isDuplicate) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("A folder named '$name' already exists."),
                      backgroundColor: theme.colorScheme.error,
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                  );
                  return;
                }

                final userId = getIt<AuthServices>().currentUser?.id ?? '';
                context.read<FolderCubit>().createFolder(
                      ownerUserId: userId,
                      name: name,
                    );
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                'Create',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showEditFolderDialog(BuildContext context, LocalFolder folder) {
    final textController = TextEditingController(text: folder.name);
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final isDark = theme.brightness == Brightness.dark;

        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
            side: BorderSide(
              color: theme.colorScheme.outline.withValues(alpha: 0.15),
            ),
          ),
          titlePadding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 8.h),
          contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
          actionsPadding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.edit_note_rounded,
                  color: theme.colorScheme.primary,
                  size: 18.r,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Rename Folder',
                  softWrap: true,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter a new name for this folder.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              SizedBox(height: 14.h),
              CustomTextEnterField(
                textEditingController: textController,
                autofocus: true,
                hintText: 'Folder Name',
                fillColor: isDark
                    ? theme.scaffoldBackgroundColor
                    : theme.colorScheme.surface,
                filled: true,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: theme.colorScheme.onSurface,
                ),
                hintStyle: TextStyle(
                  fontSize: 13.sp,
                  color: theme.hintColor.withValues(alpha: 0.6),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onPressed: () {
                final name = textController.text.trim();
                if (name.isEmpty) return;

                final existingFolders =
                    context.read<FolderCubit>().state.folders;
                final isDuplicate = existingFolders.any(
                  (f) =>
                      f.firebaseId != folder.firebaseId &&
                      f.name.trim().toLowerCase() == name.toLowerCase(),
                );

                if (isDuplicate) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("A folder named '$name' already exists."),
                      backgroundColor: theme.colorScheme.error,
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                  );
                  return;
                }

                context.read<FolderCubit>().updateFolder(
                      firebaseId: folder.firebaseId,
                      name: name,
                    );
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                'Save',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeaderCard(BuildContext context, int folderCount) {
    final theme = Theme.of(context);

    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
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
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(
              Icons.folder_copy_rounded,
              color: Colors.amber,
              size: 26.r,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Folder Manager",
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  "$folderCount custom ${folderCount == 1 ? 'folder' : 'folders'} available to categorize notes",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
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
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: theme.colorScheme.onSurface,
              size: 20.r,
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              }
            },
          ),
          title: Text(
            'Manage Folders',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          centerTitle: true,
        ),
        floatingActionButton: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            onPressed: () => _showAddFolderDialog(context),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
            icon: Icon(Icons.create_new_folder_rounded, size: 20.r),
            label: Text(
              'New Folder',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
        ),
        body: BlocBuilder<FolderCubit, FolderState>(
          builder: (context, state) {
            if (state.isLoading) {
              return const Center(child: SimpleCircularLoader());
            }

            if (state.folders.isEmpty) {
              return _buildStaggeredItem(
                index: 0,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.r),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(20.r),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.folder_off_rounded,
                            size: 54.r,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'No folders created yet',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Tap the button below to add your first folder.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _buildStaggeredItem(
                    index: 0,
                    child: _buildHeaderCard(context, state.folders.length),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 4.h,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final folder = state.folders[index];
                        return _buildStaggeredItem(
                          index: index + 1,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 10.h),
                            child: Container(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: theme.colorScheme.outline
                                      .withValues(alpha: 0.15),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.colorScheme.shadow,
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(16.r),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16.w,
                                    vertical: 4.h,
                                  ),
                                  leading: Container(
                                    padding: EdgeInsets.all(10.r),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.amber.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                    child: Icon(
                                      Icons.folder_rounded,
                                      color: Colors.amber,
                                      size: 22.r,
                                    ),
                                  ),
                                  title: Text(
                                    folder.name,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          Icons.edit_outlined,
                                          size: 20.r,
                                          color: theme.colorScheme.primary,
                                        ),
                                        onPressed: () => _showEditFolderDialog(
                                            context, folder),
                                        tooltip: 'Rename Folder',
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20.r,
                                          color: theme.colorScheme.error,
                                        ),
                                        onPressed: () {
                                          context
                                              .read<FolderCubit>()
                                              .deleteFolder(folder.firebaseId);
                                        },
                                        tooltip: 'Delete Folder',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: state.folders.length,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
