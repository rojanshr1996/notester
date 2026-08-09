import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:notester/domain/repositories/note_repository.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';
import 'package:notester/data/local/objectbox_store.dart';
import 'package:notester/data/local/entities/local_note.dart';
import 'package:notester/objectbox.g.dart';

/// Concrete implementation of [NoteRepository] backed by ObjectBox local store
/// and [FirebaseCloudStorage] remote source.
class NoteRepositoryImpl implements NoteRepository {
  final FirebaseCloudStorage cloudStorage;
  final ObjectBoxStore localStore;

  NoteRepositoryImpl({required this.cloudStorage, required this.localStore});

  CloudNote _mapLocalToCloud(LocalNote local) {
    return CloudNote(
      documentId: local.firebaseId,
      ownerUserId: local.ownerUserId,
      text: local.text,
      title: local.title,
      color: _parseColor(local.color),
      imageUrl: local.imageUrl.isEmpty ? null : local.imageUrl,
      fileUrl: local.fileUrl.isEmpty ? null : local.fileUrl,
      createdDate: local.createdDate.isEmpty ? null : local.createdDate,
      fileName: local.fileName.isEmpty ? null : local.fileName,
      favourite: local.favourite,
      reminder: local.reminder.isEmpty ? null : local.reminder,
      reminderTimestamp: local.reminderTimestamp,
      tags: local.tags,
      folderId: local.folderId,
    );
  }

  Color? _parseColor(String colorInt) =>
      colorInt.isEmpty ? const Color(0xFFFFFFFF) : Color(int.parse(colorInt));

  @override
  Stream<Iterable<CloudNote>> getAllNotes({required String ownerUserId}) {
    _syncNotes(ownerUserId);
    return localStore.noteBox
        .query(LocalNote_.ownerUserId.equals(ownerUserId))
        .watch(triggerImmediately: true)
        .map((query) {
      final list = query.find().map(_mapLocalToCloud).toList();
      _sortNotes(list);
      return list;
    });
  }

  @override
  Stream<Iterable<CloudNote>> allFavouriteNotes({
    required String ownerUserId,
    bool? favourite,
  }) {
    final isFav = favourite ?? true;
    return localStore.noteBox
        .query(LocalNote_.ownerUserId
            .equals(ownerUserId)
            .and(LocalNote_.favourite.equals(isFav)))
        .watch(triggerImmediately: true)
        .map((query) {
      final list = query.find().map(_mapLocalToCloud).toList();
      _sortNotes(list);
      return list;
    });
  }

  @override
  Stream<Iterable<CloudNote>> getNotesByFolder({
    required String ownerUserId,
    required String? folderId,
  }) {
    _syncNotes(ownerUserId);
    return localStore.noteBox
        .query(LocalNote_.ownerUserId.equals(ownerUserId))
        .watch(triggerImmediately: true)
        .map((query) {
      var list = query.find().map(_mapLocalToCloud).toList();
      if (folderId != null) {
        list = list.where((n) => n.folderId == folderId).toList();
      }
      _sortNotes(list);
      return list;
    });
  }

  @override
  Stream<Iterable<CloudNote>> getNotesByTag({
    required String ownerUserId,
    required String tag,
  }) {
    _syncNotes(ownerUserId);
    return localStore.noteBox
        .query(LocalNote_.ownerUserId.equals(ownerUserId))
        .watch(triggerImmediately: true)
        .map((query) {
      final list = query
          .find()
          .map(_mapLocalToCloud)
          .where((n) => n.tags.contains(tag))
          .toList();
      _sortNotes(list);
      return list;
    });
  }

  void _sortNotes(List<CloudNote> list) {
    list.sort((a, b) {
      if (a.favourite == true && b.favourite != true) return -1;
      if (a.favourite != true && b.favourite == true) return 1;
      if (a.createdDate != null &&
          a.createdDate!.isNotEmpty &&
          b.createdDate != null &&
          b.createdDate!.isNotEmpty) {
        try {
          return DateTime.parse(b.createdDate!)
              .compareTo(DateTime.parse(a.createdDate!));
        } catch (e) {
          log('Date parse error in note sorting: $e');
        }
      }
      return 0;
    });
  }

