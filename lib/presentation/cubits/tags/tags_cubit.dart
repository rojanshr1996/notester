import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notester/data/local/entities/local_tag.dart';
import 'package:notester/domain/repositories/tag_repository.dart';
import 'package:notester/presentation/cubits/tags/tags_state.dart';

class TagsCubit extends Cubit<TagsState> {
  final TagRepository tagRepository;
  StreamSubscription<List<LocalTag>>? _tagsSubscription;

  TagsCubit({required this.tagRepository}) : super(const TagsState());

  void loadTags(String ownerUserId) {
    emit(state.copyWith(isLoading: true));
    _tagsSubscription?.cancel();
    _tagsSubscription =
        tagRepository.getTags(ownerUserId: ownerUserId).listen(
      (tags) {
        emit(state.copyWith(tags: tags, isLoading: false));
      },
      onError: (e) {
        emit(state.copyWith(errorMessage: e.toString(), isLoading: false));
      },
    );
  }

  void selectTag(String? tagName) {
    if (tagName == null || state.selectedTag == tagName) {
      emit(state.copyWith(clearSelectedTag: true));
    } else {
      emit(state.copyWith(selectedTag: tagName));
    }
  }

  Future<void> createTag({
    required String ownerUserId,
    required String name,
    String color = '',
  }) async {
    try {
      await tagRepository.createTag(
        ownerUserId: ownerUserId,
        name: name,
        color: color,
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> deleteTag(String firebaseId) async {
    try {
      await tagRepository.deleteTag(firebaseId: firebaseId);
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  @override
  Future<void> close() {
    _tagsSubscription?.cancel();
    return super.close();
  }
}
