import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:notester/presentation/cubits/note_editor/note_editor_cubit.dart';
import 'package:notester/presentation/cubits/note_editor/note_editor_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NoteEditorCubit', () {
    late NoteEditorCubit cubit;

    setUp(() {
      cubit = NoteEditorCubit();
    });

    tearDown(() {
      cubit.close();
    });

    test('initial state shares single QuillController instance with state', () {
      expect(cubit.state.status, equals(NoteEditorStatus.loaded));
      expect(cubit.isEmpty, isTrue);
      expect(cubit.getPlainText(), isEmpty);
      expect(identical(cubit.controller, cubit.state.controller), isTrue);
    });

    test('loadContent loads Delta JSON content correctly', () {
      const deltaJson = '[{"insert":"Hello Rich Text\\n"}]';
      cubit.loadContent(deltaJson);

      expect(cubit.getPlainText(), equals('Hello Rich Text'));
      expect(cubit.isEmpty, isFalse);
    });

    test('loadContent handles plain text fallback gracefully', () {
      const plainText = 'Plain text fallback content';
      cubit.loadContent(plainText);

      expect(cubit.getPlainText(), equals(plainText));
      expect(cubit.isEmpty, isFalse);
    });

    test('toggleBold formats active selection', () {
      cubit.loadContent('[{"insert":"Test string\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        quill.ChangeSource.local,
      );

      cubit.toggleBold();
      expect(cubit.state.isBold, isTrue);

      cubit.toggleBold();
      expect(cubit.state.isBold, isFalse);
    });

    test('toggleItalic formats active selection', () {
      cubit.loadContent('[{"insert":"Test string\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        quill.ChangeSource.local,
      );

      cubit.toggleItalic();
      expect(cubit.state.isItalic, isTrue);
    });

    test('toggleUnderline formats active selection', () {
      cubit.loadContent('[{"insert":"Test string\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        quill.ChangeSource.local,
      );

      cubit.toggleUnderline();
      expect(cubit.state.isUnderline, isTrue);
    });

    test('toggleStrikethrough formats active selection', () {
      cubit.loadContent('[{"insert":"Test string\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        quill.ChangeSource.local,
      );

      cubit.toggleStrikethrough();
      expect(cubit.state.isStrikethrough, isTrue);
    });

    test('toggleListBullets formats active selection', () {
      cubit.loadContent('[{"insert":"List item\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        quill.ChangeSource.local,
      );

      cubit.toggleListBullets();
      expect(cubit.state.isListBullets, isTrue);

      cubit.toggleListBullets();
      expect(cubit.state.isListBullets, isFalse);
    });

    test('toggleListNumbers formats active selection', () {
      cubit.loadContent('[{"insert":"List item\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        quill.ChangeSource.local,
      );

      cubit.toggleListNumbers();
      expect(cubit.state.isListNumbers, isTrue);

      cubit.toggleListNumbers();
      expect(cubit.state.isListNumbers, isFalse);
    });

    test('toggleListCheck formats active selection', () {
      cubit.loadContent('[{"insert":"List item\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        quill.ChangeSource.local,
      );

      cubit.toggleListCheck();
      expect(cubit.state.isListCheck, isTrue);

      cubit.toggleListCheck();
      expect(cubit.state.isListCheck, isFalse);
    });

    test('toggleHeader formats active selection for given level', () {
      cubit.loadContent('[{"insert":"Header text\\n"}]');
      cubit.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 6),
        quill.ChangeSource.local,
      );

      cubit.toggleHeader(1);
      expect(cubit.state.isHeader, isTrue);

      cubit.toggleHeader(1);
      expect(cubit.state.isHeader, isFalse);
    });

    test('onContentChanged debounces save callback invocation', () async {
      bool saveCalled = false;

      cubit.onContentChanged(
        () async {
          saveCalled = true;
        },
        debounceDuration: const Duration(milliseconds: 100),
      );

      expect(saveCalled, isFalse);
      await Future.delayed(const Duration(milliseconds: 150));
      expect(saveCalled, isTrue);
      expect(cubit.state.status, equals(NoteEditorStatus.saved));
    });

    test('saveImmediately executes save callback instantly', () async {
      bool saveCalled = false;

      await cubit.saveImmediately(() async {
        saveCalled = true;
      });

      expect(saveCalled, isTrue);
      expect(cubit.state.status, equals(NoteEditorStatus.saved));
    });

    test('getDeltaJson returns valid JSON string', () {
      cubit.loadContent('[{"insert":"Hello\\n"}]');
      final deltaStr = cubit.getDeltaJson();
      expect(deltaStr, contains('insert'));
      expect(deltaStr, contains('Hello'));
    });
  });
}
