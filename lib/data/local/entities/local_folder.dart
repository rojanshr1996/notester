import 'package:objectbox/objectbox.dart';

@Entity()
class LocalFolder {
  @Id()
  int obId = 0;

  @Index()
  String firebaseId;

  String ownerUserId;
  String name;
  String color;
  String createdAt;
  bool isSynced;

  LocalFolder({
    this.obId = 0,
    required this.firebaseId,
    required this.ownerUserId,
    required this.name,
    this.color = '',
    this.createdAt = '',
    this.isSynced = true,
  });
}
