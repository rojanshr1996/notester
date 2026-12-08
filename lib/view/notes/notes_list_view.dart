import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:notester/model/model.dart';
import 'package:notester/services/cloud/cloud_note.dart';
import 'package:notester/utils/constants.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';

typedef NoteCallback = void Function(CloudNote note);
typedef ImageCallback = void Function(String imageUrl);
typedef FileCallBack = void Function(Args args);

class NotesListView extends StatefulWidget {
  final Iterable<CloudNote> notes;
  final NoteCallback? onTap;
  final NoteCallback? onLongPress;
  final ImageCallback? onImageTap;
  final FileCallBack? onFileTap;
  const NotesListView(
      {super.key,
      required this.notes,
      this.onTap,
      this.onLongPress,
      this.onImageTap,
      this.onFileTap});

  @override
  State<NotesListView> createState() => _NotesListViewState();
}

class _NotesListViewState extends State<NotesListView> {
  bool _notSent = false;
  sharedPref() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    _notSent = sharedPreferences.getBool("notificationSent") ?? false;
    return _notSent;
  }

  @override
  void initState() {
    sharedPref();
    super.initState();
  }

  String _getPlainText(String text) {
    if (text.isEmpty) return "";
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) {
        final document = quill.Document.fromJson(decoded);
        return document.toPlainText().trim();
      }
      return text.trim();
    } catch (e) {
      return text.trim();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.all(15),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 200,
            childAspectRatio: 1 / 1.3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8),
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) {
            final note = widget.notes.elementAt(index);
            final hasImage = note.imageUrl != null && note.imageUrl!.isNotEmpty;
            final hasFile = note.fileUrl != null && note.fileUrl!.isNotEmpty;
            final createdDateStr = note.createdDate;
            final hasCreatedDate =
                createdDateStr != null && createdDateStr.isNotEmpty;

            final cardWidget = Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  side: BorderSide(
                      color: note.color ?? Colors.transparent, width: 4)),
              color: Theme.of(context).primaryColor,
              elevation: 4,
              shadowColor: Theme.of(context).colorScheme.shadow,
              child: InkWell(
                onTap: () {
                  widget.onTap?.call(note);
                },
                onLongPress: () {
                  widget.onLongPress?.call(note);
                },
                child: GridTile(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasCreatedDate)
                          Text(
                            DateFormat.yMMMd()
                                .format(DateTime.parse(createdDateStr)),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    fontWeight: medium,
                                    fontSize: 9,
                                    color: Theme.of(context).hintColor),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          note.title,
                          maxLines: 2,
                          softWrap: true,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Text(
                            _getPlainText(note.text),
                            maxLines: 3,
                            softWrap: true,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        Row(
                          children: [
                            if (hasImage)
                              InkWell(
                                onTap: () {
                                  widget.onImageTap?.call(note.imageUrl!);
                                },
                                child: Hero(
                                  tag: note.imageUrl!,
                                  child: Container(
                                    height: 34,
                                    width: 34,
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .scaffoldBackgroundColor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: CachedNetworkImage(
                                        imageUrl: note.imageUrl!,
                                        fit: BoxFit.cover,
                                        memCacheHeight: 50,
                                        errorWidget: (context, url, error) =>
                                            Icon(
                                          Icons.error,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surface,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (hasImage && hasFile) const SizedBox(width: 15),
                            if (hasFile)
                              InkWell(
                                onTap: () {
                                  widget.onFileTap?.call(Args(
                                      fileUrl: note.fileUrl!,
                                      fileName: note.fileName ?? ""));
                                },
                                child: Container(
                                  height: 34,
                                  width: 34,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .scaffoldBackgroundColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                      (note.fileName != null &&
                                              path.extension(note.fileName!) ==
                                                  ".pdf")
                                          ? Icons.picture_as_pdf
                                          : (note.fileName != null &&
                                                  path.extension(
                                                          note.fileName!) ==
                                                      ".pptx")
                                              ? Icons.present_to_all
                                              : Icons.file_copy,
                                      size: 20,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary),
                                ),
                              ),
                            const Spacer(),
                            if (note.reminder != null &&
                                note.reminder!.isNotEmpty) ...[
                              Icon(
                                Icons.alarm,
                                size: 16,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                            ],
                            if (note.favourite == true)
                              Icon(Icons.star,
                                  color:
                                      Theme.of(context).colorScheme.secondary),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              ),
            );

            return TweenAnimationBuilder<double>(
              key: ValueKey('note_anim_${note.documentId}_$index'),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 350 + (index % 8) * 60),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, (1.0 - value) * 24),
                  child: Transform.scale(
                    scale: 0.92 + (0.08 * value),
                    child: Opacity(
                      opacity: value.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                );
              },
              child: cardWidget,
            );
          },
          childCount: widget.notes.length,
        ),
      ),
    );
  }
}
