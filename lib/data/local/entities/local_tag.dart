import 'package:objectbox/objectbox.dart';

@Entity()
class LocalTag {
  @Id()
  int obId = 0;

  @Index()
  String firebaseId;

  String ownerUserId;
  String name;
  String color;
  bool isSynced;

  LocalTag({
    this.obId = 0,
    this.firebaseId = '',
    required this.ownerUserId,
    required this.name,
    this.color = '',
    this.isSynced = true,
  });
}
