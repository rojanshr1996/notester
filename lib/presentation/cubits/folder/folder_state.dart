import 'package:equatable/equatable.dart';
import 'package:notester/data/local/entities/local_folder.dart';

class FolderState extends Equatable {
  final List<LocalFolder> folders;
  final LocalFolder? selectedFolder;
  final bool isLoading;
  final String? errorMessage;

  const FolderState({
    this.folders = const [],
    this.selectedFolder,
    this.isLoading = false,
    this.errorMessage,
  });

  FolderState copyWith({
    List<LocalFolder>? folders,
    LocalFolder? selectedFolder,
    bool clearSelectedFolder = false,
    bool? isLoading,
    String? errorMessage,
  }) {
    return FolderState(
      folders: folders ?? this.folders,
      selectedFolder:
          clearSelectedFolder ? null : (selectedFolder ?? this.selectedFolder),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [folders, selectedFolder, isLoading, errorMessage];
}
