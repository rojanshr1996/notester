import 'package:get_it/get_it.dart';
import 'package:notester/data/local/objectbox_store.dart';
import 'package:notester/data/repositories/checklist_repository_impl.dart';
import 'package:notester/data/repositories/folder_repository_impl.dart';
import 'package:notester/data/repositories/note_repository_impl.dart';
import 'package:notester/data/repositories/tag_repository_impl.dart';
import 'package:notester/domain/repositories/checklist_repository.dart';
import 'package:notester/domain/repositories/folder_repository.dart';
import 'package:notester/domain/repositories/note_repository.dart';
import 'package:notester/domain/repositories/tag_repository.dart';
import 'package:notester/data/services/notification_service.dart';
import 'package:notester/services/ad_service.dart';
import 'package:notester/services/auth_services.dart';
import 'package:notester/services/cloud/firebase_cloud_storage.dart';
import 'package:notester/services/fcm_services.dart';
import 'package:notester/services/notester_remote_config_service.dart';
import 'package:notester/services/pdf_download_service.dart';

/// The global [GetIt] service-locator instance.
final getIt = GetIt.instance;

/// Registers all services, repositories, and data sources into [getIt].
///
/// Call this once at application startup (before [runApp]).
/// Note: [NotesterPackageInfo.initialize] requires an async call after
/// Firebase is ready; that is performed in `main.dart`.
Future<void> initServiceLocator() async {
  // ── Local Database ────────────────────────────────────────────────────────
  final objectBoxStore = await ObjectBoxStore.create();
  getIt.registerSingleton<ObjectBoxStore>(objectBoxStore);

  // ── Infrastructure / Package info ──────────────────────────────────────
  getIt.registerLazySingleton(() => NotesterPackageInfo());

  // ── Remote Config ───────────────────────────────────────────────────────
  // NotesterRemoteConfigService.initialize() is async and is called
  // separately in main.dart before runApp. The instance is still usable
  // afterward for reading cached values.
  getIt.registerLazySingleton(() => NotesterRemoteConfigService());

  // ── Auth ────────────────────────────────────────────────────────────────
  getIt.registerLazySingleton(() => AuthServices());

  // ── Cloud Storage (Firestore / Firebase Storage) ─────────────────────
  // FirebaseCloudStorage already enforces its own singleton internally,
  // but we register it here so consumers can resolve it via get_it.
  getIt.registerLazySingleton(() => FirebaseCloudStorage());

  // ── FCM ─────────────────────────────────────────────────────────────────
  // FcmServices also enforces its own singleton internally.
  getIt.registerLazySingleton(() => FcmServices());

  // ── PDF Download ─────────────────────────────────────────────────────
  getIt.registerLazySingleton(() => PdfDownloadService());

  // ── Ad Service ─────────────────────────────────────────────────────────
  getIt.registerLazySingleton(() => AdService());

  // ── Notification Service ───────────────────────────────────────────────
  getIt.registerLazySingleton(() => NotificationService());

  // ── Domain Repositories ──────────────────────────────────────────────
  getIt.registerLazySingleton<NoteRepository>(
    () => NoteRepositoryImpl(
      cloudStorage: getIt<FirebaseCloudStorage>(),
      localStore: getIt<ObjectBoxStore>(),
    ),
  );
  getIt.registerLazySingleton<ChecklistRepository>(
    () => ChecklistRepositoryImpl(
      cloudStorage: getIt<FirebaseCloudStorage>(),
      localStore: getIt<ObjectBoxStore>(),
    ),
  );
  getIt.registerLazySingleton<FolderRepository>(
    () => FolderRepositoryImpl(
      localStore: getIt<ObjectBoxStore>(),
      cloudStorage: getIt<FirebaseCloudStorage>(),
    ),
  );
  getIt.registerLazySingleton<TagRepository>(
    () => TagRepositoryImpl(
      localStore: getIt<ObjectBoxStore>(),
      cloudStorage: getIt<FirebaseCloudStorage>(),
    ),
  );
}
