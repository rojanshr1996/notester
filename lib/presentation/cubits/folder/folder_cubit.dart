import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/presentation/cubits/folder/folder_state.dart';

class FolderCubit extends Cubit<FolderState> {
  final FolderRepository folderRepository;
  StreamSubscription<List<LocalFolder>>? _folderSubscription;

  FolderCubit({required this.folderRepository}) : super(const FolderState());

  void loadFolders(String ownerUserId) {
    emit(state.copyWith(isLoading: true));
    _folderSubscription?.cancel();
    _folderSubscription =
        folderRepository.getFolders(ownerUserId: ownerUserId).listen(
      (folders) {
        emit(state.copyWith(folders: folders, isLoading: false));
      },
      onError: (e) {
        emit(state.copyWith(errorMessage: e.toString(), isLoading: false));
      },
    );
  }

  void selectFolder(LocalFolder? folder) {
    if (folder == null) {
      emit(state.copyWith(clearSelectedFolder: true));
    } else {
      emit(state.copyWith(selectedFolder: folder));
    }
  }

  Future<void> createFolder({
    required String ownerUserId,
    required String name,
    String color = '',
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;

    final isDuplicate = state.folders.any(
      (f) => f.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (isDuplicate) {
      emit(
          state.copyWith(errorMessage: 'Folder "$trimmedName" already exists'));
      return;
    }

    try {
      await folderRepository.createFolder(
        ownerUserId: ownerUserId,
        name: trimmedName,
        color: color,
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> updateFolder({
    required String firebaseId,
    required String name,
    String? color,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;

    final isDuplicate = state.folders.any(
      (f) =>
          f.firebaseId != firebaseId &&
          f.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (isDuplicate) {
      emit(
          state.copyWith(errorMessage: 'Folder "$trimmedName" already exists'));
      return;
    }

    try {
      await folderRepository.updateFolder(
        firebaseId: firebaseId,
        name: trimmedName,
        color: color,
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> deleteFolder(String firebaseId) async {
    try {
      await folderRepository.deleteFolder(firebaseId: firebaseId);
      if (state.selectedFolder?.firebaseId == firebaseId) {
        emit(state.copyWith(clearSelectedFolder: true));
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  @override
  Future<void> close() {
    _folderSubscription?.cancel();
    return super.close();
  }
}
