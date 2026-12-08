import 'package:notester/services/cloud/cloud_note.dart';

/// Abstract repository defining all Note data operations.
///
/// Implementations delegate to a concrete data source such as
/// [FirebaseCloudStorage].
abstract class NoteRepository {
  /// Returns a real-time [Stream] of all notes belonging to [ownerUserId].
  ///
  /// Notes are sorted: favourites first, then by creation date (newest first).
  Stream<Iterable<CloudNote>> getAllNotes({required String ownerUserId});

  /// Creates a blank note for [ownerUserId] and returns the persisted entity.
  Future<CloudNote> createNote({required String ownerUserId});

  /// Persists changes to an existing note identified by [documentId].
  Future<void> updateNote({
    required String documentId,
    required String text,
    required String title,
    String? color,
    String? imageUrl,
    String? fileUrl,
    String? createdDate,
    String? fileName,
    bool? favourite,
    String? reminder,
    int? reminderTimestamp,
    List<String>? tags,
    String? folderId,
  });

  /// Removes the note identified by [documentId] from the data source.
  Future<void> deleteNote({required String documentId});

  /// Returns all notes for [ownerUserId] as a one-shot fetch.
  Future<Iterable<CloudNote>> getNotes({required String ownerUserId});

  /// Returns a real-time [Stream] of favourite notes for [ownerUserId].
  Stream<Iterable<CloudNote>> allFavouriteNotes({
    required String ownerUserId,
    bool? favourite,
  });

  /// Returns a real-time [Stream] of notes filtered by [folderId].
  Stream<Iterable<CloudNote>> getNotesByFolder({
    required String ownerUserId,
    required String? folderId,
  });

  /// Returns a real-time [Stream] of notes filtered by [tag].
  Stream<Iterable<CloudNote>> getNotesByTag({
    required String ownerUserId,
    required String tag,
  });
}
