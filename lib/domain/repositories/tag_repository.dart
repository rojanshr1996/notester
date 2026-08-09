import 'package:notester/data/local/entities/local_tag.dart';

/// Abstract repository defining Tag data operations.
abstract class TagRepository {
  /// Returns a real-time [Stream] of tags belonging to [ownerUserId].
  Stream<List<LocalTag>> getTags({required String ownerUserId});

  /// Creates a new tag for [ownerUserId].
  Future<LocalTag> createTag({
    required String ownerUserId,
    required String name,
    String color = '',
  });

  /// Deletes a tag identified by [firebaseId].
  Future<void> deleteTag({required String firebaseId});
}
