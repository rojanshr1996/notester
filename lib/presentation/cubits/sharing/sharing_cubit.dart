import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/presentation/cubits/sharing/sharing_state.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';

class SharingCubit extends Cubit<SharingState> {
  final FirebaseCloudStorage cloudStorage;
  final ChecklistRepository? checklistRepository;
  StreamSubscription<CloudChecklist?>? _liveChecklistSubscription;
  StreamSubscription<Iterable<CloudChecklist>>? _sharedChecklistsSubscription;

  SharingCubit({
    required this.cloudStorage,
    this.checklistRepository,
  }) : super(const SharingState());

  void setChecklist(CloudChecklist checklist) {
    final uniqueCollaborators = checklist.sharedWith.toSet().toList();
    emit(state.copyWith(
      activeChecklist: checklist,
      collaborators: uniqueCollaborators,
    ));
  }

  void subscribeToLiveChecklist(String checklistId) {
    emit(state.copyWith(isLoading: true));
    _liveChecklistSubscription?.cancel();
    final stream =
        checklistRepository?.streamChecklist(checklistId: checklistId) ??
            cloudStorage.streamChecklist(checklistId);

    _liveChecklistSubscription = stream.listen(
      (checklist) {
        if (checklist != null) {
          final uniqueCollaborators = checklist.sharedWith.toSet().toList();
          emit(state.copyWith(
            activeChecklist: checklist,
            collaborators: uniqueCollaborators,
            isLoading: false,
          ));
        } else {
          emit(state.copyWith(isLoading: false));
        }
      },
      onError: (error) {
        emit(state.copyWith(
          errorMessage: error.toString(),
          isLoading: false,
        ));
      },
    );
  }

  void loadSharedChecklists(String userEmail) {
    if (userEmail.isEmpty) return;
    emit(state.copyWith(isLoading: true));
    _sharedChecklistsSubscription?.cancel();
    final stream =
        checklistRepository?.getSharedChecklists(userEmail: userEmail) ??
            cloudStorage.getSharedChecklists(userEmail);

    _sharedChecklistsSubscription = stream.listen(
      (checklists) {
        emit(state.copyWith(
          sharedChecklists: checklists.toList(),
          isLoading: false,
        ));
      },
      onError: (error) {
        emit(state.copyWith(
          errorMessage: error.toString(),
          isLoading: false,
        ));
      },
    );
  }

  Future<void> shareChecklist(String checklistId, String email) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      emit(state.copyWith(errorMessage: 'Please enter a valid email address'));
      return;
    }

    if (state.collaborators.contains(trimmedEmail)) {
      emit(state.copyWith(
          errorMessage: 'Checklist is already shared with this email'));
      return;
    }

    emit(state.copyWith(
        isLoading: true, clearErrorMessage: true, clearSuccessMessage: true));
    try {
      if (checklistRepository != null) {
        await checklistRepository!
            .shareChecklist(checklistId: checklistId, email: trimmedEmail);
      } else {
        await cloudStorage.shareChecklist(checklistId, trimmedEmail);
      }
      final updatedCollaborators = List<String>.from(state.collaborators);
      if (!updatedCollaborators.contains(trimmedEmail)) {
        updatedCollaborators.add(trimmedEmail);
      }
      emit(state.copyWith(
        collaborators: updatedCollaborators.toSet().toList(),
        isLoading: false,
        successMessage: 'Successfully shared checklist with $trimmedEmail',
      ));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to share checklist: ${e.toString()}',
        isLoading: false,
      ));
    }
  }

  Future<void> unshareChecklist(String checklistId, String email) async {
    final trimmedEmail = email.trim();
    emit(state.copyWith(
        isLoading: true, clearErrorMessage: true, clearSuccessMessage: true));
    try {
      if (checklistRepository != null) {
        await checklistRepository!
            .unshareChecklist(checklistId: checklistId, email: trimmedEmail);
      } else {
        await cloudStorage.unshareChecklist(checklistId, trimmedEmail);
      }
      final updatedCollaborators =
          state.collaborators.where((e) => e != trimmedEmail).toSet().toList();
      emit(state.copyWith(
        collaborators: updatedCollaborators,
        isLoading: false,
        successMessage: 'Removed $trimmedEmail from collaborators',
      ));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Failed to remove collaborator: ${e.toString()}',
        isLoading: false,
      ));
    }
  }

  void clearMessages() {
    emit(state.copyWith(clearErrorMessage: true, clearSuccessMessage: true));
  }

  @override
  Future<void> close() {
    _liveChecklistSubscription?.cancel();
    _sharedChecklistsSubscription?.cancel();
    return super.close();
  }
}
