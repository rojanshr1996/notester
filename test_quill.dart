import 'package:flutter_quill/flutter_quill.dart' as quill;

void main() {
  quill.QuillSimpleToolbar(
    controller: quill.QuillController.basic(),
    config: const quill.QuillSimpleToolbarConfig(),
  );
}
