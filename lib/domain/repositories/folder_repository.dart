import 'package:notester/data/local/entities/local_folder.dart';

/// Abstract repository defining all Folder operations.
abstract class FolderRepository {
  /// Returns a real-time [Stream] of folders belonging to [ownerUserId].
  Stream<List<LocalFolder>> getFolders({required String ownerUserId});

  /// Creates a new folder for [ownerUserId].
  Future<LocalFolder> createFolder({
    required String ownerUserId,
    required String name,
    String color = '',
  });

  /// Updates an existing folder identified by [firebaseId].
  Future<void> updateFolder({
    required String firebaseId,
    required String name,
    String? color,
  });

  /// Deletes a folder identified by [firebaseId].
  Future<void> deleteFolder({required String firebaseId});
}
