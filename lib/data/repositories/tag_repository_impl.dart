import 'dart:async';
import 'package:notester/data/local/entities/local_tag.dart';
import 'package:notester/data/local/objectbox_store.dart';
import 'package:notester/domain/repositories/tag_repository.dart';
import 'package:notester/objectbox.g.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';

class TagRepositoryImpl implements TagRepository {
  final ObjectBoxStore localStore;
  final FirebaseCloudStorage cloudStorage;

  TagRepositoryImpl({
    required this.localStore,
    required this.cloudStorage,
  });

  @override
  Stream<List<LocalTag>> getTags({required String ownerUserId}) {
    return localStore.tagBox
        .query(LocalTag_.ownerUserId.equals(ownerUserId))
        .watch(triggerImmediately: true)
        .map((query) => query.find());
  }

  @override
  Future<LocalTag> createTag({
    required String ownerUserId,
    required String name,
    String color = '',
  }) async {
    final existing = localStore.tagBox
        .query(LocalTag_.ownerUserId
            .equals(ownerUserId)
            .and(LocalTag_.name.equals(name)))
        .build()
        .findFirst();
    if (existing != null) return existing;

    final tempId = 'tag_${DateTime.now().millisecondsSinceEpoch}';
    final tag = LocalTag(
      firebaseId: tempId,
      ownerUserId: ownerUserId,
      name: name,
      color: color,
    );
    localStore.tagBox.put(tag);
    return tag;
  }

  @override
  Future<void> deleteTag({required String firebaseId}) async {
    final tag = localStore.tagBox
        .query(LocalTag_.firebaseId.equals(firebaseId))
        .build()
        .findFirst();
    if (tag != null) {
      localStore.tagBox.remove(tag.obId);
    }
  }
}
