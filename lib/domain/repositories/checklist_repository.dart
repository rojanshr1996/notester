import 'package:notester/services/cloud/cloud_checklist.dart';

/// Abstract repository defining all Checklist data operations.
///
/// Implementations delegate to a concrete data source such as
/// [FirebaseCloudStorage].
abstract class ChecklistRepository {
  /// Returns a real-time [Stream] of all checklists belonging to [ownerUserId] or shared with [userEmail].
  ///
  /// Checklists are sorted: favourites first, then by creation date (newest first).
  Stream<Iterable<CloudChecklist>> allChecklists({
    required String ownerUserId,
    String? userEmail,
  });

  /// Creates a blank checklist for [ownerUserId] and returns the persisted entity.
  Future<CloudChecklist> createNewChecklist({required String ownerUserId});

  /// Persists changes to an existing checklist identified by [documentId].
  Future<void> updateChecklist({
    required String documentId,
    required String title,
    required List<ChecklistItem> items,
    String? createdDate,
    bool? favourite,
    String? reminder,
    int? reminderTimestamp,
  });

  /// Removes the checklist identified by [documentId] from the data source.
  Future<void> deleteChecklist({required String documentId});

  /// Returns a real-time [Stream] of favourite checklists for [ownerUserId].
  Stream<Iterable<CloudChecklist>> allFavouriteChecklists({
    required String ownerUserId,
    bool? favourite,
  });

  /// Shares a checklist with [email].
  Future<void> shareChecklist({
    required String checklistId,
    required String email,
  });

  /// Unshares a checklist from [email].
  Future<void> unshareChecklist({
    required String checklistId,
    required String email,
  });

  /// Returns a real-time [Stream] of checklists shared with [userEmail].
  Stream<Iterable<CloudChecklist>> getSharedChecklists({
    required String userEmail,
  });

  /// Returns a live real-time stream of updates for a single checklist.
  Stream<CloudChecklist?> streamChecklist({
    required String checklistId,
  });
}
