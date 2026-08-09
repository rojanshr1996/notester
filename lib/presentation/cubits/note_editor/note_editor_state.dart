import 'package:equatable/equatable.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

enum NoteEditorStatus {
  initial,
  loaded,
  saving,
  saved,
  error,
}

/// State object representing the state of the [NoteEditorCubit].
class NoteEditorState extends Equatable {
  final NoteEditorStatus status;
  final quill.QuillController controller;
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;
  final bool isListBullets;
  final bool isListNumbers;
  final bool isListCheck;
  final bool isHeader;
  final String contentDeltaJson;
  final String plainText;
  final String? errorMessage;

  const NoteEditorState({
    required this.controller,
    this.status = NoteEditorStatus.initial,
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.isListBullets = false,
    this.isListNumbers = false,
    this.isListCheck = false,
    this.isHeader = false,
    this.contentDeltaJson = '',
    this.plainText = '',
    this.errorMessage,
  });

  NoteEditorState copyWith({
    NoteEditorStatus? status,
    quill.QuillController? controller,
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
    bool? isListBullets,
    bool? isListNumbers,
    bool? isListCheck,
    bool? isHeader,
    String? contentDeltaJson,
    String? plainText,
    String? errorMessage,
  }) {
    return NoteEditorState(
      controller: controller ?? this.controller,
      status: status ?? this.status,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      isStrikethrough: isStrikethrough ?? this.isStrikethrough,
      isListBullets: isListBullets ?? this.isListBullets,
      isListNumbers: isListNumbers ?? this.isListNumbers,
      isListCheck: isListCheck ?? this.isListCheck,
      isHeader: isHeader ?? this.isHeader,
      contentDeltaJson: contentDeltaJson ?? this.contentDeltaJson,
      plainText: plainText ?? this.plainText,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        controller,
        isBold,
        isItalic,
        isUnderline,
        isStrikethrough,
        isListBullets,
        isListNumbers,
        isListCheck,
        isHeader,
        contentDeltaJson,
        plainText,
        errorMessage,
      ];
}
