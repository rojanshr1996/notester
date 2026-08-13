import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/presentation/cubits/sharing/sharing_cubit.dart';
import 'package:notester/presentation/cubits/sharing/sharing_state.dart';
import 'package:notester/services/cloud/cloud_checklist.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';

class FakeFirebaseCloudStorage implements FirebaseCloudStorage {
  final Map<String, CloudChecklist> _checklists = {};
  final StreamController<CloudChecklist?> _singleChecklistController =
      StreamController<CloudChecklist?>.broadcast();
  final StreamController<Iterable<CloudChecklist>> _sharedChecklistsController =
      StreamController<Iterable<CloudChecklist>>.broadcast();

  bool shouldThrowError = false;

  void setMockChecklist(CloudChecklist checklist) {
    _checklists[checklist.documentId] = checklist;
  }

  void emitMockChecklist(CloudChecklist? checklist) {
    _singleChecklistController.add(checklist);
  }

  void emitMockSharedChecklists(List<CloudChecklist> checklists) {
    _sharedChecklistsController.add(checklists);
  }

  @override
  Stream<CloudChecklist?> streamChecklist(String checklistId) {
    if (shouldThrowError) {
      return Stream.error(Exception('Firestore stream error'));
    }
    Future.microtask(() {
      _singleChecklistController.add(_checklists[checklistId]);
    });
    return _singleChecklistController.stream;
  }

  @override
  Stream<Iterable<CloudChecklist>> getSharedChecklists(String userEmail) {
    if (shouldThrowError) {
      return Stream.error(Exception('Firestore getSharedChecklists error'));
    }
    Future.microtask(() {
      final shared = _checklists.values
          .where((c) => c.sharedWith.contains(userEmail))
          .toList();
      _sharedChecklistsController.add(shared);
    });
    return _sharedChecklistsController.stream;
  }

  @override
  Future<void> shareChecklist(String checklistId, String email) async {
    if (shouldThrowError) {
      throw Exception('Failed to share checklist');
    }
    final existing = _checklists[checklistId];
    if (existing != null) {
      final updatedSharedWith = List<String>.from(existing.sharedWith);
      if (!updatedSharedWith.contains(email)) {
        updatedSharedWith.add(email);
      }
      final updated = CloudChecklist(
        documentId: existing.documentId,
        ownerUserId: existing.ownerUserId,
        ownerUid: existing.ownerUid,
        title: existing.title,
        items: existing.items,
        createdDate: existing.createdDate,
        favourite: existing.favourite,
        reminder: existing.reminder,
        reminderTimestamp: existing.reminderTimestamp,
        sharedWith: updatedSharedWith,
      );
      _checklists[checklistId] = updated;
      _singleChecklistController.add(updated);
    }
  }

