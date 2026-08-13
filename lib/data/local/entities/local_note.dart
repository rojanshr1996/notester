import 'package:objectbox/objectbox.dart';

@Entity()
class LocalNote {
  @Id()
  int obId = 0;

  @Index()
  String firebaseId;
  String ownerUserId;
  String title;
  String text;
  String color;
  String imageUrl;
  String fileUrl;
  String createdDate;
  String fileName;
  bool favourite;
  String reminder;
  bool isSynced;
  List<String> tags;
  String? folderId;
  int? reminderTimestamp;

  LocalNote({
    this.obId = 0,
    required this.firebaseId,
    required this.ownerUserId,
    required this.title,
    required this.text,
    this.color = '',
    this.imageUrl = '',
    this.fileUrl = '',
    this.createdDate = '',
    this.fileName = '',
    this.favourite = false,
    this.reminder = '',
    this.isSynced = true,
    this.tags = const [],
    this.folderId,
    this.reminderTimestamp,
  });
}