  Future<void> _syncNotes(String ownerUserId) async {
    try {
      final cloudNotes = await cloudStorage.getNotes(ownerUserId: ownerUserId);
      for (var cloud in cloudNotes) {
        _saveCloudNoteToLocal(cloud);
      }
    } catch (e) {
      log('Sync notes failed (offline or network error): $e');
    }
  }

  void _saveCloudNoteToLocal(CloudNote cloud) {
    final existing = localStore.noteBox
        .query(LocalNote_.firebaseId.equals(cloud.documentId))
        .build()
        .findFirst();

    final local = existing ??
        LocalNote(
          firebaseId: cloud.documentId,
          ownerUserId: cloud.ownerUserId,
          title: cloud.title,
          text: cloud.text,
        );

    local.title = cloud.title;
    local.text = cloud.text;
    local.color = cloud.color?.toARGB32().toString() ?? '';
    local.imageUrl = cloud.imageUrl ?? '';
    local.fileUrl = cloud.fileUrl ?? '';
    local.createdDate = cloud.createdDate ?? '';
    local.fileName = cloud.fileName ?? '';
    local.favourite = cloud.favourite ?? false;
    local.reminder = cloud.reminder ?? '';
    local.reminderTimestamp = cloud.reminderTimestamp;
    local.tags = cloud.tags;
    local.folderId = cloud.folderId;
    local.isSynced = true;

    localStore.noteBox.put(local);
  }

  @override
  Future<CloudNote> createNote({required String ownerUserId}) async {
    try {
      final cloudNote =
          await cloudStorage.createNewNote(ownerUserId: ownerUserId);
      _saveCloudNoteToLocal(cloudNote);
      return cloudNote;
    } catch (e) {
      log('Cloud createNote failed/offline, fallback to local: $e');
      final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final local = LocalNote(
        firebaseId: tempId,
        ownerUserId: ownerUserId,
        title: '',
        text: '',
        createdDate: DateTime.now().toIso8601String(),
        isSynced: false,
      );
      localStore.noteBox.put(local);
      return _mapLocalToCloud(local);
    }
  }

  @override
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
  }) async {
    final local = localStore.noteBox
        .query(LocalNote_.firebaseId.equals(documentId))
        .build()
        .findFirst();

    if (local != null) {
      local.text = text;
      local.title = title;
      if (color != null) local.color = color;
      if (imageUrl != null) local.imageUrl = imageUrl;
      if (fileUrl != null) local.fileUrl = fileUrl;
      if (createdDate != null) local.createdDate = createdDate;
      if (fileName != null) local.fileName = fileName;
      if (favourite != null) local.favourite = favourite;
      if (reminder != null) local.reminder = reminder;
      local.reminderTimestamp = reminderTimestamp;
      if (tags != null) local.tags = tags;
      if (folderId != null) local.folderId = folderId;
      local.isSynced = false;
      localStore.noteBox.put(local);
    }

    cloudStorage
        .updateNote(
      documentId: documentId,
      text: text,
      title: title,
      color: color ?? '',
      imageUrl: imageUrl ?? '',
      fileUrl: fileUrl ?? '',
      createdDate: createdDate ?? '',
      fileName: fileName ?? '',
      favourite: favourite ?? false,
      reminder: reminder ?? '',
      reminderTimestamp: reminderTimestamp,
      tags: tags,
      folderId: folderId,
    )
        .then((_) {
      // Re-fetch latest local entity before updating sync state to avoid race conditions
      final latestLocal = localStore.noteBox
          .query(LocalNote_.firebaseId.equals(documentId))
          .build()
          .findFirst();
      if (latestLocal != null) {
        latestLocal.isSynced = true;
        localStore.noteBox.put(latestLocal);
      }
    }).catchError((e) {
      log('Cloud updateNote error (will sync later): $e');
    });
  }

  @override
  Future<void> deleteNote({required String documentId}) async {
    final local = localStore.noteBox
        .query(LocalNote_.firebaseId.equals(documentId))
        .build()
        .findFirst();
    if (local != null) {
      localStore.noteBox.remove(local.obId);
    }
    cloudStorage.deleteNote(documentId: documentId).catchError((e) {
      log('Cloud deleteNote error: $e');
    });
  }

  @override
  Future<Iterable<CloudNote>> getNotes({required String ownerUserId}) async {
    final notes = localStore.noteBox
        .query(LocalNote_.ownerUserId.equals(ownerUserId))
        .build()
        .find();
    return notes.map(_mapLocalToCloud).toList();
  }
}
