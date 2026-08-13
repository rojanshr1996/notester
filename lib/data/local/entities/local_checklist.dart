import 'package:objectbox/objectbox.dart';

@Entity()
class LocalChecklist {
  @Id()
  int obId = 0;

  @Index()
  String firebaseId;
  String ownerUserId;
  String ownerUid;
  String title;
  String createdDate;
  bool favourite;
  String itemsJson; // JSON encoded list of checklist items
  bool isSynced;
  int? reminderTimestamp;
  String? reminder;
  List<String> sharedWith;

  LocalChecklist({
    this.obId = 0,
    required this.firebaseId,
    required this.ownerUserId,
    this.ownerUid = '',
    required this.title,
    this.createdDate = '',
    this.favourite = false,
    this.itemsJson = '[]',
    this.isSynced = true,
    this.reminderTimestamp,
    this.reminder,
    this.sharedWith = const [],
  });
}
