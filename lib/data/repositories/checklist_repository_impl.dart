import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:notester/core/service_locator.dart';
import 'package:notester/data/local/entities/local_checklist.dart';
import 'package:notester/data/local/objectbox_store.dart';
import 'package:notester/data/services/notification_service.dart';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/objectbox.g.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';

/// Concrete implementation of [ChecklistRepository] backed by ObjectBox local store
/// and [FirebaseCloudStorage] remote source.
class ChecklistRepositoryImpl implements ChecklistRepository {
  final FirebaseCloudStorage cloudStorage;
  final ObjectBoxStore localStore;
  final NotificationService _notificationService;

  final Map<String, StreamSubscription<Iterable<CloudChecklist>>>
      _activeSyncSubscriptions = {};

  ChecklistRepositoryImpl({
    required this.cloudStorage,
    required this.localStore,
    NotificationService? notificationService,
  }) : _notificationService =
            notificationService ?? getIt<NotificationService>();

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
      ownerUid: local.ownerUid.isEmpty ? local.ownerUserId : local.ownerUid,
      title: local.title,
      items: parsedJson
          .map((e) => ChecklistItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      createdDate: local.createdDate.isEmpty ? null : local.createdDate,
      favourite: local.favourite,
      reminder: local.reminder,
      reminderTimestamp: local.reminderTimestamp,
      sharedWith: local.sharedWith,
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

  bool _isRelevantForUser(
      LocalChecklist c, String ownerUserId, String? userEmail) {
    final isOwner = c.ownerUserId == ownerUserId || c.ownerUid == ownerUserId;
    final isShared = userEmail != null &&
        userEmail.isNotEmpty &&
        c.sharedWith.contains(userEmail);
    return isOwner || isShared;
  }

  @override
  Stream<Iterable<CloudChecklist>> allChecklists({
    required String ownerUserId,
    String? userEmail,
  }) {
    _syncChecklists(ownerUserId, userEmail);
    return localStore.checklistBox
        .query()
        .watch(triggerImmediately: true)
        .map((query) {
      final list = query
          .find()
          .where((c) => _isRelevantForUser(c, ownerUserId, userEmail))
          .map(_mapLocalToCloud)
          .toList();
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
        .query()
        .watch(triggerImmediately: true)
        .map((query) {
      final list = query
          .find()
          .where((c) =>
              (c.ownerUserId == ownerUserId || c.ownerUid == ownerUserId) &&
              c.favourite == isFav)
          .map(_mapLocalToCloud)
          .toList();
      _sortChecklists(list);
      return list;
    });
  }

  void _syncChecklists(String ownerUserId, String? userEmail) {
    final key = '$ownerUserId:${userEmail ?? ""}';
    if (_activeSyncSubscriptions.containsKey(key)) return;

    final subscription = cloudStorage
        .allChecklists(ownerUserId: ownerUserId, userEmail: userEmail)
        .listen(
      (cloudChecklists) {
        final cloudIds = cloudChecklists.map((c) => c.documentId).toSet();

        for (var cloud in cloudChecklists) {
          final existing = localStore.checklistBox
              .query(LocalChecklist_.firebaseId.equals(cloud.documentId))
              .build()
              .findFirst();

          final isSharedWithUser = userEmail != null &&
              userEmail.isNotEmpty &&
              cloud.sharedWith.contains(userEmail) &&
              cloud.ownerUserId != ownerUserId &&
              cloud.ownerUid != ownerUserId;

          if (existing == null && isSharedWithUser) {
            final notifId = cloud.documentId.hashCode.abs();
            final titleText =
                cloud.title.trim().isEmpty ? 'Checklist' : cloud.title.trim();
            _notificationService.showNotification(
              id: notifId,
              title: 'New Shared Checklist',
              body: 'A checklist "$titleText" has been shared with you.',
            );
          }

          _saveCloudChecklistToLocal(cloud);
        }

        final allLocal = localStore.checklistBox.getAll();
        for (var local in allLocal) {
          if (_isRelevantForUser(local, ownerUserId, userEmail) &&
              local.isSynced &&
              !cloudIds.contains(local.firebaseId)) {
            localStore.checklistBox.remove(local.obId);
          }
        }
      },
      onError: (e) {
        log('Sync checklists failed (offline or network error): $e');
      },
    );

    _activeSyncSubscriptions[key] = subscription;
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
          ownerUid: cloud.ownerUid,
          title: cloud.title,
        );

    local.ownerUserId = cloud.ownerUserId;
    local.ownerUid = cloud.ownerUid;
    local.title = cloud.title;
    local.itemsJson = jsonEncode(cloud.items.map((e) => e.toMap()).toList());
    local.createdDate = cloud.createdDate ?? '';
    local.favourite = cloud.favourite ?? false;
    local.reminder = cloud.reminder;
    local.reminderTimestamp = cloud.reminderTimestamp;
    local.sharedWith = cloud.sharedWith;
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
        ownerUid: ownerUserId,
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

  @override
  Future<void> shareChecklist(
      {required String checklistId, required String email}) async {
    await cloudStorage.shareChecklist(checklistId, email);
    final local = localStore.checklistBox
        .query(LocalChecklist_.firebaseId.equals(checklistId))
        .build()
        .findFirst();
    if (local != null) {
      if (!local.sharedWith.contains(email)) {
        local.sharedWith = [...local.sharedWith, email];
        localStore.checklistBox.put(local);
      }
    }
  }

  @override
  Future<void> unshareChecklist(
      {required String checklistId, required String email}) async {
    await cloudStorage.unshareChecklist(checklistId, email);
    final local = localStore.checklistBox
        .query(LocalChecklist_.firebaseId.equals(checklistId))
        .build()
        .findFirst();
    if (local != null) {
      if (local.sharedWith.contains(email)) {
        local.sharedWith = local.sharedWith.where((e) => e != email).toList();
        localStore.checklistBox.put(local);
      }
    }
  }

  @override
  Stream<Iterable<CloudChecklist>> getSharedChecklists(
      {required String userEmail}) {
    return cloudStorage.getSharedChecklists(userEmail);
  }

  @override
  Stream<CloudChecklist?> streamChecklist({required String checklistId}) {
    return cloudStorage.streamChecklist(checklistId).map((cloud) {
      if (cloud != null) {
        _saveCloudChecklistToLocal(cloud);
      }
      return cloud;
    });
  }
}
