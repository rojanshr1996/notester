import 'dart:async';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/data/local/objectbox_store.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/objectbox.g.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';

class FolderRepositoryImpl implements FolderRepository {
  final ObjectBoxStore localStore;
  final FirebaseCloudStorage cloudStorage;

  FolderRepositoryImpl({
    required this.localStore,
    required this.cloudStorage,
  });

  @override
  Stream<List<LocalFolder>> getFolders({required String ownerUserId}) {
    return localStore.folderBox
        .query(LocalFolder_.ownerUserId.equals(ownerUserId))
        .watch(triggerImmediately: true)
        .map((query) => query.find());
  }

  @override
  Future<LocalFolder> createFolder({
    required String ownerUserId,
    required String name,
    String color = '',
  }) async {
    final tempId = 'folder_${DateTime.now().millisecondsSinceEpoch}';
    final folder = LocalFolder(
      firebaseId: tempId,
      ownerUserId: ownerUserId,
      name: name,
      color: color,
      createdAt: DateTime.now().toIso8601String(),
    );
    localStore.folderBox.put(folder);
    return folder;
  }

  @override
  Future<void> updateFolder({
    required String firebaseId,
    required String name,
    String? color,
  }) async {
    final folder = localStore.folderBox
        .query(LocalFolder_.firebaseId.equals(firebaseId))
        .build()
        .findFirst();
    if (folder != null) {
      folder.name = name;
      if (color != null) folder.color = color;
      localStore.folderBox.put(folder);
    }
  }

  @override
  Future<void> deleteFolder({required String firebaseId}) async {
    final folder = localStore.folderBox
        .query(LocalFolder_.firebaseId.equals(firebaseId))
        .build()
        .findFirst();
    if (folder != null) {
      localStore.folderBox.remove(folder.obId);
    }
  }
}
