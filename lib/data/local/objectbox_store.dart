import 'package:notester/data/local/entities/local_checklist.dart';
import 'package:notester/data/local/entities/local_folder.dart';
import 'package:notester/data/local/entities/local_note.dart';
import 'package:notester/data/local/entities/local_tag.dart';
import 'package:notester/objectbox.g.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ObjectBoxStore {
  late final Store store;
  late final Box<LocalNote> noteBox;
  late final Box<LocalChecklist> checklistBox;
  late final Box<LocalFolder> folderBox;
  late final Box<LocalTag> tagBox;

  ObjectBoxStore._create(this.store) {
    noteBox = Box<LocalNote>(store);
    checklistBox = Box<LocalChecklist>(store);
    folderBox = Box<LocalFolder>(store);
    tagBox = Box<LocalTag>(store);
  }

  static Future<ObjectBoxStore> create() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final store =
        await openStore(directory: p.join(docsDir.path, "notester-ob"));
    return ObjectBoxStore._create(store);
  }
}
