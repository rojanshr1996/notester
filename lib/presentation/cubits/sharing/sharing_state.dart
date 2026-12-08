import 'package:equatable/equatable.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';

class SharingState extends Equatable {
  final List<String> collaborators;
  final CloudChecklist? activeChecklist;
  final List<CloudChecklist> sharedChecklists;
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  const SharingState({
    this.collaborators = const [],
    this.activeChecklist,
    this.sharedChecklists = const [],
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  SharingState copyWith({
    List<String>? collaborators,
    CloudChecklist? activeChecklist,
    bool clearActiveChecklist = false,
    List<CloudChecklist>? sharedChecklists,
    bool? isLoading,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? successMessage,
    bool clearSuccessMessage = false,
  }) {
    return SharingState(
      collaborators: collaborators ?? this.collaborators,
      activeChecklist: clearActiveChecklist
          ? null
          : (activeChecklist ?? this.activeChecklist),
      sharedChecklists: sharedChecklists ?? this.sharedChecklists,
      isLoading: isLoading ?? this.isLoading,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccessMessage ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        collaborators,
        activeChecklist,
        sharedChecklists,
        isLoading,
        errorMessage,
        successMessage,
      ];
}
