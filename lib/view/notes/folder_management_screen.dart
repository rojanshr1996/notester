import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/presentation/cubits/folder/folder_cubit.dart';
import 'package:notester/presentation/cubits/folder/folder_state.dart';
import 'package:notester/services/auth_services.dart';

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

  void _showAddFolderDialog(BuildContext context) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          backgroundColor: theme.primaryColor,
          title: Text(
            'Create New Folder',
            style: theme.textTheme.headlineSmall,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Organize your notes by creating custom folders.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: textController,
                autofocus: true,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  labelText: 'Folder Name',
                  labelStyle: theme.textTheme.bodyMedium,
                  hintText: 'e.g., Work, Personal',
                  hintStyle: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
              ),
            ],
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
              onPressed: () {
                final name = textController.text.trim();
                if (name.isNotEmpty) {
                  final userId = getIt<AuthServices>().currentUser?.id ?? '';
                  context.read<FolderCubit>().createFolder(
                        ownerUserId: userId,
                        name: name,
                      );
                }
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                'Create',
                style: theme.textTheme.bodyMedium?.copyWith(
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
        return AlertDialog(
          backgroundColor: theme.primaryColor,
          title: Text(
            'Rename Folder',
            style: theme.textTheme.headlineSmall,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter a new name for this folder.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: textController,
                autofocus: true,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  labelText: 'Folder Name',
                  labelStyle: theme.textTheme.bodyMedium,
                  hintText: 'Folder Name',
                  hintStyle: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
              ),
            ],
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
              onPressed: () {
                final name = textController.text.trim();
                if (name.isNotEmpty) {
                  context.read<FolderCubit>().updateFolder(
                        firebaseId: folder.firebaseId,
                        name: name,
                      );
                }
                Navigator.of(dialogContext).pop();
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Folders'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddFolderDialog(context),
        icon: const Icon(Icons.create_new_folder),
        label: const Text('New Folder'),
      ),
      body: BlocBuilder<FolderCubit, FolderState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.folders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.folder_open, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No folders created yet',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: state.folders.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final folder = state.folders[index];
              return ListTile(
                leading: const Icon(Icons.folder, color: Colors.amber),
                title: Text(folder.name),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () => _showEditFolderDialog(context, folder),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: () {
                        context.read<FolderCubit>().deleteFolder(folder.firebaseId);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
