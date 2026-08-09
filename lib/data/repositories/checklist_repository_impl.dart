import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';
import 'package:notester/data/local/objectbox_store.dart';
import 'package:notester/data/local/entities/local_checklist.dart';
import 'package:notester/objectbox.g.dart';

/// Concrete implementation of [ChecklistRepository] backed by ObjectBox local store
/// and [FirebaseCloudStorage] remote source.
class ChecklistRepositoryImpl implements ChecklistRepository {
  final FirebaseCloudStorage cloudStorage;
  final ObjectBoxStore localStore;

  ChecklistRepositoryImpl(
      {required this.cloudStorage, required this.localStore});

  CloudChecklist _mapLocalToCloud(LocalChecklist local) {
    List<dynamic> parsedJson = [];
    try {
      parsedJson = jsonDecode(local.itemsJson);
    } catch (e) {
      log('JSON decode error in checklist items: $e');
    }

    return CloudChecklist(
      documentId: local.firebaseId,
      ownerUserId: local.ownerUserId,
      title: local.title,
      items: parsedJson
          .map((e) => ChecklistItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      createdDate: local.createdDate.isEmpty ? null : local.createdDate,
      favourite: local.favourite,
      reminder: local.reminder,
      reminderTimestamp: local.reminderTimestamp,
    );
  }

  void _sortChecklists(List<CloudChecklist> list) {
    list.sort((a, b) {
      final aFav = a.favourite ?? false;
      final bFav = b.favourite ?? false;
      if (aFav && !bFav) return -1;
      if (!aFav && bFav) return 1;

      if (a.createdDate != null &&
          a.createdDate!.isNotEmpty &&
          b.createdDate != null &&
          b.createdDate!.isNotEmpty) {
        try {
          return DateTime.parse(b.createdDate!)
              .compareTo(DateTime.parse(a.createdDate!));
        } catch (e) {
          log('Date parse error in checklist sorting: $e');
        }
      }
      return 0;
    });
  }

  @override
  Stream<Iterable<CloudChecklist>> allChecklists(
      {required String ownerUserId}) {
    _syncChecklists(ownerUserId);
    return localStore.checklistBox
        .query(LocalChecklist_.ownerUserId.equals(ownerUserId))
        .watch(triggerImmediately: true)
        .map((query) {
      final list = query.find().map(_mapLocalToCloud).toList();
      _sortChecklists(list);
      return list;
    });
  }

  @override
  Stream<Iterable<CloudChecklist>> allFavouriteChecklists({
    required String ownerUserId,
    bool? favourite,
  }) {
    final isFav = favourite ?? true;
    return localStore.checklistBox
        .query(LocalChecklist_.ownerUserId
            .equals(ownerUserId)
            .and(LocalChecklist_.favourite.equals(isFav)))
        .watch(triggerImmediately: true)
        .map((query) {
      final list = query.find().map(_mapLocalToCloud).toList();
      _sortChecklists(list);
      return list;
    });
  }

  Future<void> _syncChecklists(String ownerUserId) async {
    try {
      final stream = cloudStorage.allChecklists(ownerUserId: ownerUserId);
      final cloudChecklists = await stream.first;
      for (var cloud in cloudChecklists) {
        _saveCloudChecklistToLocal(cloud);
      }
    } catch (e) {
      log('Sync checklists failed (offline or network error): $e');
    }
  }

  void _saveCloudChecklistToLocal(CloudChecklist cloud) {
    final existing = localStore.checklistBox
        .query(LocalChecklist_.firebaseId.equals(cloud.documentId))
        .build()
        .findFirst();

    final local = existing ??
        LocalChecklist(
          firebaseId: cloud.documentId,
          ownerUserId: cloud.ownerUserId,
          title: cloud.title,
        );

    local.title = cloud.title;
    local.itemsJson = jsonEncode(cloud.items.map((e) => e.toMap()).toList());
    local.createdDate = cloud.createdDate ?? '';
    local.favourite = cloud.favourite ?? false;
    local.reminder = cloud.reminder;
    local.reminderTimestamp = cloud.reminderTimestamp;
    local.isSynced = true;

    localStore.checklistBox.put(local);
  }

  @override
  Future<CloudChecklist> createNewChecklist(
      {required String ownerUserId}) async {
    try {
      final cloudChecklist =
          await cloudStorage.createNewChecklist(ownerUserId: ownerUserId);
      _saveCloudChecklistToLocal(cloudChecklist);
      return cloudChecklist;
    } catch (e) {
      log('Cloud createNewChecklist failed/offline, fallback to local: $e');
      final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final local = LocalChecklist(
        firebaseId: tempId,
        ownerUserId: ownerUserId,
        title: '',
        createdDate: DateTime.now().toIso8601String(),
        isSynced: false,
      );
      localStore.checklistBox.put(local);
      return _mapLocalToCloud(local);
    }
  }

  @override
  Future<void> updateChecklist({
    required String documentId,
    required String title,
    required List<ChecklistItem> items,
    String? createdDate,
    bool? favourite,
    String? reminder,
    int? reminderTimestamp,
  }) async {
    final local = localStore.checklistBox
        .query(LocalChecklist_.firebaseId.equals(documentId))
        .build()
        .findFirst();

    if (local != null) {
      local.title = title;
      local.itemsJson = jsonEncode(items.map((e) => e.toMap()).toList());
      if (createdDate != null) local.createdDate = createdDate;
      if (favourite != null) local.favourite = favourite;
      if (reminder != null) local.reminder = reminder;
      local.reminderTimestamp = reminderTimestamp;
      local.isSynced = false;
      localStore.checklistBox.put(local);
    }

    cloudStorage
        .updateChecklist(
      documentId: documentId,
      title: title,
      items: items,
      createdDate: createdDate ?? '',
      favourite: favourite ?? false,
      reminder: reminder ?? '',
      reminderTimestamp: reminderTimestamp,
    )
        .then((_) {
      // Re-fetch latest local entity before updating sync state to avoid race conditions
      final latestLocal = localStore.checklistBox
          .query(LocalChecklist_.firebaseId.equals(documentId))
          .build()
          .findFirst();
      if (latestLocal != null) {
        latestLocal.isSynced = true;
        localStore.checklistBox.put(latestLocal);
      }
    }).catchError((e) {
      log('Cloud updateChecklist error (will sync later): $e');
    });
  }

  @override
  Future<void> deleteChecklist({required String documentId}) async {
    final local = localStore.checklistBox
        .query(LocalChecklist_.firebaseId.equals(documentId))
        .build()
        .findFirst();
    if (local != null) {
      localStore.checklistBox.remove(local.obId);
    }
    cloudStorage.deleteChecklist(documentId: documentId).catchError((e) {
      log('Cloud deleteChecklist error: $e');
    });
  }
}
