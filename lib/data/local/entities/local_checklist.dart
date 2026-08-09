import 'package:objectbox/objectbox.dart';

@Entity()
class LocalChecklist {
  @Id()
  int obId = 0;

  @Index()
  String firebaseId;
  String ownerUserId;
  String title;
  String createdDate;
  bool favourite;
  String itemsJson; // JSON encoded list of checklist items
  bool isSynced;
  int? reminderTimestamp;
  String? reminder;

  LocalChecklist({
    this.obId = 0,
    required this.firebaseId,
    required this.ownerUserId,
    required this.title,
    this.createdDate = '',
    this.favourite = false,
    this.itemsJson = '[]',
    this.isSynced = true,
    this.reminderTimestamp,
    this.reminder,
  });
}
