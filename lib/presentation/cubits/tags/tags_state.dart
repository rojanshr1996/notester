import 'package:equatable/equatable.dart';
import 'package:notester/data/local/entities/local_tag.dart';

class TagsState extends Equatable {
  final List<LocalTag> tags;
  final String? selectedTag;
  final bool isLoading;
  final String? errorMessage;

  const TagsState({
    this.tags = const [],
    this.selectedTag,
    this.isLoading = false,
    this.errorMessage,
  });

  TagsState copyWith({
    List<LocalTag>? tags,
    String? selectedTag,
    bool clearSelectedTag = false,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TagsState(
      tags: tags ?? this.tags,
      selectedTag: clearSelectedTag ? null : (selectedTag ?? this.selectedTag),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [tags, selectedTag, isLoading, errorMessage];
}