  @override
  Future<void> unshareChecklist(String checklistId, String email) async {
    if (shouldThrowError) {
      throw Exception('Failed to unshare checklist');
    }
    final existing = _checklists[checklistId];
    if (existing != null) {
      final updatedSharedWith =
          existing.sharedWith.where((e) => e != email).toList();
      final updated = CloudChecklist(
        documentId: existing.documentId,
        ownerUserId: existing.ownerUserId,
        ownerUid: existing.ownerUid,
        title: existing.title,
        items: existing.items,
        createdDate: existing.createdDate,
        favourite: existing.favourite,
        reminder: existing.reminder,
        reminderTimestamp: existing.reminderTimestamp,
        sharedWith: updatedSharedWith,
      );
      _checklists[checklistId] = updated;
      _singleChecklistController.add(updated);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  void dispose() {
    _singleChecklistController.close();
    _sharedChecklistsController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharingCubit', () {
    late SharingCubit cubit;
    late FakeFirebaseCloudStorage fakeStorage;
    late CloudChecklist sampleChecklist;

    setUp(() {
      fakeStorage = FakeFirebaseCloudStorage();
      cubit = SharingCubit(cloudStorage: fakeStorage);
      sampleChecklist = const CloudChecklist(
        documentId: 'chk_100',
        ownerUserId: 'user_owner',
        title: 'Project Tasks',
        items: [],
        sharedWith: ['user2@example.com'],
      );
      fakeStorage.setMockChecklist(sampleChecklist);
    });

    tearDown(() {
      cubit.close();
      fakeStorage.dispose();
    });

    test('initial state is default SharingState', () {
      expect(cubit.state, equals(const SharingState()));
    });

    test('setChecklist updates activeChecklist and collaborators', () {
      cubit.setChecklist(sampleChecklist);
      expect(cubit.state.activeChecklist, equals(sampleChecklist));
      expect(cubit.state.collaborators, equals(['user2@example.com']));
    });

    test('subscribeToLiveChecklist updates state on snapshot stream events', () async {
      cubit.subscribeToLiveChecklist('chk_100');
      await Future.delayed(Duration.zero);

      expect(cubit.state.activeChecklist?.title, equals('Project Tasks'));
      expect(cubit.state.collaborators, equals(['user2@example.com']));

      final updatedChecklist = const CloudChecklist(
        documentId: 'chk_100',
        ownerUserId: 'user_owner',
        title: 'Updated Project Tasks',
        items: [],
        sharedWith: ['user2@example.com', 'user3@example.com'],
      );
      fakeStorage.emitMockChecklist(updatedChecklist);
      await Future.delayed(Duration.zero);

      expect(cubit.state.activeChecklist?.title, equals('Updated Project Tasks'));
      expect(cubit.state.collaborators, equals(['user2@example.com', 'user3@example.com']));
    });

    test('loadSharedChecklists emits shared checklists for given email', () async {
      cubit.loadSharedChecklists('user2@example.com');
      await Future.delayed(Duration.zero);

      expect(cubit.state.sharedChecklists.length, equals(1));
      expect(cubit.state.sharedChecklists.first.documentId, equals('chk_100'));
    });

    test('shareChecklist rejects empty or invalid email', () async {
      await cubit.shareChecklist('chk_100', '');
      expect(cubit.state.errorMessage, equals('Please enter a valid email address'));

      await cubit.shareChecklist('chk_100', 'invalidemail');
      expect(cubit.state.errorMessage, equals('Please enter a valid email address'));
    });

    test('shareChecklist rejects duplicate email', () async {
      cubit.setChecklist(sampleChecklist);
      await cubit.shareChecklist('chk_100', 'user2@example.com');
      expect(cubit.state.errorMessage, equals('Checklist is already shared with this email'));
    });

    test('shareChecklist adds email and emits success message', () async {
      cubit.setChecklist(sampleChecklist);
      await cubit.shareChecklist('chk_100', 'user3@example.com');

      expect(cubit.state.collaborators, contains('user3@example.com'));
      expect(cubit.state.successMessage, contains('user3@example.com'));
      expect(cubit.state.errorMessage, isNull);
    });

    test('unshareChecklist removes email and emits success message', () async {
      cubit.setChecklist(sampleChecklist);
      await cubit.unshareChecklist('chk_100', 'user2@example.com');

      expect(cubit.state.collaborators, isNot(contains('user2@example.com')));
      expect(cubit.state.successMessage, contains('Removed user2@example.com'));
      expect(cubit.state.errorMessage, isNull);
    });

    test('clearMessages resets error and success messages', () async {
      cubit.setChecklist(sampleChecklist);
      await cubit.shareChecklist('chk_100', 'invalid');
      expect(cubit.state.errorMessage, isNotNull);

      cubit.clearMessages();
      expect(cubit.state.errorMessage, isNull);
      expect(cubit.state.successMessage, isNull);
    });

    test('shareChecklist and unshareChecklist delegate to ChecklistRepository when provided', () async {
      final fakeRepo = FakeChecklistRepository();
      final repoCubit = SharingCubit(cloudStorage: fakeStorage, checklistRepository: fakeRepo);
      repoCubit.setChecklist(sampleChecklist);

      await repoCubit.shareChecklist('chk_100', 'newcollaborator@example.com');
      expect(fakeRepo.sharedEmails, contains('newcollaborator@example.com'));

      await repoCubit.unshareChecklist('chk_100', 'newcollaborator@example.com');
      expect(fakeRepo.sharedEmails, isNot(contains('newcollaborator@example.com')));
      repoCubit.close();
    });
  });
}

class FakeChecklistRepository implements ChecklistRepository {
  final List<String> sharedEmails = [];

  @override
  Future<void> shareChecklist({required String checklistId, required String email}) async {
    if (!sharedEmails.contains(email)) sharedEmails.add(email);
  }

  @override
  Future<void> unshareChecklist({required String checklistId, required String email}) async {
    sharedEmails.remove(email);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
