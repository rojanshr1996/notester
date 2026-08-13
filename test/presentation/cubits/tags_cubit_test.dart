import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:notester/data/local/entities/local_tag.dart';
import 'package:notester/domain/repositories/tag_repository.dart';
import 'package:notester/presentation/cubits/tags/tags_cubit.dart';
import 'package:notester/presentation/cubits/tags/tags_state.dart';

class FakeTagRepository implements TagRepository {
  final StreamController<List<LocalTag>> _controller =
      StreamController<List<LocalTag>>.broadcast();
  final List<LocalTag> _tags = [];

  @override
  Stream<List<LocalTag>> getTags({required String ownerUserId}) {
    Future.microtask(() => _controller.add(List.from(_tags)));
    return _controller.stream;
  }

  @override
  Future<LocalTag> createTag({
    required String ownerUserId,
    required String name,
    String color = '',
  }) async {
    final tag = LocalTag(
      obId: _tags.length + 1,
      firebaseId: 'tag_${_tags.length + 1}',
      ownerUserId: ownerUserId,
      name: name,
      color: color,
    );
    _tags.add(tag);
    _controller.add(List.from(_tags));
    return tag;
  }

  @override
  Future<void> deleteTag({required String firebaseId}) async {
    _tags.removeWhere((t) => t.firebaseId == firebaseId);
    _controller.add(List.from(_tags));
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TagsCubit', () {
    late TagsCubit cubit;
    late FakeTagRepository repository;

    setUp(() {
      repository = FakeTagRepository();
      cubit = TagsCubit(tagRepository: repository);
    });

    tearDown(() {
      cubit.close();
      repository.dispose();
    });

    test('initial state is default TagsState', () {
      expect(cubit.state, equals(const TagsState()));
    });

    test('loadTags emits tags list from repository', () async {
      await repository.createTag(ownerUserId: 'user1', name: 'Urgent');
      cubit.loadTags('user1');
      await Future.delayed(Duration.zero);

      expect(cubit.state.tags.isNotEmpty, isTrue);
      expect(cubit.state.tags.first.name, equals('Urgent'));
    });

    test('selectTag updates selectedTag state and toggles off if same tag selected', () {
      cubit.selectTag('Work');
      expect(cubit.state.selectedTag, equals('Work'));

      cubit.selectTag('Work');
      expect(cubit.state.selectedTag, isNull);
    });

    test('createTag creates tag via repository', () async {
      cubit.loadTags('user1');
      await Future.delayed(Duration.zero);

      await cubit.createTag(ownerUserId: 'user1', name: 'Feature');
      await Future.delayed(Duration.zero);

      expect(cubit.state.tags.any((t) => t.name == 'Feature'), isTrue);
    });

    test('deleteTag removes tag via repository', () async {
      final tag =
          await repository.createTag(ownerUserId: 'user1', name: 'Old');
      cubit.loadTags('user1');
      await Future.delayed(Duration.zero);

      await cubit.deleteTag(tag.firebaseId);
      await Future.delayed(Duration.zero);

      expect(cubit.state.tags.every((t) => t.name != 'Old'), isTrue);
    });
  });
}
