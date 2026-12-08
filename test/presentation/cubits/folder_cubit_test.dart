import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/presentation/cubits/folder/folder_cubit.dart';
import 'package:notester/presentation/cubits/folder/folder_state.dart';

class FakeFolderRepository implements FolderRepository {
  final StreamController<List<LocalFolder>> _controller =
      StreamController<List<LocalFolder>>.broadcast();
  final List<LocalFolder> _folders = [];

  @override
  Stream<List<LocalFolder>> getFolders({required String ownerUserId}) {
    Future.microtask(() => _controller.add(List.from(_folders)));
    return _controller.stream;
  }

  @override
  Future<LocalFolder> createFolder({
    required String ownerUserId,
    required String name,
    String color = '',
  }) async {
    final folder = LocalFolder(
      obId: _folders.length + 1,
      firebaseId: 'folder_${_folders.length + 1}',
      ownerUserId: ownerUserId,
      name: name,
      color: color,
    );
    _folders.add(folder);
    _controller.add(List.from(_folders));
    return folder;
  }

  @override
  Future<void> updateFolder({
    required String firebaseId,
    required String name,
    String? color,
  }) async {
    final index = _folders.indexWhere((f) => f.firebaseId == firebaseId);
    if (index != -1) {
      _folders[index].name = name;
      if (color != null) _folders[index].color = color;
      _controller.add(List.from(_folders));
    }
  }

  @override
  Future<void> deleteFolder({required String firebaseId}) async {
    _folders.removeWhere((f) => f.firebaseId == firebaseId);
    _controller.add(List.from(_folders));
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FolderCubit', () {
    late FolderCubit cubit;
    late FakeFolderRepository repository;

    setUp(() {
      repository = FakeFolderRepository();
      cubit = FolderCubit(folderRepository: repository);
    });

    tearDown(() {
      cubit.close();
      repository.dispose();
    });

    test('initial state is default FolderState', () {
      expect(cubit.state, equals(const FolderState()));
    });

    test('loadFolders emits folders list', () async {
      await repository.createFolder(ownerUserId: 'user1', name: 'Work');
      cubit.loadFolders('user1');
      await Future.delayed(Duration.zero);

      expect(cubit.state.folders.isNotEmpty, isTrue);
      expect(cubit.state.folders.first.name, equals('Work'));
    });

    test('selectFolder updates selectedFolder state', () {
      final folder = LocalFolder(
          firebaseId: 'f1', ownerUserId: 'user1', name: 'Personal');
      cubit.selectFolder(folder);
      expect(cubit.state.selectedFolder, equals(folder));

      cubit.selectFolder(null);
      expect(cubit.state.selectedFolder, isNull);
    });

    test('createFolder adds new folder via repository', () async {
      cubit.loadFolders('user1');
      await Future.delayed(Duration.zero);

      await cubit.createFolder(ownerUserId: 'user1', name: 'Ideas');
      await Future.delayed(Duration.zero);

      expect(cubit.state.folders.any((f) => f.name == 'Ideas'), isTrue);
    });

    test('deleteFolder removes folder and clears selection if selected', () async {
      final folder = await repository.createFolder(
          ownerUserId: 'user1', name: 'Temp');
      cubit.loadFolders('user1');
      await Future.delayed(Duration.zero);
      cubit.selectFolder(folder);
      expect(cubit.state.selectedFolder, equals(folder));

      await cubit.deleteFolder(folder.firebaseId);
      await Future.delayed(Duration.zero);

      expect(cubit.state.selectedFolder, isNull);
    });
  });
}
