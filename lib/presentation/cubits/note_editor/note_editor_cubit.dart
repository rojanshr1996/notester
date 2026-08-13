import 'dart:async';
import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'note_editor_state.dart';

/// Cubit responsible for managing the Quill rich text note editor state,
/// active text formatting toggles, and debouncing auto-saves.
class NoteEditorCubit extends Cubit<NoteEditorState> {
  final quill.QuillController _controller;
  final bool _ownsController;
  Timer? _debounceTimer;

  quill.QuillController get controller => _controller;

  NoteEditorCubit({
    quill.QuillController? controller,
    String? initialContent,
  }) : this._(
          controller: controller ?? quill.QuillController.basic(),
          ownsController: controller == null,
          initialContent: initialContent,
        );

  NoteEditorCubit._({
    required quill.QuillController controller,
    required bool ownsController,
    String? initialContent,
  })  : _controller = controller,
        _ownsController = ownsController,
        super(NoteEditorState(controller: controller)) {
    if (initialContent != null && initialContent.isNotEmpty) {
      loadContent(initialContent);
    }
    _controller.addListener(_onControllerChanged);
    _updateStyleAndContentState(status: NoteEditorStatus.loaded);
  }

  /// Loads initial content into the Quill document.
  /// Handles both Quill Delta JSON strings and plain text fallback.
  void loadContent(String content) {
    if (content.isEmpty) return;
    try {
      final decoded = jsonDecode(content);
      _controller.document = quill.Document.fromJson(decoded);
    } catch (_) {
      _controller.document = quill.Document()..insert(0, content);
    }
    _updateStyleAndContentState(status: NoteEditorStatus.loaded);
  }

  /// Listener triggered whenever selection or document changes in QuillController.
  void _onControllerChanged() {
    _updateStyleAndContentState();
  }

  /// Updates active formatting flags and content representations in state.
  void _updateStyleAndContentState({NoteEditorStatus? status}) {
    final style = _controller.getSelectionStyle();
    final deltaJson = jsonEncode(_controller.document.toDelta().toJson());
    final plainText = _controller.document.toPlainText().trim();

    final isBold = style.containsKey(quill.Attribute.bold.key);
    final isItalic = style.containsKey(quill.Attribute.italic.key);
    final isUnderline = style.containsKey(quill.Attribute.underline.key);
    final isStrikethrough =
        style.containsKey(quill.Attribute.strikeThrough.key);
    final isListBullets = style.containsKey(quill.Attribute.ul.key);
    final isListNumbers = style.containsKey(quill.Attribute.ol.key);
    final isListCheck = style.containsKey(quill.Attribute.unchecked.key) ||
        style.containsKey(quill.Attribute.checked.key);
    final isHeader = style.containsKey(quill.Attribute.header.key);

    emit(state.copyWith(
      status: status ?? state.status,
      isBold: isBold,
      isItalic: isItalic,
      isUnderline: isUnderline,
      isStrikethrough: isStrikethrough,
      isListBullets: isListBullets,
      isListNumbers: isListNumbers,
      isListCheck: isListCheck,
      isHeader: isHeader,
      contentDeltaJson: deltaJson,
      plainText: plainText,
    ));
  }

  /// Trigger debounced auto-save.
  void onContentChanged(
    Future<void> Function() saveCallback, {
    Duration debounceDuration = const Duration(milliseconds: 750),
  }) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDuration, () async {
      try {
        emit(state.copyWith(status: NoteEditorStatus.saving));
        await saveCallback();
        emit(state.copyWith(status: NoteEditorStatus.saved));
      } catch (e) {
        emit(state.copyWith(
          status: NoteEditorStatus.error,
          errorMessage: e.toString(),
        ));
      }
    });
  }

  /// Immediately perform save, cancelling any pending debounced save.
  Future<void> saveImmediately(Future<void> Function() saveCallback) async {
    _debounceTimer?.cancel();
    try {
      emit(state.copyWith(status: NoteEditorStatus.saving));
      await saveCallback();
      emit(state.copyWith(status: NoteEditorStatus.saved));
    } catch (e) {
      emit(state.copyWith(
        status: NoteEditorStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  /// Toggles bold attribute on selection.
  void toggleBold() {
    _controller.formatSelection(
      state.isBold
          ? quill.Attribute.clone(quill.Attribute.bold, null)
          : quill.Attribute.bold,
    );
  }

  /// Toggles italic attribute on selection.
  void toggleItalic() {
    _controller.formatSelection(
      state.isItalic
          ? quill.Attribute.clone(quill.Attribute.italic, null)
          : quill.Attribute.italic,
    );
  }

  /// Toggles underline attribute on selection.
  void toggleUnderline() {
    _controller.formatSelection(
      state.isUnderline
          ? quill.Attribute.clone(quill.Attribute.underline, null)
          : quill.Attribute.underline,
    );
  }

  /// Toggles strikethrough attribute on selection.
  void toggleStrikethrough() {
    _controller.formatSelection(
      state.isStrikethrough
          ? quill.Attribute.clone(quill.Attribute.strikeThrough, null)
          : quill.Attribute.strikeThrough,
    );
  }

  /// Toggles bullet list formatting on selection.
  void toggleListBullets() {
    _controller.formatSelection(
      state.isListBullets
          ? quill.Attribute.clone(quill.Attribute.ul, null)
          : quill.Attribute.ul,
    );
  }

  /// Toggles numbered list formatting on selection.
  void toggleListNumbers() {
    _controller.formatSelection(
      state.isListNumbers
          ? quill.Attribute.clone(quill.Attribute.ol, null)
          : quill.Attribute.ol,
    );
  }

  /// Toggles check list formatting on selection.
  void toggleListCheck() {
    _controller.formatSelection(
      state.isListCheck
          ? quill.Attribute.clone(quill.Attribute.unchecked, null)
          : quill.Attribute.unchecked,
    );
  }

  /// Toggles header attribute on selection for the given level.
  /// If level <= 0 or current selection has this header level, header formatting is removed.
  void toggleHeader(int level) {
    final style = _controller.getSelectionStyle();
    final currentHeaderAttr = style.attributes[quill.Attribute.header.key];
    final isCurrentLevel = currentHeaderAttr?.value == level;

    if (level <= 0 || isCurrentLevel) {
      _controller.formatSelection(
        quill.Attribute.clone(quill.Attribute.header, null),
      );
    } else {
      quill.Attribute headerAttribute;
      switch (level) {
        case 1:
          headerAttribute = quill.Attribute.h1;
          break;
        case 2:
          headerAttribute = quill.Attribute.h2;
          break;
        case 3:
          headerAttribute = quill.Attribute.h3;
          break;
        default:
          headerAttribute =
              quill.Attribute.clone(quill.Attribute.header, level);
          break;
      }
      _controller.formatSelection(headerAttribute);
    }
  }

  /// Returns current Delta JSON string representation.
  String getDeltaJson() {
    return jsonEncode(_controller.document.toDelta().toJson());
  }

  /// Returns plain text representation of the document.
  String getPlainText() {
    return _controller.document.toPlainText().trim();
  }

  /// Checks if the document has no content.
  bool get isEmpty => _controller.document.isEmpty();

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    return super.close();
  }
}
